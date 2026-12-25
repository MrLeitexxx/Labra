import 'stitches.dart';

typedef Spot = ({double x, double y});

/// Where a part stitch is in its square. The square is 1 by 1, from its top
/// left corner.
class PartShape {
  const PartShape(this.outline, this.symbolAt, this.symbolSize);

  /// The shape of [stitch]. [others] are in the same square.
  ///
  /// Two stitches that fill a square together don't cover each other, so that
  /// both can be seen, and tapped.
  factory PartShape.of(PartStitch stitch, Iterable<PartStitch> others) {
    switch (stitch.kind) {
      case PartKind.quarter:
        return PartShape(_corner(stitch.ownCorner!, 0, 0.5), (
          x: _in(stitch.ownCorner!.isLeft, 0.26),
          y: _in(stitch.ownCorner!.isTop, 0.26),
        ), 0.44);
      case PartKind.petite:
        return PartShape(_corner(stitch.ownCorner!, 0.07, 0.45), (
          x: _in(stitch.ownCorner!.isLeft, 0.26),
          y: _in(stitch.ownCorner!.isTop, 0.26),
        ), 0.32);
      case PartKind.threeQuarter:
        // A triangle, up to the line between its two outer corners.
        final own = stitch.ownCorner!;
        final (x, y) = (_in(own.isLeft, 0), _in(own.isTop, 0));
        return PartShape(
          [(x: x, y: y), (x: 1 - x, y: y), (x: x, y: 1 - y)],
          (x: _in(own.isLeft, 0.3), y: _in(own.isTop, 0.3)),
          0.5,
        );
      case PartKind.half:
        final slash = stitch.corners.contains(Corner.topRight);
        // Mirrored for a backslash.
        double x(double value) => slash ? value : 1 - value;
        const width = 0.3;
        final crossed = others.any(
          (other) =>
              other.kind == PartKind.half &&
              other.corners.contains(Corner.topRight) != slash,
        );
        return PartShape(
          [
            (x: x(1), y: 0),
            (x: x(1), y: width),
            (x: x(width), y: 1),
            (x: x(0), y: 1),
            (x: x(0), y: 1 - width),
            (x: x(1 - width), y: 0),
          ],
          crossed ? (x: x(0.76), y: 0.24) : (x: 0.5, y: 0.5),
          crossed ? 0.4 : 0.5,
        );
    }
  }

  final List<Spot> outline;

  /// The middle of its symbol, and how large that is.
  final Spot symbolAt;
  final double symbolSize;

  static double _in(bool atStart, double distance) =>
      atStart ? distance : 1 - distance;

  static List<Spot> _corner(Corner corner, double from, double to) {
    final (x1, x2) = (_in(corner.isLeft, from), _in(corner.isLeft, to));
    final (y1, y2) = (_in(corner.isTop, from), _in(corner.isTop, to));
    return [(x: x1, y: y1), (x: x2, y: y1), (x: x2, y: y2), (x: x1, y: y2)];
  }
}
