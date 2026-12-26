import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:test/test.dart';

final _when = DateTime.utc(2026, 12, 26, 20);

const _red = Thread(brand: 'DMC', code: '321', name: 'Red', strands: 2);
const _blue = Thread(brand: 'DMC', code: '820', name: 'Blue', strands: 2);

/// 5 by 3 squares. Number 4 is bare, and number 7 has two three-quarter
/// stitches, which are 15 and 16. Then two lines in 4 and 3 steps, and two
/// knots.
Chart _chart() => Chart(
  width: 5,
  height: 3,
  palette: const [
    ChartColor(color: 0xc72b3b, threads: [_red]),
    ChartColor(color: 0x0e365c, threads: [_blue]),
    ChartColor(color: 0x6a3050, threads: [_red, _blue]),
  ],
  full: Uint16List.fromList([1, 1, 2, 1, 0, 2, 2, 0, 1, 1, 1, 1, 1, 3, 3]),
  parts: const {
    7: [
      PartStitch.threeQuarter(bare: Corner.topLeft, color: 1),
      PartStitch.threeQuarter(bare: Corner.bottomRight, color: 2),
    ],
  },
  lines: const [LineStitch(0, 0, 4, 0, 2), LineStitch(0.5, 1, 3.5, 1, 1)],
  ornaments: const [
    Ornament(OrnamentKind.knot, 1, 1, 1),
    Ornament(OrnamentKind.bead, 2, 2, 2),
  ],
);

/// What each stitch is and how it's marked, without its number.
List<String> _describe(Marks marks, [bool Function(int number)? where]) {
  final chart = marks.chart;
  return [
    for (var i = 0; i < chart.numberCount; i++)
      if (chart.colorOf(i) != 0 && (where == null || where(i)))
        '${switch (chart.kindOf(i)) {
          StitchKind.full => '$i',
          StitchKind.part => '${chart.partCells[i - chart.firstPart]} ${chart.parts[i - chart.firstPart]}',
          StitchKind.line => '${chart.pieces[i - chart.firstPiece]}',
          _ => '${chart.middleOf(i)}',
        }} ${chart.colorOf(i)} ${marks[i].name} ${marks.secondsAt(i)}',
  ]..sort();
}

