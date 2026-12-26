import 'dart:math';

typedef Point = (double x, double y);

/// Gives each form a number, so that two symbols are the same if they have
/// the same number.
///
/// Characters and pictures are equal or not. The points of a drawn shape are
/// never exactly the same twice, so those are compared with some room.
class ShapeBook {
  final _names = <String, int>{};
  final _outlines = <String, List<(int, List<double>)>>{};
  final _points = <int, List<Point>>{};
  int _next = 0;

  /// The points of a drawn shape, in a square of 1 by 1. Null for letters and
  /// pictures.
  List<Point>? pointsOf(int number) => _points[number];

  int named(String name) => _names[name] ??= _next++;

  /// The number of the shape with these [contours], which is inside a
  /// rectangle that starts at [left], [top] and has [size] as longest side.
  int outline(
    List<List<Point>> contours,
    double left,
    double top,
    double size, {
    required bool isFilled,
  }) {
    final points = [
      for (final contour in contours)
        for (final (x, y) in contour) ...[(x - left) / size, (y - top) / size],
    ];
    final kind =
        '$isFilled ${contours.map((contour) => contour.length).join(' ')}';
    final known = _outlines[kind] ??= [];
    // Tiny shapes are drawn less exactly than large ones.
    final room = max(.04, min(.12, .12 / size));
    for (final (number, other) in known) {
      var isSame = true;
      for (var i = 0; i < points.length && isSame; i++) {
        isSame = (points[i] - other[i]).abs() < room;
      }
      if (isSame) return number;
    }
    known.add((_next, points));
    _points[_next] = [
      for (final contour in contours)
        for (final (x, y) in contour) ((x - left) / size, (y - top) / size),
    ];
    return _next++;
  }
}
