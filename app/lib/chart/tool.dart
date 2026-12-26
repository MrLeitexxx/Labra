import 'dart:ui';

import 'package:chart/chart.dart';

/// What one finger does on the chart. Two fingers always move it.
enum Tool {
  /// Moves the chart. A tap tells what is in a square.
  move,

  /// Marks what is done, with a tap or a drag.
  mark,

  /// Chooses a rectangle with a drag, or a block of 10 by 10 with a tap.
  area,

  /// Chooses all connected stitches of one colour with a tap.
  connected,

  /// Parks a thread.
  park,

  /// Marks what has to be unpicked.
  mistake,
}

/// Stitches that people do at different times, so one is never marked together
/// with another by accident.
enum StitchGroup {
  crosses({StitchKind.full, StitchKind.part}),
  lines({StitchKind.line}),
  knots({StitchKind.knot}),
  beads({StitchKind.bead});

  const StitchGroup(this.kinds);

  final Set<StitchKind> kinds;
}

/// What a tap did, if the user should know.
enum TapResult {
  changed,

  /// There is nothing here for this tool.
  nothing,

  /// Done stitches are protected.
  locked,

  /// A thread can only be parked at a stitch that isn't done.
  alreadyDone,

  /// Only crosses can have a parked thread.
  onlyCrosses,
}

/// Stitches that the user chose, to do something with all of them.
class Selection {
  /// Everything in a rectangle, in whole squares.
  Selection.area(Chart chart, Iterable<int> numbers, Rect this.area)
    : path = null,
      linePath = null {
    _sort(chart, numbers);
  }

  /// Connected stitches.
  Selection.connected(Chart chart, Iterable<int> numbers)
    : area = null,
      path = _outlineOf(chart, numbers),
      linePath = _linesOf(chart, numbers) {
    _sort(chart, numbers);
  }

  /// In squares.
  final Rect? area;

  /// The squares and the lines, if it isn't a rectangle.
  final Path? path, linePath;

  final byGroup = <StitchGroup, List<int>>{};

  /// Which of [byGroup] to use. The user can change this.
  final groups = <StitchGroup>{};

  Iterable<int> get numbers => groups.expand((group) => byGroup[group]!);

  void _sort(Chart chart, Iterable<int> numbers) {
    for (final number in numbers) {
      final kind = chart.kindOf(number);
      final group = StitchGroup.values.firstWhere(
        (group) => group.kinds.contains(kind),
      );
      (byGroup[group] ??= []).add(number);
    }
    // Crosses come first for most people, and backstitch at the very end.
    groups.addAll(StitchGroup.values.where(byGroup.containsKey).take(1));
  }

  static Path _outlineOf(Chart chart, Iterable<int> numbers) {
    final path = Path();
    final full = [
      for (final number in numbers)
        if (number < chart.firstPart) number,
    ]..sort();
    // Squares beside each other make one long rectangle.
    for (var from = 0; from < full.length;) {
      var to = from + 1;
      while (to < full.length &&
          full[to] == full[to - 1] + 1 &&
          full[to] % chart.width != 0) {
        to++;
      }
      path.addRect(
        Rect.fromLTWH(
          (full[from] % chart.width).toDouble(),
          (full[from] ~/ chart.width).toDouble(),
          (to - from).toDouble(),
          1,
        ),
      );
      from = to;
    }
    for (final number in numbers) {
      if (chart.kindOf(number) != StitchKind.part) continue;
      final cell = chart.partCells[number - chart.firstPart];
      final shape = PartShape.of(
        chart.parts[number - chart.firstPart],
        const [],
      );
      path.addPolygon([
        for (final (:x, :y) in shape.outline)
          Offset(cell % chart.width + x, cell ~/ chart.width + y),
      ], true);
    }
    return path;
  }

  static Path _linesOf(Chart chart, Iterable<int> numbers) {
    final path = Path();
    for (final number in numbers) {
      if (chart.kindOf(number) == StitchKind.line) {
        final LinePiece(:from, :to) = chart.pieces[number - chart.firstPiece];
        path
          ..moveTo(from.$1, from.$2)
          ..lineTo(to.$1, to.$2);
      } else if (number >= chart.firstOrnament) {
        final (:x, :y) = chart.middleOf(number);
        path.addOval(Rect.fromCircle(center: Offset(x, y), radius: 0.5));
      }
    }
    return path;
  }
}
