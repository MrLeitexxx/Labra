import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/saving/project_store.dart';

import '../helpers.dart';

void main() {
  late Directory folder;
  late ProjectStore store;
  setUp(() {
    folder = Directory.systemTemp.createTempSync('labra_store');
    store = ProjectStore(folder.path);
  });
  tearDown(() async {
    await store.finish();
    folder.deleteSync(recursive: true);
  });

  final now = DateTime.utc(2026, 12, 26);
  Future<void> create(String id, {String title = 'Boat', String? source}) =>
      store.create(
        LabraProject(id: id, title: title, marks: Marks(smallChart())),
        source: source,
      );
  File file(String id, String name) =>
      File('${folder.path}/projects/$id/$name');

  /// Marks a stitch as the app does it.
  void mark(SavedProject project, int number, [Mark mark = Mark.done]) =>
      project.record(Journal.step(project.history.put([number], mark, now)!));

  test('keeps projects, and lists the last used first', () async {
    expect(await store.list(), isEmpty);
    await create('a', source: 'x');
    await create('b', title: 'Ship');
    expect(
      [for (final info in await store.list()) info.title],
      ['Ship', 'Boat'],
    );

    final project = await store.open('a');
    expect(project.title, 'Boat');
    mark(project, 0);
    mark(project, 1);
    await project.close();
    // Opening it made it the last one used.
    final [a, _] = await store.list();
    expect(a.id, 'a');
    expect(a.done, 2);
    expect(a.total, 26);
    expect(a.source, 'x');
  });

  test('knows when a project was used, also from the first versions', () async {
    await create('a');
    file('a', 'info.json').writeAsStringSync(
      '{"title": "Boat", "done": 0, "total": 26, "opened": 1782475200}',
    );
    final [info] = await store.list();
    expect(info.opened.toUtc(), DateTime.utc(2026, 6, 26, 12));
  });

  test('everything is there again, also undo and what was on screen', () async {
    await create('a');
    var project = await store.open('a');
    mark(project, 0);
    mark(project, 1, Mark.parkedBottomLeft);
    project.saveView({'scale': 12.5});
    await project.close();
    project = await store.open('a');
    expect(project.view, {'scale': 12.5});
    expect(project.history.marks.isDone(0), isTrue);
    expect(project.history.marks.parked, [1]);
    // The project file has it all, so there is no journal.
    expect(file('a', 'journal.0').existsSync(), isFalse);
    expect(file('a', 'journal.1').existsSync(), isFalse);
    project.history.undo();
    project.record(Journal.undo());
    await project.close();
    project = await store.open('a');
    expect(project.history.marks.parked, isEmpty);
    expect(project.history.canRedo, isTrue);
    await project.close();
  });

  test('goes on after half a line', () async {
    await create('a');
    final path = file('a', 'journal.0').path;
    final line = Journal.step(
      MarkHistory(Marks(smallChart())).put([0], Mark.done, now)!,
    );
    File(path).writeAsBytesSync([...line, ...line.take(12)]);
    final project = await store.open('a');
    expect(project.history.marks.isDone(0), isTrue);
    mark(project, 1);
    // What the next start would find if the app stopped now.
    final copy = MarkHistory(Marks(smallChart()));
    expect(Journal.replay(File(path).readAsBytesSync(), copy).count, 2);
    expect(copy.marks.isDone(1), isTrue);
    await project.close();
  });

  test('changes while the project file is being written stay', () async {
    await create('a');
    var project = await store.open('a');
    for (var i = 0; i < 4; i++) {
      mark(project, i);
      final saving = project.save();
      mark(project, 40 + i);
      if (i.isEven) await saving;
    }
    await project.close();
    project = await store.open('a');
    expect(project.history.marks.counts[0].done.full, 8);
    await project.close();
  });

  test('uses an earlier copy if the project file is damaged', () async {
    await create('a');
    var project = await store.open('a');
    mark(project, 0);
    await project.save();
    mark(project, 1);
    await project.save();
    await project.close();
    await store.finish();
    final broken = file('a', 'project.labra');
    broken.writeAsBytesSync(broken.readAsBytesSync().sublist(0, 200));
    project = await store.open('a');
    expect(
      project.restoredFrom,
      DateTime.now().toIso8601String().substring(0, 10),
    );
    expect(project.history.marks.chart.title, 'Small');
    expect(file('a', 'damaged.labra').existsSync(), isTrue);
    mark(project, 2);
    await project.close();
    project = await store.open('a');
    expect(project.restoredFrom, isNull);
    expect(project.history.marks.isDone(2), isTrue);
    await project.close();
  });

  test('keeps copies of the last three days', () async {
    await create('a');
    final copies = Directory('${folder.path}/projects/a/copies')..createSync();
    for (final day in ['2025-01-01', '2025-01-02', '2025-01-03']) {
      File('${copies.path}/$day.labra').writeAsBytesSync([1]);
    }
    final project = await store.open('a');
    mark(project, 0);
    await project.save();
    await project.close();
    await store.finish();
    expect(
      [for (final file in copies.listSync()) file.uri.pathSegments.last]
        ..sort(),
      [
        '2025-01-02.labra',
        '2025-01-03.labra',
        '${DateTime.now().toIso8601String().substring(0, 10)}.labra',
      ],
    );
  });

  test('tells if saving fails, and catches up later', () async {
    await create('a');
    final project = await store.open('a');
    final trouble = <bool>[];
    project.onTrouble = trouble.add;
    // A folder in its place, so that it can't be written.
    final journal = Directory(file('a', 'journal.0').path)..createSync();
    mark(project, 0);
    mark(project, 1);
    expect(trouble, [true]);
    journal.deleteSync();
    mark(project, 2);
    expect(trouble, [true, false]);
    final copy = MarkHistory(Marks(smallChart()));
    Journal.replay(File(journal.path).readAsBytesSync(), copy);
    expect(copy.marks.counts[0].done.full, 3);
    await project.close();
  });

  test('changes the name, gives a copy, and deletes', () async {
    await create('a');
    // Left by an app that stopped.
    final line = Journal.step(
      MarkHistory(Marks(smallChart())).put([0], Mark.done, now)!,
    );
    file('a', 'journal.0').writeAsBytesSync(line);
    await store.rename('a', 'My boat');
    expect((await store.list()).single.title, 'My boat');
    final copy = LabraProject.decode(await store.export('a'));
    expect(copy.title, 'My boat');
    expect(copy.marks.isDone(0), isTrue);
    await store.delete('a');
    expect(await store.list(), isEmpty);
    expect(Directory('${folder.path}/projects').listSync(), isEmpty);
  });

  test('a project without its info is still in the list', () async {
    await create('a');
    file('a', 'info.json').writeAsStringSync('{');
    expect((await store.list()).single.title, 'Boat');
    // And nothing that was only half made.
    Directory('${folder.path}/projects/unfinished.b').createSync();
    expect(await store.list(), hasLength(1));
    await store.cleanUp();
    expect(
      Directory('${folder.path}/projects/unfinished.b').existsSync(),
      isFalse,
    );
  });

  /// What the next start would find if the app stopped now.
  Future<SavedProject> openCopy(String id) async {
    final copy = Directory('${folder.path}/projects/copy');
    if (copy.existsSync()) copy.deleteSync(recursive: true);
    copy.createSync();
    for (final file in Directory(
      '${folder.path}/projects/$id',
    ).listSync().whereType<File>()) {
      final name = file.uri.pathSegments.last;
      if (name != 'lock') file.copySync('${copy.path}/$name');
    }
    return store.open('copy');
  }

  group('a corrected chart', () {
    test('keeps old and new marks, also if the app stops', () async {
      await create('a');
      final project = await store.open('a');
      final chart = project.history.marks.chart;
      final knot = chart.firstOrnament;
      mark(project, 0);
      mark(project, knot);
      // Takes away two steps of the line, so that the knot moves.
      final next = Correction(
        removed: {chart.firstPiece, chart.firstPiece + 1},
        full: {5 * 40 + 5: 2},
      ).applyTo(project.history)!;
      expect(await project.changeChart(next), isTrue);
      expect(project.history, same(next));
      mark(project, 5 * 40 + 5);
      for (final stopped in [true, false]) {
        if (!stopped) await project.close();
        final again = stopped ? await openCopy('a') : await store.open('a');
        final marks = again.history.marks;
        expect(marks.chart.full[5 * 40 + 5], 2);
        expect(marks.chart.pieces, hasLength(8));
        expect(marks.isDone(knot - 2), isTrue);
        expect(marks.isDone(5 * 40 + 5), isTrue);
        expect(marks.counts.fold(0, (sum, c) => sum + c.done.total), 3);
        // Everything can still be undone.
        while (again.history.undo() != null) {}
        expect(marks.counts.fold(0, (sum, c) => sum + c.done.total), 0);
        await again.close();
        await store.finish();
      }
    });

    test('one after the other, while the first is being saved', () async {
      await create('a');
      final project = await store.open('a');
      final saving = <Future<bool>>[];
      for (var i = 0; i < 5; i++) {
        saving.add(
          project.changeChart(
            Correction(full: {600 + i: 1}).applyTo(project.history)!,
          ),
        );
        // This can't go to a journal yet.
        mark(project, 600 + i);
        if (i == 2) {
          await Future<void>.delayed(const Duration(milliseconds: 30));
        }
      }
      expect(await Future.wait(saving), everyElement(isTrue));
      mark(project, 1);
      final copy = await openCopy('a');
      final marks = copy.history.marks;
      expect(
        [for (var i = 600; i < 605; i++) marks.chart.full[i]],
        [
          1, 1, 1, 1, 1, //
        ],
      );
      expect(
        [for (var i = 600; i < 605; i++) marks.isDone(i)],
        [
          true, true, true, true, true, //
        ],
      );
      expect(marks.isDone(1), isTrue);
      await copy.close();
      await project.close();
    });

    test('is saved later if that fails at first', () async {
      await create('a');
      final project = await store.open('a');
      final trouble = <bool>[];
      project.onTrouble = trouble.add;
      final inTheWay = File(file('a', 'project.labra.saving/x').path)
        ..createSync(recursive: true);
      final next = Correction(full: {600: 1}).applyTo(project.history)!;
      expect(await project.changeChart(next), isFalse);
      mark(project, 600);
      await project.save();
      expect(trouble, [true]);
      // The old chart is still whole, without marks that aren't for it.
      final old = await openCopy('a');
      expect(old.history.marks.chart.full[600], 0);
      expect(old.history.marks.counts[0].done.total, 0);
      await old.close();

      inTheWay.parent.deleteSync(recursive: true);
      mark(project, 0);
      await project.save();
      expect(trouble, [true, false]);
      final copy = await openCopy('a');
      expect(copy.history.marks.isDone(600), isTrue);
      expect(copy.history.marks.isDone(0), isTrue);
      await copy.close();
      await project.close();
    });
  });

  test('has a picture, and another one after a correction', () async {
    await create('a');
    final before = await store.pictureOf('a');
    expect(before!.take(4), [0x89, 0x50, 0x4e, 0x47]);
    expect(file('a', 'picture.png').readAsBytesSync(), before);
    final project = await store.open('a');
    await project.changeChart(
      Correction(full: {for (var i = 800; i < 1200; i++) i: 2})
          .applyTo(project.history)!,
    );
    await project.close();
    final after = await store.pictureOf('a');
    expect(after, isNot(before));
    // Deleting waits for a picture that is being made.
    file('a', 'picture.png').deleteSync();
    final late = store.pictureOf('a');
    await store.delete('a');
    await late;
    expect(await store.pictureOf('a'), isNull);
    expect(Directory('${folder.path}/projects').listSync(), isEmpty);
  });

  test('knows what the user said about a project', () async {
    await create('a');
    Future<ProjectStatus> status() async => (await store.list()).single.status;
    expect(await status(), ProjectStatus.planned);
    await store.setStatus('a', ProjectStatus.paused);
    expect(await status(), ProjectStatus.paused);
    var project = await store.open('a');
    expect(project.details.status, ProjectStatus.paused);
    project.details = project.details.withStyle(
      countPerInch: 18,
      strands: 1,
      lineStrands: null,
    );
    // Stitching ends the pause.
    mark(project, 0);
    await project.close();
    expect(await status(), ProjectStatus.active);
    project = await store.open('a');
    expect(project.details.status, isNull);
    expect((project.details.countPerInch, project.details.strands), (18, 1));
    await project.close();
    // What follows from the marks isn't a choice.
    await store.setStatus('a', ProjectStatus.finished);
    await store.setStatus('a', ProjectStatus.active);
    project = await store.open('a');
    expect(project.details.status, isNull);
    await project.close();
    final copy = LabraProject.decode(await store.export('a'));
    expect(copy.details.countPerInch, 18);
  });

  test(
    'tells how two copies differ, and puts one in place of the other',
    () async {
      await create('a', source: 'x');
      var project = await store.open('a');
      mark(project, 0);
      await project.close();
      final copy = await store.export('a');
      expect(await store.compare('a', copy), isNull);

      project = await store.open('a');
      mark(project, 1);
      mark(project, 2);
      // Also what isn't in the project file yet.
      final (:here, :there) = (await store.compare('a', copy))!;
      expect((here.done, there.done, there.total), (3, 1, 26));
      expect(there.marked, now);
      if (Platform.isWindows) {
        await expectLater(
          ProjectStore(folder.path).replace(LabraProject.decode(copy)),
          throwsA(isA<ProjectInUseException>()),
        );
      }
      await project.close();
      await store.finish();
      expect(await store.pictureOf('a'), isNotNull);

      // As if the app was stopped with something in the journal.
      final revision = LabraProject.decode(
        file('a', 'project.labra').readAsBytesSync(),
      ).revision;
      final history = LabraProject.decode(copy).history;
      file(
        'a',
        'journal.$revision',
      ).writeAsBytesSync(Journal.step(history.put([40], Mark.done, now)!));
      await store.replace(LabraProject.decode(copy));
      expect(file('a', 'picture.png').existsSync(), isFalse);
      project = await store.open('a');
      final marks = project.history.marks;
      expect(
        [
          for (final number in [0, 1, 2, 40]) marks.isDone(number),
        ],
        [true, false, false, false],
      );
      expect(project.info.source, 'x');
      mark(project, 3);
      await project.close();
      await store.finish();
      final after = LabraProject.decode(await store.export('a'));
      expect(after.marks.isDone(0), isTrue);
      expect(after.marks.isDone(3), isTrue);
      expect(after.title, 'Boat');
      // The other one isn't lost.
      final replaced = LabraProject.decode(
        file('a', 'replaced.labra').readAsBytesSync(),
      );
      expect(replaced.marks.isDone(2), isTrue);
      expect(replaced.marks.isDone(40), isTrue);
    },
  );

  test('never replaces a project from a newer version', () async {
    await create('a');
    final copy = LabraProject.decode(await store.export('a'));
    final archive = ZipDecoder().decodeBytes(
      file('a', 'project.labra').readAsBytesSync(),
    );
    final manifest = jsonDecode(
      utf8.decode(archive.findFile('manifest.json')!.content),
    ) as Map;
    manifest['version'] = {'major': 99, 'minor': 0};
    archive.add(ArchiveFile.string('manifest.json', jsonEncode(manifest)));
    final newer = ZipEncoder().encodeBytes(archive);
    file('a', 'project.labra').writeAsBytesSync(newer);
    await expectLater(store.replace(copy), throwsA(isA<NewerFileException>()));
    expect(file('a', 'project.labra').readAsBytesSync(), newer);
  });

  test('a copy has every mark on another device', () async {
    await create('a');
    final project = await store.open('a');
    final MarkHistory(marks: Marks(:chart)) = project.history;
    for (final (number, kind) in [
      (0, Mark.done),
      (1, Mark.mistake),
      (2, Mark.parkedTopLeft),
      (chart.stitchesIn(9).first, Mark.done),
      (chart.stitchesIn(9).last, Mark.parkedBottomRight),
      (chart.firstPiece + 3, Mark.done),
    ]) {
      mark(project, number, kind);
    }
    await project.close();
    final copy = await store.export('a');

    final other = ProjectStore('${folder.path}/other');
    await other.create(LabraProject.decode(copy));
    final arrived = await other.open('a');
    expect(arrived.history.marks.toRuns(), project.history.marks.toRuns());
    expect(arrived.history.canUndo, isTrue);
    expect(arrived.info.done, 3);
    await arrived.close();
    await other.finish();
  });

  test('two windows can’t change the same project', () async {
    await create('a');
    final project = await store.open('a');
    if (Platform.isWindows) {
      await expectLater(
        ProjectStore(folder.path).open('a'),
        throwsA(isA<ProjectInUseException>()),
      );
    }
    await project.close();
    await (await store.open('a')).close();
  });

  test('knows a file that it has seen before', () {
    final bytes = Uint8List.fromList([1, 2, 3]);
    expect(ProjectStore.sourceOf(bytes, 0), ProjectStore.sourceOf(bytes, 0));
    expect(
      ProjectStore.sourceOf(bytes, 0),
      isNot(ProjectStore.sourceOf(bytes, 1)),
    );
    expect(
      ProjectStore.sourceOf(bytes, 0),
      isNot(ProjectStore.sourceOf(Uint8List.fromList([1, 2, 4]), 0)),
    );
  });
}
