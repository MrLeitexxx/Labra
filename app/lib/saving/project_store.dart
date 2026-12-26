import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';

import 'safe_file.dart';

// Without anything from Flutter, so that `test/saving/kill_test.dart` can run
// this as a program and stop it at any moment.

/// What the list of projects shows about one, without opening it.
class ProjectInfo {
  const ProjectInfo({
    required this.id,
    required this.title,
    required this.done,
    required this.total,
    required this.opened,
    this.source,
  });

  factory ProjectInfo._read(String id, Object? json) => switch (json) {
    {
      'title': final String title,
      'done': final int done,
      'total': final int total,
      'opened': final int opened,
    } =>
      ProjectInfo(
        id: id,
        title: title,
        done: done,
        total: total,
        // The first versions saved whole seconds, and two projects can be used
        // in the same one.
        opened: DateTime.fromMillisecondsSinceEpoch(
          opened < 100000000000 ? opened * 1000 : opened,
        ),
        source: json['source'] as String?,
      ),
    _ => throw FormatException('Bad info', json),
  };

  final String id, title;

  /// Stitches of all kinds.
  final int done, total;
  final DateTime opened;

  /// Tells which file and chart it came from, to notice if the user opens the
  /// same one again. See [ProjectStore.sourceOf].
  final String? source;

  Map<String, Object?> _toJson() => {
    'title': title,
    'done': done,
    'total': total,
    'opened': opened.millisecondsSinceEpoch,
    'source': ?source,
  };
}

/// Another window of the app has this project open.
class ProjectInUseException implements Exception {
  const ProjectInUseException();
}

/// The projects on this device. Each has a folder:
///
/// - `project.labra`, a complete project file, but not always with the latest
///   changes
/// - `journal.<revision>`, the changes since that revision of the project file
/// - `copies`, earlier project files, in case that one gets damaged
/// - `info.json` and `view.json`, which can be missing without harm
class ProjectStore {
  ProjectStore(this.folder);

  /// Where the app keeps everything.
  final String folder;

  String get _projects => '$folder/projects';
  String _pathOf(String id) => '$_projects/$id';

  /// Those that are still being saved after the user left them.
  final _closing = <String, Future<void>>{};

  /// Ends when everything is saved.
  Future<void> finish() => Future.wait([..._closing.values]);

  /// Tells one file from another, and one chart in it from the next.
  static String sourceOf(Uint8List bytes, int chart) =>
      '${bytes.length}-${Journal.checksumOf(bytes)}-$chart';

  /// The last used come first.
  Future<List<ProjectInfo>> list() async {
    final folder = Directory(_projects);
    if (!await folder.exists()) return [];
    final result = <ProjectInfo>[];
    await for (final item in folder.list()) {
      final id = item.uri.pathSegments.lastWhere((part) => part.isNotEmpty);
      if (item is! Directory || !LabraProject.isId(id)) continue;
      if (!await File('${item.path}/$_projectFile').exists() &&
          !await Directory('${item.path}/$_copies').exists()) {
        continue;
      }
      result.add(await _infoOf(id));
    }
    return result..sort((a, b) => b.opened.compareTo(a.opened));
  }

  Future<ProjectInfo> _infoOf(String id) async {
    final file = File('${_pathOf(id)}/$_infoFile');
    try {
      return ProjectInfo._read(id, jsonDecode(await file.readAsString()));
    } on Exception {
      // Everything in it is in the project too.
    }
    try {
      final project = await open(id);
      final info = project.info;
      await project.close();
      return info;
    } on Exception {
      return ProjectInfo(
        id: id,
        title: id,
        done: 0,
        total: 0,
        opened: DateTime.fromMillisecondsSinceEpoch(0),
      );
    }
  }

  /// Adds a project. If this fails, nothing of it stays behind that anyone
  /// would notice.
  Future<void> create(LabraProject project, {String? source}) async {
    final target = _pathOf(project.id);
    final temporary = Directory('$_projects/$_unfinished${project.id}');
    await temporary.create(recursive: true);
    await _write(temporary.path, project);
    final counts = project.marks.counts;
    await _writeJson(
      '${temporary.path}/$_infoFile',
      ProjectInfo(
        id: project.id,
        title: project.title,
        done: counts.fold(0, (sum, count) => sum + count.done.total),
        total: counts.fold(0, (sum, count) => sum + count.all.total),
        opened: DateTime.now(),
        source: source,
      )._toJson(),
    );
    await temporary.rename(target);
  }

  static Future<void> _write(String folder, LabraProject project) =>
      Isolate.run(() => writeSafely('$folder/$_projectFile', project.encode()));

