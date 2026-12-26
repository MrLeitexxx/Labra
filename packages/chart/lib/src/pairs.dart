import 'chart.dart';
import 'history.dart';
import 'stitches.dart';

/// How to stitch a square with two colours, if the file doesn't say it.
enum PairStyle {
  /// Two three-quarter stitches.
  same,

  /// The darker colour gets the three-quarter stitch, and the lighter one a
  /// quarter stitch.
  darkLarge,

  /// The other way round.
  lightLarge;

  /// The one that [chart] has now, or null if it's a mixture.
  static PairStyle? of(Chart chart) {
    for (final style in values) {
      if (chart.unclear.every((cell) {
        final before = _pairIn(chart, cell);
        return _equal(before, style._applyTo(chart, before));
      })) {
        return style;
      }
    }
    return null;
  }

  /// The chart of [history] with this style. All marks stay.
  MarkHistory applyTo(MarkHistory history) {
    final chart = history.marks.chart;
    // Every stitch stays at its place in the list, so its number stays too.
    return history.movedTo(
      chart.changed(
        parts: {
          ...chart.partsByCell,
          for (final cell in chart.unclear)
            cell: _applyTo(chart, _pairIn(chart, cell)),
        },
      ),
      (number) => number,
    );
  }

  List<PartStitch> _applyTo(Chart chart, List<PartStitch> pair) {
    // By the pattern's own thread, so that another one doesn't change this.
    int light(PartStitch stitch) {
      final color = chart.palette[stitch.color - 1].restored.color;
      return (color >> 16 & 0xff) * 299 +
          (color >> 8 & 0xff) * 587 +
          (color & 0xff) * 114;
    }

    final [a, b] = pair;
    final isFirstDarker = light(a) <= light(b);
    return [
      for (final (i, stitch) in pair.indexed)
        this == same || (isFirstDarker == (i == 0)) == (this == darkLarge)
            ? PartStitch.threeQuarter(
                bare: stitch.ownCorner!.opposite,
                color: stitch.color,
              )
            : PartStitch.quarter(stitch.ownCorner!, stitch.color),
    ];
  }

  static bool _equal(List<PartStitch> a, List<PartStitch> b) =>
      a[0] == b[0] && a[1] == b[1];
}

List<PartStitch> _pairIn(Chart chart, int cell) => [
  for (final number in chart.stitchesIn(cell))
    if (number >= chart.firstPart) chart.parts[number - chart.firstPart],
];
