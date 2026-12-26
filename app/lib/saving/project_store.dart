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
    this.status = ProjectStatus.active,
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
        // Projects from before this was here get theirs when they are opened.
        status:
            ProjectStatus.values.asNameMap()[json['status']] ??
            const ProjectDetails().statusFor(done, total),
        source: json['source'] as String?,
      ),
    _ => throw FormatException('Bad info', json),
  };

  final String id, title;

  /// Stitches of all kinds.
  final int done, total;
  final DateTime opened;
  final ProjectStatus status;

  /// Tells which file and chart it came from, to notice if the user opens the
  /// same one again. See [ProjectStore.sourceOf].
  final String? source;

  Map<String, Object?> _toJson() => {
    'title': title,
    'done': done,
    'total': total,
    'opened': opened.millisecondsSinceEpoch,
    'status': status.name,
    'source': ?source,
  };
}

/// How far a project is, to choose between two copies of it.
class ProjectState {
  const ProjectState({required this.done, required this.total, this.marked});

  factory ProjectState._of(LabraProject project) {
    final info = ProjectStore._infoFor(
      project.id,
      project.title,
      project.marks,
      project.details,
      DateTime.now(),
      null,
    );
    return ProjectState(
      done: info.done,
      total: info.total,
      marked: project.marks.lastChange,
    );
  }

  final int done, total;

  /// When something was last marked. Null if that is unknown.
  final DateTime? marked;
}

/// A complete project file, with what a list of backups shows about it.
typedef ProjectCopy = ({Uint8List bytes, String title, int done, int total});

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
/// - `info.json`, `view.json` and `picture.png`, which can be missing without
///   harm
/// - `replaced.labra`, the project before the user took another copy instead
class ProjectStore {
  ProjectStore(this.folder);

  /// Where the app keeps everything.
  final String folder;

  String get _projects => '$folder/projects';
  String _pathOf(String id) => '$_projects/$id';

  /// Those that are still being saved after the user left them.
  final _closing = <String, Future<void>>{};

  /// Those that the user has open.
  final _open = <SavedProject>{};

  /// Called when a project has something new to back up. While a project is
  /// open that only happens with [tellChanges], since every stitch is new.
  void Function(String id)? onChanged;

  /// Calls [onChanged] for the open projects with something new.
  void tellChanges() {
    for (final project in _open) {
      project._tellChanges();
    }
  }

  /// Ends when everything is saved.
  Future<void> finish() =>
      Future.wait([..._closing.values, ..._pictures.values]);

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
      result.add((await _infoOf(id))!);
    }
    return result..sort((a, b) => b.opened.compareTo(a.opened));
  }

  /// Null if there is no list entry and it may not open the project for that.
  Future<ProjectInfo?> _infoOf(String id, {bool mayOpen = true}) async {
    final file = File('${_pathOf(id)}/$_infoFile');
    try {
      return ProjectInfo._read(id, jsonDecode(await file.readAsString()));
    } on Exception {
      // Everything in it is in the project too.
    }
    if (!mayOpen) return null;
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
    await _writeJson(
      '${temporary.path}/$_infoFile',
      _infoFor(
        project.id,
        project.title,
        project.marks,
        project.details,
        DateTime.now(),
        source,
      )._toJson(),
    );
    await temporary.rename(target);
    onChanged?.call(project.id);
  }

  /// How the project [id] and the project file [other] differ. Null if they
  /// have the same chart with the same marks.
  Future<({ProjectState here, ProjectState there})?> compare(
    String id,
    Uint8List other,
  ) async {
    await _closing[id];
    return _compareInBackground(_pathOf(id), other);
  }

  /// Puts [project] in place of the one with the same ID.
  Future<void> replace(LabraProject project) async {
    final id = project.id, path = _pathOf(id);
    await _closing[id];
    await _pictures[id];
    final lock = _lock(path);
    try {
      final source = (await _infoOf(id, mayOpen: false))?.source;
      await _replaceInBackground(path, project);
      await _writeJson(
        '$path/$_infoFile',
        _infoFor(
          id,
          project.title,
          project.marks,
          project.details,
          DateTime.now(),
          source,
        )._toJson(),
      );
    } finally {
      _unlock(lock);
    }
    onChanged?.call(id);
  }

  /// The complete project as it is now, also while it's open, or null if it's
  /// gone. This changes nothing, so that it's never in the way.
  ///
  /// Throws a [FormatException] if the project is damaged.
  Future<ProjectCopy?> copyOf(String id) async {
    final copy = _copyInBackground(_pathOf(id));
    // Only [delete] has to know when it ends, not how.
    final reading = _reading[id] = copy.then((_) {}, onError: (_) {});
    try {
      return await copy;
    } finally {
      if (_reading[id] == reading) _reading.remove(id)?.ignore();
    }
  }

  final _reading = <String, Future<void>>{};

  /// The projects with marks that never got into their project file, because
  /// the app was stopped.
  Future<List<String>> interrupted() async => [
    for (final info in await list())
      if (_journalsOf(_pathOf(info.id))
          .any((journal) => journal.$2.lengthSync() > 0))
        info.id,
  ];

  static ProjectInfo _infoFor(
    String id,
    String title,
    Marks marks,
    ProjectDetails details,
    DateTime opened,
    String? source,
  ) {
    var done = 0, total = 0;
    for (final count in marks.counts) {
      done += count.done.total;
      total += count.all.total;
    }
    return ProjectInfo(
      id: id,
      title: title,
      done: done,
      total: total,
      opened: opened,
      status: details.statusFor(done, total),
      source: source,
    );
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
      _open.add(project);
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

  Future<void> setStatus(String id, ProjectStatus status) async {
    final project = await open(id);
    try {
      final ProjectInfo(:done, :total) = project.info;
      final details = project.details.withStatus(null);
      project.details = details.statusFor(done, total) == status
          ? details
          : details.withStatus(status);
    } finally {
      await project.close();
    }
  }

  /// A small picture of the finished pattern, or null if there is none. It's
  /// made when it's needed for the first time.
  Future<Uint8List?> pictureOf(String id) => _pictures[id] ??= () async {
    try {
      // The file may be about to change.
      await _closing[id];
      return await _pictureInBackground(_pathOf(id));
    } on Exception {
      return null;
    } finally {
      _pictures.remove(id)?.ignore();
    }
  }();
  final _pictures = <String, Future<Uint8List?>>{};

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
    // Windows doesn't let go of a folder while someone reads in it.
    await _pictures[id];
    await _reading[id];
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
const _pictureFile = 'picture.png';
const _replacedFile = 'replaced.labra';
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
    this.details,
    this.history,
    this.revision,
    this.journalLength,
    this.changes,
    this.restoredFrom,
  );

  final String title;
  final ProjectDetails details;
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
    project.details,
    history,
    revision,
    length,
    changes,
    restoredFrom,
  );
}

