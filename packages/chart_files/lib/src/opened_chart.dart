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

  /// A square of a PDF that can be read in more than one way, for example
  /// because two pages show it differently.
  unclearSquare,

  /// The file has other pictures or texts that Labra doesn't show.
  other,

  /// Labra knows this kind of file only from a description, so a mistake is
  /// possible. [Problem.detail] is the program and its version.
  untested,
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

  void add(ProblemKind kind, [String detail = '', int count = 1]) =>
      _counts.update((kind, detail), (n) => n + count, ifAbsent: () => count);

  List<Problem> get problems => [
    for (final MapEntry(key: (kind, detail), value: count) in _counts.entries)
      Problem(kind, count, detail: detail),
  ];
}

/// Labra knows the program that made this file, but not this version of it.
///
/// Reading it anyway could give a chart with wrong stitches.
class UnknownVersionException extends FormatException {
  const UnknownVersionException(this.version) : super('Unknown version');

  /// Empty if the file doesn't say it.
  final String version;

  @override
  String toString() => 'Unknown version: $version';
}