  /// Opens a project with everything that was marked, also if the app stopped
  /// in the middle of something.
  ///
  /// Throws a [ProjectInUseException], a [FormatException] if it's damaged and
  /// has no good copy, or a [FileSystemException].
  Future<SavedProject> open(String id) async {
    await _closing[id];
    final path = _pathOf(id);
    final lock = _lock(path);
    try {
      final content = await _readInBackground(path);
      final info = File('$path/$_infoFile');
      String? source;
      try {
        final old = ProjectInfo._read(
          id,
          jsonDecode(await info.readAsString()),
        );
        source = old.source;
      } on Exception {
        // It's only missing that it came from the same file.
      }
      Map<String, Object?>? view;
      try {
        view = jsonDecode(
          await File('$path/$_viewFile').readAsString(),
        ) as Map<String, Object?>?;
      } catch (_) {
        // Then the user starts at the whole chart.
      }
      final project = SavedProject._(this, id, path, lock, content)
        .._source = source
        ..view = view;
      // Many changes would take longer to read each time.
      if (content.changes > 300) unawaited(project.save());
      project._saveInfoSoon();
      return project;
    } catch (_) {
      _unlock(lock);
      rethrow;
    }
  }

  static RandomAccessFile _lock(String path) {
    final file = File('$path/lock').openSync(mode: FileMode.append);
    try {
      return file..lockSync(FileLock.exclusive);
    } on FileSystemException {
      file.closeSync();
      throw const ProjectInUseException();
    }
  }

  static void _unlock(RandomAccessFile lock) {
    try {
      lock.closeSync();
    } on FileSystemException {
      // It's free when the app ends.
    }
  }

  Future<void> rename(String id, String title) async {
    final project = await open(id);
    try {
      await project._saveTitle(title);
    } finally {
      await project.close();
    }
  }

  /// The complete project as one file, to keep it somewhere else.
  Future<Uint8List> export(String id) async {
    final project = await open(id);
    try {
      await project.save();
      return await File('${_pathOf(id)}/$_projectFile').readAsBytes();
    } finally {
      await project.close();
    }
  }

  Future<void> delete(String id) async {
    await _closing[id];
    // Not while another window has it.
    _unlock(_lock(_pathOf(id)));
    // Under another name first, so that a project never stays half deleted.
    final folder = await Directory(_pathOf(id)).rename(
      '$_projects/$_unfinished$id-${DateTime.now().millisecondsSinceEpoch}',
    );
    await folder.delete(recursive: true);
  }

  /// Removes what was left if the app stopped while it added or deleted a
  /// project. Not while either of these goes on.
  Future<void> cleanUp() async {
    final folder = Directory(_projects);
    if (!await folder.exists()) return;
    await for (final item in folder.list()) {
      final name = item.uri.pathSegments.lastWhere((part) => part.isNotEmpty);
      if (item is! Directory || !name.startsWith(_unfinished)) continue;
      try {
        await item.delete(recursive: true);
      } on FileSystemException {
        // Next time, then.
      }
    }
  }
}

const _projectFile = 'project.labra';
const _infoFile = 'info.json';
const _viewFile = 'view.json';
const _copies = 'copies';
const _journal = 'journal.';

/// No ID can start with this, because of the dot.
const _unfinished = 'unfinished.';

/// How many days with earlier copies to keep.
const _keptCopies = 3;

Future<void> _writeJson(String path, Object? json) =>
    writeSafely(path, utf8.encode(jsonEncode(json)));

/// What [_read] found in the folder of a project.
class _Content {
  _Content(
    this.title,
    this.history,
    this.revision,
    this.journalLength,
    this.changes,
    this.restoredFrom,
  );

  final String title;
  final MarkHistory history;

  /// Of the last journal, and how much of that is good.
  final int revision, journalLength;

  /// How many are only in a journal.
  final int changes;
  final String? restoredFrom;
}

Future<_Content> _readInBackground(String path) =>
    Isolate.run(() => _read(path));

_Content _read(String path) {
  LabraProject? project;
  String? restoredFrom;
  final file = File('$path/$_projectFile');
  try {
    project = LabraProject.decode(file.readAsBytesSync());
  } on NewerFileException {
    rethrow;
  } on Exception {
    for (final copy in _copiesOf(path)) {
      try {
        final bytes = copy.readAsBytesSync();
        project = LabraProject.decode(bytes);
        if (file.existsSync()) file.renameSync('$path/damaged.labra');
        copy.copySync(file.path);
        restoredFrom = _nameOf(copy).split('.').first;
        break;
      } on Exception {
        continue;
      }
    }
    if (project == null) rethrow;
  }
  final history = project.history;
  var changes = 0, revision = project.revision, length = 0;
  for (final (number, journal) in _journalsOf(path)) {
    // Older ones are in the project file already.
    if (number < project.revision) continue;
    final bytes = journal.readAsBytesSync();
    final good = Journal.replay(bytes, history);
    // The app may have stopped in the middle of a line. If there is more, then
    // something else is wrong, and it may still help to have it.
    if (bytes.indexOf(0x0a, good.length) >= 0) {
      journal.copySync('$path/damaged.$number');
    }
    (revision, length) = (number, good.length);
    changes += good.count;
  }
  return _Content(
    project.title,
    history,
    revision,
    length,
    changes,
    restoredFrom,
  );
}

