import 'dart:io';
import 'dart:typed_data';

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