/// The project with everything in its journals. Unlike [_read] this repairs
/// nothing, so it can run while the project is open. The number is that of the
/// next revision.
(LabraProject, Uint8List?, int) _readOnly(String path) {
  final bytes = File('$path/$_projectFile').readAsBytesSync();
  final project = LabraProject.decode(bytes);
  var changes = 0, last = project.revision;
  for (final (number, journal) in _journalsOf(path)) {
    if (number < project.revision) continue;
    changes += Journal.replay(journal.readAsBytesSync(), project.history).count;
    last = number;
  }
  // Without changes, the file is complete as it is.
  return (project, changes == 0 ? bytes : null, last + 1);
}

Future<ProjectCopy?> _copyInBackground(String path) => Isolate.run(() {
  if (!File('$path/$_projectFile').existsSync()) return null;
  final (project, bytes, revision) = _readOnly(path);
  final ProjectState(:done, :total) = ProjectState._of(project);
  return (
    bytes: bytes ?? project.copyWith(revision: revision).encode(),
    title: project.title,
    done: done,
    total: total,
  );
});

Future<({ProjectState here, ProjectState there})?> _compareInBackground(
  String path,
  Uint8List other,
) => Isolate.run(() {
  final (here, _, _) = _readOnly(path);
  final there = LabraProject.decode(other);
  return here.hasSameWork(there)
      ? null
      : (here: ProjectState._of(here), there: ProjectState._of(there));
});

Future<void> _replaceInBackground(String path, LabraProject next) =>
    Isolate.run(() async {
      var revision = next.revision;
      try {
        final (old, bytes, after) = _readOnly(path);
        await writeSafely('$path/$_replacedFile', bytes ?? old.encode());
        if (after > revision) revision = after;
      } on NewerFileException {
        rethrow;
      } on FormatException {
        // It can't be worth keeping, but its journals must not count.
      }
      final journals = _journalsOf(path);
      if (journals.isNotEmpty && journals.last.$1 >= revision) {
        revision = journals.last.$1 + 1;
      }
      final picture = File('$path/$_pictureFile');
      if (picture.existsSync()) picture.deleteSync();
      await writeSafely(
        '$path/$_projectFile',
        next.copyWith(revision: revision).encode(),
      );
      // They belong to the old one, and don't count since they are older.
      for (final (_, journal) in journals) {
        journal.deleteSync();
      }
    });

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

Future<Uint8List> _pictureInBackground(String path) => Isolate.run(() async {
  final file = File('$path/$_pictureFile');
  if (file.existsSync()) return file.readAsBytesSync();
  final project = File('$path/$_projectFile').readAsBytesSync();
  final picture = pictureOf(LabraProject.decode(project).chart);
  await writeSafely(file.path, picture);
  return picture;
});

/// Everything that goes into a project file while the app is open.
class _Changes {
  _Changes(this.marks, this.details, this.revision, this.chart);

  final MarksCopy marks;
  final ProjectDetails details;
  final int revision;

  /// Null if it's the same as in the file.
  final Chart? chart;
}