String _nameOf(FileSystemEntity file) => file.uri.pathSegments.last;

/// By revision.
List<(int, File)> _journalsOf(String path) => [
  for (final file in Directory(path).listSync())
    if (file is File && _nameOf(file).startsWith(_journal))
      if (int.tryParse(_nameOf(file).substring(_journal.length))
          case final number?)
        (number, file),
]..sort((a, b) => a.$1.compareTo(b.$1));

/// The newest come first.
List<File> _copiesOf(String path) {
  final folder = Directory('$path/$_copies');
  if (!folder.existsSync()) return [];
  return [
    for (final file in folder.listSync())
      if (file is File && _nameOf(file).endsWith('.labra')) file,
  ]..sort((a, b) => _nameOf(b).compareTo(_nameOf(a)));
}

Future<void> _saveInBackground(
  String path,
  MarksCopy marks,
  int revision,
  String today,
) => Isolate.run(() => _save(path, marks, revision, today));

Future<void> _save(
  String path,
  MarksCopy marks,
  int revision,
  String today,
) async {
  final file = File('$path/$_projectFile');
  final old = file.readAsBytesSync();
  final next = LabraProject.update(old, marks: marks, revision: revision);
  final copy = File('$path/$_copies/$today.labra');
  if (!copy.existsSync()) {
    copy.parent.createSync();
    await writeSafely(copy.path, old);
    for (final old in _copiesOf(path).skip(_keptCopies)) {
      old.deleteSync();
    }
  }
  await writeSafely(file.path, next);
  // Only now is everything in them also in the project file.
  for (final (number, journal) in _journalsOf(path)) {
    if (number < revision) journal.deleteSync();
  }
}

Future<void> _renameInBackground(String path, String title) =>
    Isolate.run(() async {
      final file = File('$path/$_projectFile');
      final next = LabraProject.update(file.readAsBytesSync(), title: title);
      await writeSafely(file.path, next);
    });

/// An open project. Every change goes to its [record] right away.
class SavedProject {
  SavedProject._(this._store, this.id, this._path, this._lock, _Content content)
    : _title = content.title,
      history = content.history,
      restoredFrom = content.restoredFrom,
      _revision = content.revision,
      _length = content.journalLength,
      _hasChanges = content.changes > 0;

  final ProjectStore _store;
  final String id, _path;
  final RandomAccessFile _lock;
  final MarkHistory history;

  String get title => _title;
  String _title;
  String? _source;
  final _opened = DateTime.now();

  /// The day of the copy that had to be used because the project file was
  /// damaged, such as `2026-12-26`. Usually null.
  final String? restoredFrom;

  /// What the user was looking at. Anything can be in it, so check it.
  Map<String, Object?>? view;

  /// Called when saving starts or stops failing, for example because the
  /// device is full.
  void Function(bool isFailing)? onTrouble;
  bool get isFailing => _isFailing;
  bool _isFailing = false;

  /// The journal, up to where it's good.
  RandomAccessFile? _file;
  int _revision, _length;

  /// Lines that couldn't be written yet.
  final _waiting = <Uint8List>[];

  /// Whether the project file lacks any.
  bool _hasChanges;

  Timer? _flushing, _infoTimer, _viewTimer;
  Future<void> _queue = Future.value(), _saving = Future.value();
  Future<void> _flush = Future.value();
  bool _isClosed = false;

  ProjectInfo get info {
    final counts = history.marks.counts;
    return ProjectInfo(
      id: id,
      title: title,
      done: counts.fold(0, (sum, count) => sum + count.done.total),
      total: counts.fold(0, (sum, count) => sum + count.all.total),
      opened: _opened,
      source: _source,
    );
  }

  /// Saves a change, as a line from [Journal]. When this returns, it stays
  /// saved even if the app is stopped. Returns whether that worked. If not, it
  /// tries again with the next change.
  bool record(Uint8List line) {
    _waiting.add(line);
    _hasChanges = true;
    _saveInfoSoon();
    return retry();
  }

