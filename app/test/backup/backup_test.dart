import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/backup/backup.dart';
import 'package:labra/backup/drive.dart';
import 'package:labra/backup/google_auth.dart';
import 'package:labra/saving/project_store.dart';
import 'package:labra/saving/settings.dart';

import '../helpers.dart';
import 'fake_google.dart';

const page = (language: 'en', connected: '', notConnected: '', close: '');

/// What one device has.
typedef Device = ({ProjectStore store, Settings settings, Backup backup});

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  late FakeGoogle google;
  late FakeAuth auth;
  setUp(() {
    google = FakeGoogle();
    auth = FakeAuth();
  });

  /// Starts the app on a new device, or again on that with [folder].
  Future<Device> start({
    String? folder,
    Duration retryAfter = const Duration(minutes: 5),
    String name = 'Windows',
  }) async {
    if (folder == null) {
      final directory = Directory.systemTemp.createTempSync('labra_backup');
      addTearDown(() => directory.deleteSync(recursive: true));
      folder = directory.path;
    }
    final store = ProjectStore(folder);
    final settings = await Settings.load(folder);
    final backup = Backup(
      store,
      settings,
      Drive(google.client, auth),
      retryAfter: retryAfter,
      now: () => DateTime(2026, 12, google.day, 12),
      deviceName: name,
    );
    addTearDown(() async {
      await backup.run();
      backup.dispose();
      await store.finish();
      await settings.finish();
    });
    return (store: store, settings: settings, backup: backup);
  }

  Future<Device> startConnected({
    Duration retryAfter = const Duration(minutes: 5),
  }) async {
    final device = await start(retryAfter: retryAfter);
    expect(await device.backup.connect(page), isTrue);
    await device.backup.run();
    return device;
  }

  Future<void> create(Device device, String id, {String title = 'Boat'}) =>
      device.store.create(
        LabraProject(id: id, title: title, marks: Marks(smallChart())),
      );

  void markIn(SavedProject project, List<int> numbers) => project.record(
    Journal.step(
      project.history.put(numbers, Mark.done, DateTime.utc(2026, 12, 26))!,
    ),
  );

  /// Opens a project, marks something, and goes back to the list.
  Future<void> stitch(Device device, String id, List<int> numbers) async {
    final project = await device.store.open(id);
    markIn(project, numbers);
    await project.close();
    await device.store.finish();
    await device.backup.run();
  }

  LabraProject projectIn(Map<String, Object?> file) =>
      LabraProject.decode(Uint8List.fromList(file['content']! as List<int>));

  test('does nothing until the user connects', () async {
    final device = await start();
    await create(device, 'a');
    await stitch(device, 'a', [0]);
    expect(device.backup.waitingCount, 0);
    expect(google.files, isEmpty);
  });

  test('connecting copies what is there, and then what follows', () async {
    final device = await start();
    await create(device, 'a');
    expect(await device.backup.connect(page), isTrue);
    await device.backup.run();
    expect(device.backup.account, 'ash@example.com');
    expect(google.folders.single['name'], 'Labra');
    final file = google.backups.single;
    expect(file['name'], 'Boat 2026-12-01 12.00.labra');
    expect(projectIn(file).marks.isDone(0), isFalse);

    // The same again adds nothing.
    await device.backup.backUpAll();
    await device.backup.run();
    expect(google.files, hasLength(2));

    google.day = 2;
    await stitch(device, 'a', [0, 1]);
    final versions = await device.backup.list();
    expect([for (final v in versions) (v.done, v.total)], [(2, 26), (0, 26)]);
    expect(projectIn(google.backups.last).marks.isDone(1), isTrue);
    // Only looking at a project changes nothing.
    await (await device.store.open('a')).close();
    await device.store.finish();
    expect(device.backup.waitingCount, 0);

    await device.store.rename('a', 'Ship');
    await device.store.finish();
    await device.backup.run();
    expect((await device.backup.list()).first.title, 'Ship');
    expect(google.folders, hasLength(1));
  });

  test('a cancelled sign-in changes nothing', () async {
    auth.isCancelled = true;
    final device = await start();
    expect(await device.backup.connect(page), isFalse);
    expect(device.backup.isConnected, isFalse);
  });

  test('waits for a connection, also after a restart', () async {
    final device = await startConnected();
    google.isOffline = true;
    await create(device, 'a');
    await device.backup.run();
    expect(device.backup.waitingCount, 1);
    expect(device.backup.problem!.problem, BackupProblem.unreachable);
    // As if the app closed: only what is on disk goes on.
    await device.settings.finish();

    google.isOffline = false;
    final restarted = await start(folder: device.store.folder);
    await restarted.backup.run();
    expect(restarted.backup.problem, isNull);
    expect(restarted.backup.waitingCount, 0);
    expect(google.backups, hasLength(1));
  });

  test('copies what was marked just before the app was stopped', () async {
    final device = await startConnected();
    await create(device, 'a');
    await device.backup.run();
    final project = await device.store.open('a');
    markIn(project, [0, 1]);
    await device.settings.finish();
    expect(await device.store.interrupted(), ['a']);

    google.day = 2;
    final restarted = await start(folder: device.store.folder);
    await pumpEventQueue();
    while (google.backups.length < 2) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    await restarted.backup.run();
    final copy = projectIn(google.backups.last);
    expect(copy.marks.isDone(1), isTrue);
    expect(copy.history.canUndo, isTrue);
    await project.close();
  });

  test('copies an open project when the user goes to another app', () async {
    final device = await startConnected();
    await create(device, 'a');
    await device.backup.run();
    final project = await device.store.open('a');
    markIn(project, [0]);
    await device.backup.run();
    // Not after every stitch.
    expect(projectIn(google.backups.single).marks.isDone(0), isFalse);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      binding.handleAppLifecycleStateChanged(state);
    }
    await device.backup.run();
    expect(projectIn(google.backups.single).marks.isDone(0), isTrue);
    // The user can go on, and nothing of it is lost.
    markIn(project, [1]);
    await project.close();
    await device.store.finish();
    await device.backup.run();
    final copy = projectIn(google.backups.single);
    expect(
      [for (var i = 0; i < 3; i++) copy.marks.isDone(i)],
      [
        true, true, false, //
      ],
    );
  });

  test('tries again by itself', () async {
    final device = await startConnected(
      retryAfter: const Duration(milliseconds: 50),
    );
    google.error = (503, 'backendError');
    await create(device, 'a');
    await device.backup.run();
    expect(device.backup.waitingCount, 1);
    google.error = null;
    for (var i = 0; i < 100 && google.backups.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    expect(google.backups, hasLength(1));
  });

  test('keeps the last copy of a day, for ten days and each device', () async {
    final phone = await start(name: 'Android');
    await create(phone, 'a');
    await phone.backup.connect(page);
    await phone.backup.run();

    final pc = await startConnected();
    await pc.store.create(projectIn(google.backups.single));
    await pc.backup.run();
    final chart = smallChart();
    final left = [
      for (var i = 0; i < chart.firstPiece + 10; i++)
        if (chart.colorOf(i) > 0) i,
    ];
    for (var day = 2; day <= Backup.keptDays + 3; day++) {
      google.day = day;
      await stitch(pc, 'a', [left.removeLast()]);
      await stitch(pc, 'a', [left.removeLast()]);
    }
    final versions = await pc.backup.list();
    expect(
      [
        for (final v in versions)
          if (v.deviceName == 'Windows') v.time.toLocal().day,
      ],
      [for (var i = 0; i < Backup.keptDays; i++) Backup.keptDays + 3 - i],
    );
    // The copy of the phone is older than all of these, and stays.
    expect(versions.last.deviceName, 'Android');
    // The others are in the bin, not gone.
    expect(google.files.values.where((f) => f['trashed'] == true), isNotEmpty);
  });

  test('never copies a damaged project', () async {
    final device = await startConnected();
    await create(device, 'a');
    await device.backup.run();
    final file = File('${device.store.folder}/projects/a/project.labra');
    final bytes = file.readAsBytesSync();
    file.writeAsBytesSync(bytes.sublist(0, bytes.length ~/ 2));
    await device.backup.backUpAll();
    await device.backup.run();
    expect(google.backups, hasLength(1));
    final problem = device.backup.problem!;
    expect(
      (problem.problem, problem.detail),
      (BackupProblem.damagedProject, 'Boat'),
    );
    expect(device.backup.waitingCount, 0);
  });

  test('an incomplete upload removes no older copies', () async {
    final device = await startConnected();
    google.cutsUploads = true;
    await create(device, 'a');
    await device.backup.run();
    expect(device.backup.waitingCount, 1);
    expect(google.files.values.where((f) => f['trashed'] == true), isEmpty);

    // Nor can it be opened.
    final [damaged] = await device.backup.list();
    await expectLater(
      device.backup.download(damaged),
      throwsA(
        isA<BackupException>().having(
          (e) => e.problem,
          'problem',
          BackupProblem.damagedBackup,
        ),
      ),
    );
  });

  test('says so when access is gone, and goes on after connecting', () async {
    final device = await startConnected();
    auth.token = null;
    await create(device, 'a');
    await device.backup.run();
    expect(device.backup.isConnected, isFalse);
    expect(device.backup.problem!.problem, BackupProblem.signedOut);

    auth.token = 'token';
    await device.backup.connect(page);
    await device.backup.run();
    expect(device.backup.problem, isNull);
    expect(google.backups, hasLength(1));
  });

  test('renews an expired token', () async {
    final device = await startConnected();
    google.token = 'new';
    auth.renewedToken = 'new';
    await create(device, 'a');
    await device.backup.run();
    expect(google.backups, hasLength(1));
  });

  test('disconnecting keeps the copies', () async {
    final device = await start();
    await create(device, 'a');
    await device.backup.connect(page);
    await device.backup.run();
    await device.backup.disconnect();
    expect(device.backup.isConnected, isFalse);
    expect(device.settings['googleAccount'], isNull);
    expect(google.backups, hasLength(1));
  });

  test('a project from the phone is the same on the PC', () async {
    final phone = await start(name: 'Android');
    await create(phone, 'a');
    await phone.backup.connect(page);
    final project = await phone.store.open('a');
    final chart = project.history.marks.chart;
    final day = DateTime.utc(2026, 12, 26);
    for (final (number, mark) in [
      (0, Mark.done),
      (1, Mark.mistake),
      (2, Mark.parkedTopLeft),
      (chart.stitchesIn(9).first, Mark.done),
      (chart.stitchesIn(9).last, Mark.parkedBottomRight),
      (chart.firstPiece + 3, Mark.done),
    ]) {
      project.record(Journal.step(project.history.put([number], mark, day)!));
    }
    await project.close();
    await phone.store.finish();
    await phone.backup.run();

    final pc = await startConnected();
    final [copy] = await pc.backup.list();
    final arrived = LabraProject.decode(await pc.backup.download(copy));
    expect(
      jsonEncode(arrived.marks.toRuns()),
      jsonEncode(project.history.marks.toRuns()),
    );
    expect(arrived.history.canUndo, isTrue);
    expect(copy.done, 3);
  });
}
