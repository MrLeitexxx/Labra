import 'package:chart/chart.dart';

/// A chart from a file, and what the user should know about it.
class OpenedChart {
  OpenedChart(this.chart, {Marks? marks, this.problems = const [], this.name})
    : marks = marks ?? Marks(chart);

  final Chart chart;

  /// What was already marked as done in the file.
  final Marks marks;

  /// What couldn't be read, or only in part. Never leave this out: a chart
  /// with missing stitches looks complete.
  final List<Problem> problems;

  /// Tells it apart if the file has several charts.
  final String? name;
}

enum ProblemKind {
  /// A stitch that Labra can't show. [Problem.detail] is its name in the file.
  unknownStitch,

  /// A stitch outside the chart.
  outside,

  /// A stitch with a colour that isn't in the thread list.
  unknownColor,

  /// Two full stitches in one square. The last one counts.
  twice,

  /// Two colours share a square, and the file doesn't say whether one of them
  /// is only a quarter stitch. Nothing is missing.
  unclearPart,

  /// The file has other pictures or texts that Labra doesn't show.
  other,
}

class Problem {
  const Problem(this.kind, this.count, {this.detail = ''});

  final ProblemKind kind;
  final String detail;

  /// How many stitches it's about.
  final int count;

  @override
  String toString() =>
      '$count × ${kind.name}${detail.isEmpty ? '' : ' ($detail)'}';
}

/// Counts problems while a file is read.
class ProblemCounter {
  final _counts = <(ProblemKind, String), int>{};

  void add(ProblemKind kind, [String detail = '']) =>
      _counts.update((kind, detail), (n) => n + 1, ifAbsent: () => 1);

  List<Problem> get problems => [
    for (final MapEntry(key: (kind, detail), value: count) in _counts.entries)
      Problem(kind, count, detail: detail),
  ];
}
