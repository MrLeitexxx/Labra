import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:test/test.dart';

Chart smallChart() => Chart(
  title: 'Boat',
  width: 6,
  height: 4,
  palette: const [ChartColor(color: 0), ChartColor(color: 1)],
  full: Uint16List.fromList([for (var i = 0; i < 24; i++) i % 3]),
  parts: const {
    3: [
      PartStitch.threeQuarter(bare: Corner.topLeft, color: 1),
      PartStitch.threeQuarter(bare: Corner.bottomRight, color: 2),
    ],
  },
  lines: const [LineStitch(0, 0, 4, 0, 2)],
);

/// Does something at random. Gives the line for the journal, or null.
Uint8List? change(MarkHistory history, Random random, int time) {
  switch (random.nextInt(8)) {
    case 0:
      return history.undo() == null ? null : Journal.undo();
    case 1:
      return history.redo() == null ? null : Journal.redo();
    default:
      final step = history.put(
        [
          for (var i = 0; i < 1 + random.nextInt(5); i++)
            random.nextInt(history.marks.chart.numberCount),
        ],
        Mark.values[random.nextInt(Mark.values.length)],
        DateTime.fromMillisecondsSinceEpoch(time * 1000),
      );
      return step == null ? null : Journal.step(step);
  }
}

void main() {
  test('gives back every change, wherever the app stopped', () {
    final chart = smallChart();
    final history = MarkHistory(Marks(chart));
    final random = Random(3);
    final bytes = BytesBuilder();
    // How long the journal was after each change, and what the marks were.
    final states = [(0, '[]')];
    for (var i = 1; i < 60; i++) {
      final line = change(history, random, i);
      if (line == null) continue;
      bytes.add(line);
      states.add((bytes.length, '${history.marks.toRuns()}'));
    }
    final all = bytes.takeBytes();
    for (var end = 0; end <= all.length; end++) {
      final copy = MarkHistory(Marks(chart));
      final (:count, :length) = Journal.replay(
        Uint8List.sublistView(all, 0, end),
        copy,
      );
      final (expectedLength, marks) = states[count];
      expect(length, expectedLength);
      expect(length, lessThanOrEqualTo(end));
      expect('${copy.marks.toRuns()}', marks);
      if (count + 1 < states.length) {
        expect(states[count + 1].$1, greaterThan(end));
      }
    }
  });

  test('stops at damage, and does not fail', () {
    final chart = smallChart();
    final history = MarkHistory(Marks(chart));
    final lines = [
      for (var i = 1; i < 5; i++)
        Journal.step(history.put([3 * i + 1], Mark.done, DateTime.now())!),
    ];
    final good = Uint8List.fromList([for (final line in lines) ...line]);
    final random = Random(5);
    for (var i = 0; i < 300; i++) {
      final bad = Uint8List.fromList(good);
      final at = random.nextInt(bad.length);
      bad[at] ^= 1 << random.nextInt(8);
      final copy = MarkHistory(Marks(chart));
      final (:count, :length) = Journal.replay(bad, copy);
      expect(length, lessThanOrEqualTo(at));
      expect(copy.marks.counts.fold(0, (n, c) => n + c.done.total), count);
    }
  });

  group('a project file', () {
    LabraProject project() {
      final history = MarkHistory(Marks(smallChart()))
        ..put([1, 2], Mark.done, DateTime.utc(2026))
        ..put([4], Mark.parkedTopLeft, DateTime.utc(2026))
        ..undo();
      return LabraProject(
        id: 'a',
        title: 'Boat',
        marks: history.marks,
        history: history,
        revision: 4,
        original: OriginalFile('boat.oxs', Uint8List.fromList([1, 2, 3])),
        extra: const {'later': true},
        otherFiles: {'later.bin': Uint8List(9)},
      );
    }

    test('keeps what can be undone', () {
      final copy = LabraProject.decode(project().encode());
      expect(copy.revision, 4);
      expect(copy.history.canRedo, isTrue);
      copy.history.redo();
      expect(copy.marks.parked, [4]);
      copy.history
        ..undo()
        ..undo();
      expect(copy.marks.toRuns(), isEmpty);
    });

    test('gets new marks, and everything else stays', () {
      final old = project();
      final bytes = old.encode();
      old.history.put([5], Mark.mistake, DateTime.utc(2027));
      final next = LabraProject.decode(
        LabraProject.update(bytes, marks: MarksCopy(old.history), revision: 5),
      );
      expect(next.marks.toRuns(), old.marks.toRuns());
      expect(next.marks.mistakes, [5]);
      expect(next.history.canUndo, isTrue);
      expect(next.revision, 5);
      expect(next.id, 'a');
      expect(next.title, 'Boat');
      expect(next.chart.full, old.chart.full);
      expect(next.original!.name, 'boat.oxs');
      expect(next.original!.bytes, [1, 2, 3]);
      expect(next.extra, {'later': true});
      expect(next.otherFiles['later.bin'], hasLength(9));

      final renamed = LabraProject.decode(
        LabraProject.update(bytes, title: 'Ship'),
      );
      expect(renamed.title, 'Ship');
      expect(renamed.revision, 4);
      expect(renamed.marks.toRuns(), project().marks.toRuns());
    });

    test('with an unreadable history still has all marks', () {
      final old = ZipDecoder().decodeBytes(project().encode());
      final archive = Archive();
      for (final file in old) {
        archive.add(
          file.name == 'history.json'
              ? ArchiveFile.string(file.name, '{"undo": [[1, 2, 3]]}')
              : file,
        );
      }
      final copy = LabraProject.decode(ZipEncoder().encodeBytes(archive));
      expect(copy.marks.toRuns(), project().marks.toRuns());
      expect(copy.history.canUndo, isFalse);
    });
  });
}
