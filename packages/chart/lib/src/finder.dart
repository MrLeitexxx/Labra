import 'dart:math';
import 'dart:typed_data';

import 'chart.dart';
import 'marks.dart';
import 'shapes.dart';
import 'stitches.dart';

/// A part of the chart, in squares. Not only whole ones.
class Area {
  const Area(this.left, this.top, this.right, this.bottom);

  final double left, top, right, bottom;

  bool contains(double x, double y) =>
      x >= left && x < right && y >= top && y < bottom;
}

/// Finds some of the stitches of a chart, such as all of one colour.
class StitchFinder {
  StitchFinder(
    this.marks, {
    required this.colors,
    this.kinds = const {...StitchKind.values},
    this.onlyLeft = false,
  }) : _wanted = Uint8List(marks.chart.palette.length + 1) {
    for (final color in colors) {
      _wanted[color] = 1;
    }
  }

  final Marks marks;

  /// Positions in the palette, counted from 1.
  final Set<int> colors;
  final Set<StitchKind> kinds;

  /// Leaves out what is done.
  final bool onlyLeft;

  final Uint8List _wanted;

  /// Those that [next] went past already.
  late final _seen = Uint8List(chart.numberCount);

  Chart get chart => marks.chart;

  bool isWanted(int number) =>
      _wanted[chart.colorOf(number)] != 0 &&
      kinds.contains(chart.kindOf(number)) &&
      !(onlyLeft && marks.isDone(number));

  /// Calls [found] for every stitch in [area], or in the whole chart.
  void forEach(
    void Function(int number, double x, double y) found, {
    Area? area,
  }) {
    final inside =
        area ??
        Area(0, 0, chart.width.toDouble() + 1, chart.height.toDouble() + 1);
    final top = max(0, inside.top.floor());
    final bottom = min(chart.height, inside.bottom.ceil());
    if (kinds.contains(StitchKind.full)) {
      final left = max(0, inside.left.floor());
      final right = min(chart.width, inside.right.ceil());
      for (var y = top; y < bottom; y++) {
        for (var x = left; x < right; x++) {
          final number = y * chart.width + x;
          if (_wanted[chart.full[number]] == 0) continue;
          if (onlyLeft && marks.isDone(number)) continue;
          if (!inside.contains(x + 0.5, y + 0.5)) continue;
          found(number, x + 0.5, y + 0.5);
        }
      }
    }
    void check(int number) {
      if (!isWanted(number)) return;
      final (:x, :y) = chart.middleOf(number);
      if (inside.contains(x, y)) found(number, x, y);
    }

    if (kinds.contains(StitchKind.part)) {
      final last = chart.firstPartFrom(bottom * chart.width);
      for (var i = chart.firstPartFrom(top * chart.width); i < last; i++) {
        check(chart.firstPart + i);
      }
    }
    if (kinds.contains(StitchKind.line)) {
      for (var i = chart.firstPiece; i < chart.firstOrnament; i++) {
        check(i);
      }
    }
    if (kinds.contains(StitchKind.ornament)) {
      for (var i = chart.firstOrnament; i < chart.numberCount; i++) {
        check(i);
      }
    }
  }

  int count({Area? area}) {
    var count = 0;
    forEach((_, _, _) => count++, area: area);
    return count;
  }

  /// The stitch closest to [from] that is outside [visible]. Goes on to others
  /// when used again, until it has been everywhere, and then starts over. Null
  /// if [visible] has all of them. Those in [covered] areas are behind
  /// something, so nobody has seen them yet.
  int? next(Spot from, {Area? visible, List<Area> covered = const []}) {
    void see() {
      if (visible == null) return;
      forEach((number, x, y) {
        if (covered.any((area) => area.contains(x, y))) return;
        _seen[number] = 1;
      }, area: visible);
    }

    see();
    final result = _nearest(from.x, from.y);
    if (result != null) return result;
    _seen.fillRange(0, _seen.length, 0);
    see();
    return _nearest(from.x, from.y);
  }

  int? _nearest(double fromX, double fromY) {
    int? nearest;
    var least = double.infinity;
    forEach((number, x, y) {
      if (_seen[number] != 0) return;
      final distance = (x - fromX) * (x - fromX) + (y - fromY) * (y - fromY);
      if (distance < least) (nearest, least) = (number, distance);
    });
    return nearest;
  }
}

