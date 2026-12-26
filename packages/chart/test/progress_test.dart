import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:test/test.dart';

Chart _chart({
  List<ChartColor> palette = const [ChartColor(color: 0)],
  int side = 40,
  int crosses = 1000,
  Map<int, List<PartStitch>> parts = const {},
  List<LineStitch> lines = const [],
  List<Ornament> ornaments = const [],
}) => Chart(
  width: side,
  height: side,
  palette: palette,
  full: Uint16List(side * side)..fillRange(0, crosses, 1),
  parts: parts,
  lines: lines,
  ornaments: ornaments,
);

void main() {
  group('days', () {
    final today = DateTime(2026, 3, 31);
    DateTime day(int ago, [int hour = 20]) =>
        DateTime(today.year, today.month, today.day - ago, hour);

    /// Marks this many stitches on each day, counted back from today.
    Progress progress(Map<int, int> days, {int before = 0}) {
      final marks = Marks(_chart());
      var at = 0;
      marks.put([for (; at < before; at++) at], Mark.done);
      for (final MapEntry(key: ago, value: count) in days.entries) {
        final last = at + count;
        marks.put([for (; at < last; at++) at], Mark.done, when: day(ago));
      }
      return Progress.of(marks, day(0, 23));
    }

    test('counts by the day of the user', () {
      final marks = Marks(_chart())
        ..put([0, 1], Mark.done, when: day(1, 0))
        ..put([2], Mark.done, when: day(1, 23))
        ..put([3, 4], Mark.done, when: day(0, 0))
        ..put([5], Mark.done)
        ..put([6], Mark.parkedTopLeft, when: day(0))
        ..put([7], Mark.done, when: day(0))
        ..put([7], Mark.left, when: day(0));
      final progress = Progress.of(marks, day(0, 23));
      expect(progress.days, {day(1, 0): 3, day(0, 0): 2});
      expect(progress.doneToday, 2);
      expect(progress.withoutDay, 1);
      expect((progress.done, progress.all, progress.left), (6, 1000, 994));
    });

    test('expects the end from the pace of the last weeks', () {
      // Began ten days ago: 100 stitches in 10 days.
      final some = progress({9: 40, 5: 40, 0: 20}, before: 100);
      expect(some.pace, 10);
      expect(some.expectedEnd, DateTime(2026, 3, 31 + 80));
      // Someone who stitched before has a rest in these four weeks too.
      final old = progress({60: 300, 9: 10, 5: 10, 0: 8});
      expect(old.pace, 1);
      expect(old.expectedEnd, DateTime(2026, 3, 31 + 672));
    });

    test('says nothing if it is too early or too long ago', () {
      expect(progress({}).expectedEnd, isNull);
      expect(progress({1: 10, 0: 10}).expectedEnd, isNull);
      expect(progress({40: 10, 41: 10, 42: 10}).expectedEnd, isNull);
      final done = progress({2: 10, 1: 10, 0: 980});
      expect(done.left, 0);
      expect(done.expectedEnd, isNull);
    });

    test('a day can be taken out', () {
      final marks = Marks(_chart())
        ..put([0, 1, 2], Mark.done, when: day(1))
        ..put([3], Mark.done, when: day(0));
      int seconds(DateTime time) => Marks.secondsOf(time);
      expect(marks.forgetTimes(seconds(day(1, 0)), seconds(day(0, 0))), 3);
      final progress = Progress.of(marks, day(0));
      expect(progress.days, {day(0, 0): 1});
      expect((progress.done, progress.withoutDay), (4, 3));
    });
  });

  group('what to buy', () {
    const dmc = Thread(brand: 'DMC', code: '310', name: 'Black', strands: 2);
    const style = StitchingStyle(countPerInch: 14);

    test('about 1,300 crosses for a skein, with two strands on 14 count', () {
      ThreadNeed need(int crosses, StitchingStyle style) => needsOf(
        Marks(
          _chart(
            side: 60,
            crosses: crosses,
            palette: const [
              ChartColor(color: 0, threads: [dmc]),
            ],
          ),
        ),
        style,
      ).single;
      expect(need(1300, style).skeins, 1);
      expect(need(1340, style).skeins, 2);
      // Smaller squares take less, and more strands take more.
      expect(need(1650, const StitchingStyle(countPerInch: 18)).skeins, 1);
      expect(
        need(1300, const StitchingStyle(countPerInch: 14, strands: 3)).skeins,
        2,
      );
      expect(need(1, style).skeins, 1);
    });

    test('each thread once, also from blends and lines', () {
      const red = Thread(brand: 'DMC', code: '321', strands: 1);
      const madeira = Thread(brand: 'Madeira', code: '2400', strands: 2);
      final marks = Marks(
        _chart(
          crosses: 0,
          palette: const [
            ChartColor(color: 0, threads: [dmc]),
            ChartColor(
              color: 0x800000,
              threads: [
                Thread(brand: 'DMC', code: '310', strands: 1),
                red,
              ],
            ),
            ChartColor(color: 5, threads: [madeira]),
            ChartColor(color: 7),
          ],
          parts: {
            0: [const PartStitch.half(slash: true, color: 1)],
            1: [const PartStitch.half(slash: true, color: 2)],
            2: [const PartStitch.half(slash: true, color: 3)],
          },
          lines: const [LineStitch(0, 5, 10, 5, 1)],
          ornaments: const [
            Ornament(OrnamentKind.bead, 1, 1, 4),
            Ornament(OrnamentKind.bead, 2, 1, 4),
          ],
        ),
      );
      final needs = needsOf(marks, style);
      expect(needs.map((need) => need.thread?.fullCode), [
        'DMC 310', 'DMC 321', 'Madeira 2400', null, //
      ]);
      const side = 0.0254 / 14;
      // Two strands, one in the blend, and one for ten squares of line.
      expect(needs[0].metres, closeTo(side * (5 * 2 + 5 + 50), 1e-9));
      expect(needs[1].metres, closeTo(side * 5, 1e-9));
      // In a blend, a thread keeps its own colour.
      expect(needs[1].color, ThreadBrand.dmc.find('321')!.color);
      expect(needs[2].exactSkeins, closeTo(side * 10 / 60, 1e-9));
      expect((needs[3].beads, needs[3].metres), (2, 0));
    });

    test('says how long the backstitch is that isn’t done', () {
      const style = StitchingStyle(countPerInch: 14);
      final chart = _chart(
        crosses: 10,
        lines: const [LineStitch(0, 0, 10, 0, 1), LineStitch(0, 2, 30, 2, 1)],
      );
      final marks = Marks(chart);
      final all = linesLeftOf(marks, style);
      expect(all.squares, 40);
      // Without any cross, the list says the same.
      final alone = needsOf(
        Marks(_chart(crosses: 0, lines: chart.lines)),
        style,
      ).single;
      expect(all.skeins, closeTo(alone.exactSkeins, 1e-9));
      marks.put([for (var i = 0; i < 10; i++) chart.firstPiece + i], Mark.done);
      final rest = linesLeftOf(marks, style);
      expect(rest.squares, 30);
      expect(rest.skeins, closeTo(all.skeins * 3 / 4, 1e-9));
    });

    test('nothing is left to buy when everything is done', () {
      final chart = _chart(
        palette: const [
          ChartColor(color: 0, threads: [dmc]),
        ],
        lines: const [LineStitch(0.5, 0.25, 7.5, 9, 1)],
        ornaments: const [Ornament(OrnamentKind.knot, 1, 1, 1)],
      );
      final marks = Marks(chart);
      marks.counts;
      marks.put([
        for (var i = 0; i < chart.numberCount; i++)
          if (chart.colorOf(i) != 0) i,
      ], Mark.done);
      final need = needsOf(marks, style).single;
      expect(need.skeins, greaterThan(0));
      expect(need.metresLeft, 0);
      expect(need.skeinsLeft, 0);
    });
  });
}