  /// Writes what couldn't be written before.
  bool retry() {
    if (_waiting.isNotEmpty) {
      final bytes = [for (final line in _waiting) ...line];
      try {
        final file = _file ??= _openJournal();
        file.writeFromSync(bytes);
        _length += bytes.length;
        _waiting.clear();
      } on FileSystemException {
        // Half a line may be there. This removes it next time.
        _closeJournal();
        _setFailing(true);
        return false;
      }
      _flushSoon();
    }
    _setFailing(false);
    return true;
  }

  RandomAccessFile _openJournal() {
    final file = File('$_path/$_journal$_revision')
        .openSync(mode: FileMode.append);
    try {
      return file
        ..truncateSync(_length)
        ..setPositionSync(_length);
    } on FileSystemException {
      file.closeSync();
      rethrow;
    }
  }

  void _closeJournal() {
    try {
      _file?.closeSync();
    } on FileSystemException {
      // There is nothing more to do with it.
    }
    _file = null;
  }

  void _setFailing(bool isFailing) {
    if (isFailing == _isFailing) return;
    _isFailing = isFailing;
    onTrouble?.call(isFailing);
  }

  /// Until now, the device itself may keep changes in its memory. They survive
  /// if the app stops, but not if the battery is taken out. Writing them to the
  /// disk takes too long to wait for it after every tap.
  void _flushSoon() {
    final path = '$_path/$_journal$_revision';
    _flushing ??= Timer(const Duration(milliseconds: 500), () {
      _flushing = null;
      _flush = _flushFile(path);
    });
  }

  static Future<void> _flushFile(String path) async {
    try {
      // It may be in the project file by now, and gone.
      if (!await File(path).exists()) return;
      final file = await File(path).open(mode: FileMode.append);
      try {
        await file.flush();
      } finally {
        await file.close();
      }
    } on FileSystemException {
      // The device does it by itself a little later.
    }
  }

  /// Puts all changes in the project file. The user can go on in the meantime.
  Future<void> save() {
    if (!_hasChanges || !retry()) return _saving;
    final copy = MarksCopy(history);
    // What happens from here on isn't in the copy, so it goes to the next
    // journal. If the app stops before the project file is ready, both are
    // read.
    _closeJournal();
    _revision++;
    _length = 0;
    _hasChanges = false;
    final revision = _revision;
    return _saving = _saving.then((_) async {
      try {
        await _saveInBackground(_path, copy, revision, _today());
      } on Exception {
        // The journals still have everything.
        _hasChanges = true;
      }
    });
  }

  static String _today() => DateTime.now().toIso8601String().substring(0, 10);

  Future<void> _saveTitle(String title) async {
    await _saving;
    await _renameInBackground(_path, title);
    _title = title;
  }

  void _saveInfoSoon() =>
      _infoTimer ??= Timer(const Duration(seconds: 2), _saveInfo);

  Future<void> _saveInfo() {
    _infoTimer?.cancel();
    _infoTimer = null;
    return _writeLater(_infoFile, info._toJson());
  }

  /// Remembers what the user is looking at.
  void saveView(Map<String, Object?> view) {
    // The screen may still move a little while it goes away.
    if (_isClosed) return;
    this.view = view;
    _viewTimer?.cancel();
    _viewTimer = Timer(const Duration(seconds: 1), _saveView);
  }

  Future<void> _saveView() {
    _viewTimer?.cancel();
    _viewTimer = null;
    return view == null ? Future.value() : _writeLater(_viewFile, view);
  }

  /// One after the other, since they use the same temporary file.
  Future<void> _writeLater(String name, Object? json) =>
      _queue = _queue.then((_) async {
        try {
          await _writeJson('$_path/$name', json);
        } on FileSystemException {
          // The app can do without these.
        }
      });

  /// Writes everything that otherwise waits a moment, because the user goes to
  /// another app and may not come back.
  Future<void> saveNow() async {
    if (_infoTimer != null) await _saveInfo();
    if (_viewTimer != null) await _saveView();
  }

  /// Ends when the list of projects is up to date. The project file follows in
  /// the background, and [ProjectStore.open] waits for it.
  Future<void> close() async {
    _isClosed = true;
    final saving = save();
    late final Future<void> closing;
    closing = _store._closing[id] = () async {
      await saving;
      await _saveInfo();
      await _saveView();
      // Nothing may stay open, or the project couldn't be deleted yet.
      _flushing?.cancel();
      await _flush;
      if (_hasChanges) await _flushFile('$_path/$_journal$_revision');
      _closeJournal();
      ProjectStore._unlock(_lock);
      if (_store._closing[id] == closing) _store._closing.remove(id);
    }();
    _infoTimer?.cancel();
    await _saveInfo();
  }
}
