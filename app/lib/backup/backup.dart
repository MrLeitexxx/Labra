import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:chart_files/chart_files.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/widgets.dart';

import '../files/file_name.dart';
import '../saving/project_store.dart';
import '../saving/settings.dart';
import 'drive.dart';
import 'google_auth.dart';

/// What to do after trying to back up.
enum _Next { goOn, retryLater, wait }

/// Copies projects to Google Drive, if the user wants that.
///
/// Projects are always saved on the device first. A project that can't be
/// copied yet stays in a list, also after the app closes, and is tried again.
///
/// A copy is made when the user leaves a project, when they go to another app,
/// and now and then while they stay in it.
class Backup extends ChangeNotifier {
  Backup(
    this._store,
    this._settings,
    this._drive, {
    this.retryAfter = const Duration(minutes: 5),
    this._now = DateTime.now,
    String? deviceName,
  }) : _deviceName =
           deviceName ?? (Platform.isAndroid ? 'Android' : 'Windows') {
    if (_settings[_accountKey] case final String account) {
      _drive.email = account;
    }
    if (_settings[_waitingKey] case final List<Object?> ids) {
      _waiting.addAll(ids.whereType<String>().where(LabraProject.isId));
    }
    _store.onChanged = _changedProject;
    _appState = AppLifecycleListener(onHide: _backUpOpen, onShow: run);
    _regularly = Timer.periodic(_pause, (_) => _backUpOpen());
    if (isConnected) unawaited(_start());
  }

  /// For how many days to keep the last copy, of each project from each
  /// device. Days without a new copy don't count.
  static const keptDays = 10;

  /// A project with a PDF can be large, and someone who stitches looks at other
  /// apps all the time. So after a copy larger than [_large], the next one of
  /// an open project waits this long.
  static const _pause = Duration(minutes: 30), _large = 1 << 20;

  static const _accountKey = 'googleAccount', _waitingKey = 'backupWaiting';
  static const _deviceKey = 'deviceId';

  final ProjectStore _store;
  final Settings _settings;
  final Drive _drive;
  final Duration retryAfter;
  final DateTime Function() _now;
  final String _deviceName;

  /// The IDs of the projects that still need a copy.
  final _waiting = <String>{};

  /// The one that is being copied now.
  String? _current;
  DateTime? _lastLarge;
  late final AppLifecycleListener _appState;
  late final Timer _regularly;
  Timer? _retry;
  bool _isDisposed = false;

  bool get isConnected => account != null;
  String? get account => _drive.email;

  /// Also the current one, in case the app closes before it's done.
  Set<String> get _unfinished => {..._waiting, ?_current};
  int get waitingCount => _unfinished.length;

  bool get isRunning => _running != null;
  Future<void>? _running;

  /// What went wrong last. Null if all is well.
  BackupException? get problem => _problem;
  BackupException? _problem;

  late final String _device = () {
    if (_settings[_deviceKey] case final String known) return known;
    final id = LabraProject.newId();
    _settings.set(_deviceKey, id);
    return id;
  }();