extension StitchPlaces on Chart {
  /// The middle of a stitch, in squares from the top left of the chart.
  Spot middleOf(int number) {
    switch (kindOf(number)) {
      case StitchKind.full:
        return (x: number % width + 0.5, y: number ~/ width + 0.5);
      case StitchKind.part:
        final cell = partCells[number - firstPart];
        final at = PartShape.of(parts[number - firstPart], const []).symbolAt;
        return (x: cell % width + at.x, y: cell ~/ width + at.y);
      case StitchKind.line:
        final piece = pieces[number - firstPiece];
        return (
          x: (piece.from.$1 + piece.to.$1) / 2,
          y: (piece.from.$2 + piece.to.$2) / 2,
        );
      case StitchKind.ornament:
        final item = ornaments[number - firstOrnament];
        return (x: item.x, y: item.y);
    }
  }

  /// The stitch at a point, as a user means it who taps there. Only looks for
  /// [kinds]. Lines and ornaments may be up to [reach] squares away.
  int? stitchAt(
    double x,
    double y, {
    Set<StitchKind> kinds = const {...StitchKind.values},
    double reach = 0.2,
  }) {
    int? nearest;
    var least = double.infinity;
    void consider(int number, double distance, double limit) {
      if (distance <= limit && distance < least) {
        (nearest, least) = (number, distance);
      }
    }

    if (kinds.contains(StitchKind.ornament)) {
      for (final (i, item) in ornaments.indexed) {
        consider(
          firstOrnament + i,
          _distance(x - item.x, y - item.y),
          max(reach, 0.35),
        );
      }
    }
    if (kinds.contains(StitchKind.line)) {
      for (final (i, piece) in pieces.indexed) {
        final (x1, y1) = piece.from;
        final (x2, y2) = piece.to;
        // Most are clearly somewhere else.
        if (x < min(x1, x2) - reach || x > max(x1, x2) + reach) continue;
        if (y < min(y1, y2) - reach || y > max(y1, y2) + reach) continue;
        final (dx, dy) = (x2 - x1, y2 - y1);
        final along = ((x - x1) * dx + (y - y1) * dy) / (dx * dx + dy * dy);
        final at = along.clamp(0, 1);
        consider(
          firstPiece + i,
          _distance(x - x1 - at * dx, y - y1 - at * dy),
          reach,
        );
      }
    }
    if (nearest != null) return nearest;
    if (x < 0 || y < 0 || x >= width || y >= height) return null;
    final cell = y.floor() * width + x.floor();
    if (kinds.contains(StitchKind.part)) {
      final numbers = [
        for (final number in stitchesIn(cell))
          if (number >= firstPart) number,
      ];
      final stitches = [for (final n in numbers) parts[n - firstPart]];
      for (final (i, number) in numbers.indexed) {
        final at = PartShape.of(stitches[i], stitches).symbolAt;
        consider(number, _distance(x % 1 - at.x, y % 1 - at.y), 2);
      }
    }
    if (nearest != null) return nearest;
    return kinds.contains(StitchKind.full) && full[cell] != 0 ? cell : null;
  }

  static double _distance(double x, double y) => sqrt(x * x + y * y);

  /// The steps of lines that go through a square or along its edges, and the
  /// ornaments in it.
  List<int> detailsIn(int cell) {
    final (left, top) = (cell % width, cell ~/ width);
    bool isIn(double x, double y) =>
        x >= left && x <= left + 1 && y >= top && y <= top + 1;
    // Those that only touch a corner don't count.
    bool passes(LinePiece piece) {
      final (x1, y1) = piece.from;
      final (dx, dy) = (piece.to.$1 - x1, piece.to.$2 - y1);
      var start = 0.0, end = 1.0;
      for (final (from, change, low) in [(x1, dx, left), (y1, dy, top)]) {
        if (change == 0) {
          if (from < low || from > low + 1) return false;
          continue;
        }
        final a = (low - from) / change, b = (low + 1 - from) / change;
        start = max(start, min(a, b));
        end = min(end, max(a, b));
      }
      return (end - start) * piece.length > 0.01;
    }

    return [
      for (final (i, piece) in pieces.indexed)
        if (passes(piece)) firstPiece + i,
      for (final (i, item) in ornaments.indexed)
        if (isIn(item.x, item.y)) firstOrnament + i,
    ];
  }

  /// All lines of the thread list with the same threads as [color]. They
  /// differ in the number of strands, for example.
  Set<int> sameThreadAs(int color) {
    final code = palette[color - 1].code;
    return {
      color,
      if (code.isNotEmpty)
        for (final (i, other) in palette.indexed)
          if (other.code == code) i + 1,
    };
  }
}
