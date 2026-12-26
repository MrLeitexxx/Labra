import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:test/test.dart';

void main() {
  const dark = ChartColor(color: 0x202020), light = ChartColor(color: 0xf0f0f0);
  const left = PartStitch.threeQuarter(bare: Corner.bottomRight, color: 1);
  const right = PartStitch.threeQuarter(bare: Corner.topLeft, color: 2);

  Chart chart({Set<int> unclear = const {1, 2}}) => Chart(
    width: 4,
    height: 1,
    palette: const [dark, light],
    full: Uint16List(4),
    parts: const {
      0: [left, right],
      1: [left, right],
      2: [right, left],
      3: [left],
    },
    unclear: unclear,
  );

  List<PartKind> kinds(Chart chart) => [
    for (final stitch in chart.parts) stitch.kind,
  ];
  const large = PartKind.threeQuarter, small = PartKind.quarter;

  test('changes only the squares that the file left open', () {
    final history = MarkHistory(Marks(chart()));
    expect(PairStyle.of(chart()), PairStyle.same);
    final darker = PairStyle.darkLarge.applyTo(history);
    expect(kinds(darker.marks.chart), [
      large, large, large, small, small, large, large, //
    ]);
    expect(PairStyle.of(darker.marks.chart), PairStyle.darkLarge);
    final lighter = PairStyle.lightLarge.applyTo(darker);
    expect(kinds(lighter.marks.chart), [
      large, large, small, large, large, small, large, //
    ]);
    expect(PairStyle.of(lighter.marks.chart), PairStyle.lightLarge);
    final back = PairStyle.same.applyTo(lighter).marks.chart;
    expect(back.parts, chart().parts);
  });

  test('marks and undo stay with their stitch', () {
    final history = MarkHistory(Marks(chart()));
    history.begin(Mark.done, DateTime.utc(2026));
    // The light one of the first pair that isn't clear.
    history.add([4 + 3]);
    history.end();
    final next = PairStyle.darkLarge.applyTo(history);
    final stitch = next.marks.chart.parts[3];
    expect((stitch.color, stitch.kind), (2, small));
    expect(next.marks.isDone(4 + 3), isTrue);
    next.undo();
    expect(next.marks.isDone(4 + 3), isFalse);
  });

  test('another thread doesn’t change which one is large', () {
    var history = MarkHistory(Marks(chart()));
    history = PairStyle.darkLarge.applyTo(history);
    history = setThread(history, 1, const Thread(code: 'White'), 0xffffff);
    expect(PairStyle.of(history.marks.chart), PairStyle.darkLarge);
  });

  test('a square that the user corrects is clear', () {
    final history = MarkHistory(Marks(chart()));
    final next = Correction.part(
      chart(),
      1,
      const PartStitch.threeQuarter(bare: Corner.topLeft, color: 1),
    ).applyTo(history)!;
    expect(next.marks.chart.unclear, {2});
  });

  test('only squares with such a pair can be unclear', () {
    expect(chart(unclear: {1, 3, 9}).unclear, {1});
  });
}