Future<void> _saveInBackground(String path, _Changes changes, String today) =>
    Isolate.run(() => _save(path, changes, today));

Future<void> _save(String path, _Changes changes, String today) async {
  final file = File('$path/$_projectFile');
  final old = file.readAsBytesSync();
  final next = LabraProject.update(
    old,
    marks: changes.marks,
    details: changes.details,
    chart: changes.chart,
    revision: changes.revision,
  );
  final copy = File('$path/$_copies/$today.labra');
  if (!copy.existsSync()) {
    copy.parent.createSync();
    await writeSafely(copy.path, old);
    for (final old in _copiesOf(path).skip(_keptCopies)) {
      old.deleteSync();
    }
  }
  if (changes.chart != null) {
    // It shows the chart as it was. Before the new one, so that they never
    // stay different.
    final picture = File('$path/$_pictureFile');
    if (picture.existsSync()) picture.deleteSync();
  }
  await writeSafely(file.path, next);
  // Only now is everything in them also in the project file.
  for (final (number, journal) in _journalsOf(path)) {
    if (number < changes.revision) journal.deleteSync();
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
      _details = content.details,
      _history = content.history,
      restoredFrom = content.restoredFrom,
      _revision = content.revision,
      _length = content.journalLength,
      _hasChanges = content.changes > 0,
      _isNew = content.changes > 0;

  final ProjectStore _store;
  final String id, _path;
  final RandomAccessFile _lock;

  /// [changeChart] gives a new one.
  MarkHistory get history => _history;
  MarkHistory _history;

  ProjectDetails get details => _details;
  ProjectDetails _details;
  set details(ProjectDetails details) {
    if (details == _details) return;
    _details = details;
    _hasChanges = _isNew = true;
    _saveInfoSoon();
    save();
  }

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

  /// Whether there is anything that [ProjectStore.onChanged] doesn't know of.
  bool _isNew;

  /// Whether the project file still has the chart from before a correction. The
  /// marks belong to the new one, so until that is saved, none of them can go
  /// to a journal.
  bool _hasOldChart = false;

  Timer? _flushing, _infoTimer, _viewTimer;
  Future<void> _queue = Future.value(), _saving = Future.value();
  Future<void> _flush = Future.value();
  bool _isClosed = false;

  ProjectInfo get info => ProjectStore._infoFor(
    id,
    title,
    history.marks,
    details,
    _opened,
    _source,
  );

  /// Saves a change, as a line from [Journal]. When this returns, it stays
  /// saved even if the app is stopped. Returns whether that worked. If not, it
  /// tries again with the next change.
  bool record(Uint8List line) {
    _hasChanges = _isNew = true;
    _saveInfoSoon();
    // Someone who stitches has begun, and isn't pausing any more.
    if (details.status case ProjectStatus.planned || ProjectStatus.paused) {
      _details = details.withStatus(null);
    }
    if (!_hasOldChart) _waiting.add(line);
    return retry();
  }

  /// Saves a corrected chart, with the marks for it. [history] has everything
  /// from the present one. Ends when it's safe, or gives false if that wasn't
  /// possible. Then it tries again with every change.
  Future<bool> changeChart(MarkHistory history) async {
    _history = history;
    _hasOldChart = true;
    _hasChanges = _isNew = true;
    _waiting.clear();
    _closeJournal();
    _saveInfoSoon();
    await save();
    return !_hasOldChart;
  }

  /// Writes what couldn't be written before.
  bool retry() {
    if (_hasOldChart) {
      save();
      return !_isFailing;
    }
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
    if (_hasOldChart) return _saveChart();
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
        await _saveInBackground(
          _path,
          _Changes(copy, details, revision, null),
          _today(),
        );
      } on Exception {
        // The journals still have everything.
        _hasChanges = true;
      }
    });
  }

  /// Writes the whole project, one time after the other until nothing changed
  /// in the meantime.
  Future<void> _saveChart() => _saving = _saving.then((_) async {
    while (_hasOldChart) {
      final history = this.history;
      final copy = MarksCopy(history);
      _revision++;
      _length = 0;
      _hasChanges = false;
      try {
        await _saveInBackground(
          _path,
          _Changes(copy, details, _revision, history.marks.chart),
          _today(),
        );
      } on Exception {
        _hasChanges = true;
        return _setFailing(true);
      }
      if (!_hasChanges && identical(history, this.history)) {
        _hasOldChart = false;
      }
    }
    _setFailing(false);
  });

  static String _today() => DateTime.now().toIso8601String().substring(0, 10);

  Future<void> _saveTitle(String title) async {
    await _saving;
    await _renameInBackground(_path, title);
    _title = title;
    _isNew = true;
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

  void _tellChanges() {
    if (!_isNew) return;
    _isNew = false;
    _store.onChanged?.call(id);
  }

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
      _store._open.remove(this);
      _tellChanges();
      if (_store._closing[id] == closing) _store._closing.remove(id);
    }();
    _infoTimer?.cancel();
    await _saveInfo();
  }
}