  @override
  void dispose() {
    _isDisposed = true;
    _retry?.cancel();
    _regularly.cancel();
    _appState.dispose();
    _store.onChanged = null;
    super.dispose();
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  /// Asks the user to sign in, and then copies all projects. Returns false if
  /// they cancelled.
  Future<bool> connect(SignInPage page) async {
    if (!await _drive.connect(page)) return false;
    _settings.set(_accountKey, account);
    _problem = null;
    // The screen says how many are waiting as soon as this ends.
    await _addAll();
    unawaited(run());
    return true;
  }

  void cancelConnecting() => _drive.cancelConnecting();

  /// Stops making copies. Those in Drive stay there.
  Future<void> disconnect() async {
    _retry?.cancel();
    _waiting.clear();
    _problem = null;
    await _drive.disconnect();
    _settings.set(_accountKey, null);
    _saveWaiting();
    _notify();
  }

  /// The user has to connect again, but still wants copies.
  Future<void> _signedOut() async {
    await _drive.disconnect();
    _settings.set(_accountKey, null);
    _problem = const BackupException(BackupProblem.signedOut);
  }

  /// Includes marks from before the app was stopped.
  Future<void> _start() async {
    try {
      _waiting.addAll(await _store.interrupted());
    } on FileSystemException {
      // They get their turn when the user opens them.
    }
    await run();
  }

  void _changedProject(String id) {
    if (!isConnected) return;
    _waiting.add(id);
    _saveWaiting();
    unawaited(run());
  }

  void _backUpOpen() {
    if (!isConnected) return;
    final last = _lastLarge;
    if (last != null && _now().difference(last) < _pause) return;
    _store.tellChanges();
  }

  /// Copies every project, unless Drive has it already.
  Future<void> backUpAll() async {
    await _addAll();
    await run();
  }

  Future<void> _addAll() async {
    try {
      _waiting.addAll([for (final info in await _store.list()) info.id]);
    } on FileSystemException {
      // Then there is nothing to copy either.
    }
    _saveWaiting();
  }

  void _saveWaiting() => _settings.set(_waitingKey, [..._unfinished]);

  /// Copies what is waiting. Does nothing if that is going on already, as it
  /// also picks up what is added on the way.
  Future<void> run() => _running ??= _run().then((next) {
    _running = null;
    // Not any sooner, or this would still count as running and do nothing.
    if (!_isDisposed) {
      switch (next) {
        case _Next.wait:
          break;
        case _Next.retryLater:
          _retry = Timer(retryAfter, () => unawaited(run()));
        case _Next.goOn:
          // Something changed at the very last moment.
          if (_waiting.isNotEmpty && isConnected) unawaited(run());
      }
    }
    _notify();
  });

  Future<_Next> _run() async {
    // Lets the caller finish first, so that `_running` is set.
    await Future<void>.value();
    _retry?.cancel();
    if (_waiting.isNotEmpty) _problem = null;
    _notify();
    while (_waiting.isNotEmpty && isConnected && !_isDisposed) {
      final id = _waiting.first;
      try {
        // If it changes again during the upload, it goes back on the list.
        _waiting.remove(id);
        _current = id;
        await _backUp(id);
      } on SignedOutException {
        // Unless the user disconnected in the meantime.
        if (!isConnected) return _Next.wait;
        _waiting.add(id);
        await _signedOut();
      } on BackupException catch (error) {
        if (!isConnected) return _Next.wait;
        _waiting.add(id);
        _problem = error;
        return error.mayRetry ? _Next.retryLater : _Next.wait;
      } on FileSystemException {
        _problem = BackupException(
          BackupProblem.unreadableProject,
          detail: await _titleOf(id),
        );
      } on Exception {
        // A damaged project never becomes a copy.
        _problem = BackupException(
          BackupProblem.damagedProject,
          detail: await _titleOf(id),
        );
      } finally {
        _current = null;
        _saveWaiting();
        _notify();
      }
    }
    return _Next.goOn;
  }

  Future<String> _titleOf(String id) async {
    try {
      final all = await _store.list();
      return all.firstWhere((info) => info.id == id).title;
    } catch (_) {
      return id;
    }
  }

  Future<void> _backUp(String id) async {
    final copy = await _store.copyOf(id);
    // Deleted since. Earlier copies stay.
    if (copy == null) return;
    final (:bytes, :title, :done, :total) = copy;
    final hash = await _hashOf(bytes);
    final earlier = await _drive.list(projectId: id);
    if (earlier.any((version) => version.hash == hash)) return;
    final now = _now();
    await _drive.upload(
      bytes,
      name: _nameFor(title, now),
      projectId: id,
      title: title,
      hash: hash,
      device: _device,
      deviceName: _deviceName,
      done: done,
      total: total,
    );
    if (bytes.length > _large) _lastLarge = now;
    // Only now that the new one is safe.
    var days = 1;
    DateTime? day = _dayOf(now);
    for (final old in earlier) {
      if (old.device != _device) continue;
      final its = _dayOf(old.time);
      if (its != day) {
        day = its;
        if (++days <= keptDays) continue;
      }
      await _drive.bin(old.id);
    }
  }

  static DateTime _dayOf(DateTime time) {
    final DateTime(:year, :month, :day) = time.toLocal();
    return DateTime(year, month, day);
  }

  static String _nameFor(String title, DateTime now) {
    String two(int n) => '$n'.padLeft(2, '0');
    return '${fileNameFor(title)} ${now.year}-${two(now.month)}-'
        '${two(now.day)} ${two(now.hour)}.${two(now.minute)}'
        '.$projectFileExtension';
  }

  /// All copies, the newest first.
  Future<List<DriveBackup>> list() => _guard(_drive.list);

  /// Gets a copy, and makes sure that it arrived undamaged.
  Future<Uint8List> download(DriveBackup backup) => _guard(() async {
    final bytes = await _drive.download(backup.id);
    if (await _hashOf(bytes) != backup.hash) {
      throw const BackupException(BackupProblem.damagedBackup);
    }
    return bytes;
  });

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on SignedOutException {
      await _signedOut();
      _notify();
      throw _problem!;
    }
  }
}

/// Takes a moment for a large PDF, and the screen shouldn't stand still.
Future<String> _hashOf(Uint8List bytes) =>
    Isolate.run(() => '${sha256.convert(bytes)}');
