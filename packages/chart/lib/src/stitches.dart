import 'dart:math';

/// The four corners of a square.
enum Corner {
  topLeft,
  topRight,
  bottomLeft,
  bottomRight;

  int get bit => 1 << index;
  bool get isLeft => index.isEven;
  bool get isTop => index < 2;
  Corner get opposite => values[3 - index];

  static Corner at({required bool left, required bool top}) =>
      values[(top ? 0 : 2) + (left ? 0 : 1)];
}

enum PartKind {
  /// From one corner to the middle.
  quarter,

  /// From one corner to the opposite one.
  half,

  /// A half stitch and a quarter stitch.
  threeQuarter,

  /// A complete small cross in one corner.
  petite,
}

/// A stitch that covers a part of a square. A square can have several, and
/// they may cover the same corner: two three-quarter stitches share two.
class PartStitch {
  const PartStitch.quarter(this._corner, this.color) : kind = PartKind.quarter;

  const PartStitch.petite(this._corner, this.color) : kind = PartKind.petite;

  /// A slash (`/`) or a backslash (`\`).
  const PartStitch.half({required bool slash, required this.color})
    : kind = PartKind.half,
      _corner = slash ? Corner.topRight : Corner.topLeft;

  /// Everything except the [bare] corner.
  const PartStitch.threeQuarter({required Corner bare, required this.color})
    : kind = PartKind.threeQuarter,
      _corner = bare;

  final PartKind kind;

  /// The position of its colour in the palette, counted from 1.
  final int color;

  /// What it means depends on [kind].
  final Corner _corner;

  /// The corners that it covers.
  Set<Corner> get corners => switch (kind) {
    PartKind.quarter || PartKind.petite => {_corner},
    PartKind.half => {_corner, _corner.opposite},
    PartKind.threeQuarter => {...Corner.values}..remove(_corner),
  };

  /// The corner that belongs to this stitch alone if another one fills the
  /// rest of the square. A symbol can go here, and a tap here means this one.
  /// A half stitch has no such corner.
  Corner? get ownCorner => switch (kind) {
    PartKind.quarter || PartKind.petite => _corner,
    PartKind.half => null,
    PartKind.threeQuarter => _corner.opposite,
  };

  @override
  bool operator ==(Object other) =>
      other is PartStitch &&
      other.kind == kind &&
      other._corner == _corner &&
      other.color == color;

  @override
  int get hashCode => Object.hash(kind, _corner, color);

  @override
  String toString() =>
      '${kind.name} ${corners.map((c) => c.name).join(' ')}: $color';
}

enum LineKind {
  backstitch,

  /// One long stitch from end to end, whatever is in between.
  straight,
}

/// A line as the designer drew it. One unit is one square, counted from the
/// top left corner of the chart.
class LineStitch {
  const LineStitch(
    this.x1,
    this.y1,
    this.x2,
    this.y2,
    this.color, {
    this.kind = LineKind.backstitch,
  });

  final double x1, y1, x2, y2;

  /// The position of its colour in the palette, counted from 1.
  final int color;
  final LineKind kind;

  double get length => sqrt(pow(x2 - x1, 2) + pow(y2 - y1, 2));

  /// The steps in which someone would stitch this, so that a part of it can be
  /// marked as done.
  ///
  /// A line that goes along the grid has a step for each square. A slanted one
  /// is divided where it crosses a corner of the grid.
  List<LinePiece> get pieces {
    final cuts = <double>[0, ..._cuts, 1];
    (double, double) at(double t) => t == 1
        ? (x2, y2)
        : (_tidy(x1 + (x2 - x1) * t), _tidy(y1 + (y2 - y1) * t));
    return [
      for (var i = 1; i < cuts.length; i++)
        LinePiece(this, at(cuts[i - 1]), at(cuts[i])),
    ];
  }

  /// Where to divide it, from 0 for the start to 1 for the end.
  Iterable<double> get _cuts sync* {
    if (kind == LineKind.straight) return;
    final dx = x2 - x1, dy = y2 - y1;
    if (_isWhole(dx) && _isWhole(dy)) {
      final steps = dx.round().gcd(dy.round());
      for (var i = 1; i < steps; i++) {
        yield i / steps;
      }
      return;
    }
    // It starts or ends inside a square, so look for the corners it crosses.
    final alongX = dx.abs() >= dy.abs();
    final (start, change) = alongX ? (x1, dx) : (y1, dy);
    final (otherStart, otherChange) = alongX ? (y1, dy) : (x1, dx);
    final low = min(start, start + change), high = max(start, start + change);
    final found = <double>[];
    for (var line = low.floor() + 1; line < high - _nearly; line++) {
      final t = (line - start) / change;
      if (t < _nearly || t > 1 - _nearly) continue;
      if (otherChange == 0 || _isWhole(otherStart + otherChange * t)) {
        found.add(t);
      }
    }
    yield* change < 0 ? found.reversed : found;
  }

  static const _nearly = 1e-6;
  static bool _isWhole(double value) =>
      (value - value.roundToDouble()).abs() < _nearly;
  static double _tidy(double value) =>
      _isWhole(value) ? value.roundToDouble() : value;

  bool fits(int width, int height) =>
      [x1, x2].every((x) => x >= 0 && x <= width) &&
      [y1, y2].every((y) => y >= 0 && y <= height) &&
      (x1 != x2 || y1 != y2);

  @override
  String toString() => '${kind.name} ($x1, $y1) - ($x2, $y2): $color';
}

/// One step of a [LineStitch].
class LinePiece {
  const LinePiece(this.line, this.from, this.to);

  final LineStitch line;
  final (double x, double y) from, to;

  double get length => sqrt(pow(to.$1 - from.$1, 2) + pow(to.$2 - from.$2, 2));

  /// How far a point is from it, and which part of it is nearest: 0 is the
  /// start, and 1 the end.
  ({double distance, double at}) nearestTo(double x, double y) {
    final dx = to.$1 - from.$1, dy = to.$2 - from.$2;
    final along =
        ((x - from.$1) * dx + (y - from.$2) * dy) / (dx * dx + dy * dy);
    final at = along.clamp(0.0, 1.0);
    final (missX, missY) = (x - from.$1 - at * dx, y - from.$2 - at * dy);
    return (distance: sqrt(missX * missX + missY * missY), at: at);
  }

  @override
  String toString() => '$from - $to';
}

enum OrnamentKind { knot, bead, button, sequin }

/// Something that is put on at one point, which may be between two squares.
class Ornament {
  const Ornament(this.kind, this.x, this.y, this.color, {this.millimetres});

  final OrnamentKind kind;
  final double x, y;

  /// The position of its colour in the palette, counted from 1.
  final int color;

  /// The size of a bead or button, if it's known.
  final double? millimetres;

  bool fits(int width, int height) =>
      x >= 0 && x <= width && y >= 0 && y <= height;
}