void main() {
  late MarkHistory history;
  late Chart chart;
  setUp(() {
    chart = _chart();
    history = MarkHistory(Marks(chart));
    // Each stitch gets a time of its own, to tell where it went.
    for (var i = 0; i < chart.numberCount; i++) {
      history.put(
        [i],
        i % 5 == 4 ? Mark.mistake : Mark.done,
        _when.add(Duration(seconds: i)),
      );
    }
  });

  test('a square gets another colour, and keeps its mark', () {
    final next = Correction.cross(chart, 2, 1).applyTo(history)!;
    expect(next.marks.chart.full[2], 1);
    expect(next.marks.isDone(2), isTrue);
    expect(
      _describe(next.marks, (i) => i != 2),
      _describe(history.marks, (i) => i != 2),
    );
    // The old one is as it was.
    expect(chart.full[2], 2);
  });

  test('a cross replaces part stitches', () {
    final next = Correction.cross(chart, 7, 3).applyTo(history)!;
    expect(next.marks.chart.stitchesIn(7), [7]);
    expect(next.marks[7], Mark.left);
    expect(
      _describe(next.marks, (i) => i != 7),
      _describe(history.marks, (i) => i != 15 && i != 16),
    );
  });

  test('a part stitch replaces the one on its side, and a cross', () {
    final other = Correction.part(
      chart,
      7,
      const PartStitch.quarter(Corner.bottomRight, 2),
    ).applyTo(history)!;
    expect(
      [for (final part in other.marks.chart.parts) '$part'],
      ['threeQuarter topLeft topRight bottomLeft: 2', 'quarter bottomRight: 2'],
    );
    final instead = Correction.part(
      chart,
      0,
      const PartStitch.half(slash: true, color: 2),
    ).applyTo(history)!;
    expect(instead.marks.chart.full[0], 0);
    expect(instead.marks.isDone(0), isFalse);
    expect(instead.marks.chart.partCells, [0, 7, 7]);
  });

  test('taking away a step of a line leaves the rest and its marks', () {
    for (final (gone, count) in [(1, 3), (0, 2), (5, 3)]) {
      final number = chart.firstPiece + gone;
      final next = Correction(removed: {number}).applyTo(history)!;
      expect(next.marks.chart.lines, hasLength(count), reason: '$gone');
      expect(
        _describe(next.marks),
        _describe(history.marks, (i) => i != number),
        reason: '$gone',
      );
    }
  });

  test('new lines, knots and colours come at the end', () {
    final next = Correction(
      lines: const [LineStitch(0, 3, 2, 3, 4)],
      ornaments: const [Ornament(OrnamentKind.bead, 3, 3, 4)],
      newColors: const [ChartColor(color: 0xffffff)],
    ).applyTo(history)!;
    expect(next.marks.chart.palette, hasLength(4));
    final symbols = symbolsOf(next.marks.chart);
    expect(symbols.take(3), symbolsOf(chart));
    expect(symbols.toSet(), hasLength(4));
    final all = _describe(next.marks);
    expect(all, containsAll(_describe(history.marks)));
    expect(
      all,
      hasLength(chart.count().fold<int>(0, (n, c) => n + c.all.total) + 3),
    );
    final same = Correction.ornament(
      chart,
      const Ornament(OrnamentKind.knot, 2, 2, 1),
    ).applyTo(history)!;
    expect(same.marks.chart.ornaments, hasLength(2));
  });

  test('says if nothing changes', () {
    expect(Correction.cross(chart, 0, 1).applyTo(history), isNull);
    expect(const Correction(removed: {4}).applyTo(history), isNull);
  });

  test('everything can still be undone, for what is left', () {
    final next = Correction(removed: {0, 15, chart.firstPiece + 1})
        .applyTo(history)!;
    var steps = 0;
    while (next.undo() != null) {
      steps++;
    }
    expect(steps, chart.numberCount - 3 - 1); // Square 7 is only a part.
    expect(next.marks.counts.every((c) => c.done.total == 0), isTrue);
    while (next.redo() != null) {}
    expect(
      _describe(next.marks),
      _describe(
        history.marks,
        (i) => ![0, 15, chart.firstPiece + 1].contains(i),
      ),
    );
  });

  test('any changes, one after the other', () {
    final random = Random(1);
    for (var round = 0; round < 300; round++) {
      var now = history;
      for (var i = 0; i < 6; i++) {
        final chart = now.marks.chart;
        final removed = {
          for (var j = 0; j < random.nextInt(3); j++)
            random.nextInt(chart.numberCount),
        };
        final before = _describe(now.marks, (i) => !removed.contains(i));
        final next = Correction(
          removed: removed,
          lines: [
            if (random.nextBool())
              // Never without a length.
              LineStitch(
                random.nextInt(5).toDouble(),
                random.nextInt(5) / 2,
                random.nextInt(5) + 0.5,
                random.nextInt(5) / 2 + 0.5,
                1,
              ),
          ],
          parts: [
            if (random.nextBool())
              (random.nextInt(15), const PartStitch.quarter(Corner.topLeft, 3)),
          ],
        ).applyTo(now);
        if (next == null) continue;
        final after = _describe(next.marks);
        for (final stitch in before) {
          expect(after.remove(stitch), isTrue, reason: 'round $round: $stitch');
        }
        expect(after.every((stitch) => stitch.endsWith(' left 0')), isTrue);
        // The history fits too.
        final (undo, redo) = next.steps;
        MarkHistory.fromJson(
          next.marks,
          undo:
              (jsonDecode(jsonEncode(MarkHistory.toJson(undo, redo)))
                      as Map)['undo']
                  as List,
          redo: const [],
        );
        now = next;
      }
    }
  });

  group('threads', () {
    const green = Thread(brand: 'Anchor', code: '245', name: 'Green');

    test('replaces one everywhere, and can go back', () {
      final symbols = symbolsOf(chart);
      final next = replaceThread(
        history,
        _red,
        green,
        0x007000,
        colorOf: (_) => 0x000010,
      );
      final [one, two, blend] = next.marks.chart.palette;
      expect(one.code, 'Anchor 245');
      expect(one.color, 0x007000);
      expect(one.threads.single.strands, 2);
      expect(one.original!.code, 'DMC 321');
      expect(two.original, isNull);
      expect(blend.code, 'Anchor 245 + DMC 820');
      expect(blend.color, 0x003808);
      expect(symbolsOf(next.marks.chart), symbols);
      expect(_describe(next.marks), _describe(history.marks));

      // A second time, it still knows the first one.
      const black = Thread(brand: 'DMC', code: '310');
      final again = replaceThread(next, green, black, 0);
      expect(again.marks.chart.palette.first.original!.code, 'DMC 321');
      final back = restoreThread(again, black).marks.chart.palette;
      expect(
        [for (final c in back) c.code],
        [for (final c in chart.palette) c.code],
      );
      expect(
        [for (final c in back) c.color],
        [for (final c in chart.palette) c.color],
      );
      expect(back.every((c) => c.original == null), isTrue);
    });

    test('changes only one line of the list', () {
      final next = setThread(history, 2, green, 0x007000).marks.chart.palette;
      expect(next.map((c) => c.code), [
        'DMC 321', 'Anchor 245', 'DMC 321 + DMC 820', //
      ]);
    });

    test('finds threads by number first', () {
      expect(searchThreads('310').first.code, '310');
      expect(searchThreads('dmc 310').first.brand, ThreadBrand.dmc);
      expect(searchThreads('no such thread'), isEmpty);
      final near = nearestThreads(0x000000);
      expect(near, hasLength(8));
      expect(near.first.code, '310');
    });
  });
}
