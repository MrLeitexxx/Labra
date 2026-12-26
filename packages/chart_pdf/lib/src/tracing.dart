import 'dart:math';

import 'pdf_page.dart';
import 'pictures.dart';
import 'shape_book.dart' show Point;

/// What can be along the edge of a picture, besides the symbol.
enum Around {
  nothing,

  /// Lines at some of the sides, such as backstitch between two squares.
  lines,

  /// Also a frame at all of them.
  frame,
}

/// The symbol in a picture, without what else is along the edge.
///
/// [color] is what the symbol is drawn in, if something else in the picture can
/// have the same colour, and [background] what is behind it. What is nearer to the edge than [margin] pixels isn't
/// a part of the symbol.
class SymbolInk {
  /// [around] is what else can be there, and isn't kept.
  factory SymbolInk(
    Pixels pixels, {
    int? color,
    int background = 0xffffff,
    int margin = 0,
    Around around = Around.lines,
  }) {
    final Pixels(:width, :height) = pixels;
    final ink = inkOf(pixels, notPaper: color, background: background);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        if (min(min(x, width - 1 - x), min(y, height - 1 - y)) < margin) {
          ink[y * width + x] = 0;
        }
      }
    }
    if (around != Around.nothing) {
      _removeEdgeLines(ink, width, height, isFrame: around == Around.frame);
    }
    return SymbolInk._(ink, width, height, margin);
  }

  SymbolInk._(this.values, this.width, this.height, this._margin);

  /// From 0 for the background to 1.
  final List<double> values;
  final int width, height, _margin;

  /// Whether it is dark all around, such as in a frame.
  late final bool isFramed = _sidesOf(
    values,
    width,
    height,
    _margin,
  ).every((side) => side.$1 > 0);

  /// For comparing it.
  late final SymbolPicture? picture = SymbolPicture.ofInk(
    values,
    width,
    height,
  );
}

/// The outline of [symbol], as SVG path data in a square of 10 by 10. Null if
/// there is nothing.
///
/// Every program has other fonts and shapes, so drawing the symbol and going
/// around it is the only way that works for all of them.
String? traceSymbol(SymbolInk symbol) {
  final SymbolInk(values: ink, :width, :height) = symbol;
  double at(int x, int y) =>
      x < 0 || y < 0 || x >= width || y >= height ? 0 : ink[y * width + x];

  // Each corner of a pixel is the middle of a small square with four values.
  // The outline goes through the sides where the ink gets less than half.
  final next = <(int, int), List<((int, int), Point)>>{};
  Point between(int x1, int y1, int x2, int y2) {
    final a = at(x1, y1), b = at(x2, y2);
    final t = (a - _half) / (a - b);
    return (x1 + (x2 - x1) * t, y1 + (y2 - y1) * t);
  }

  // Sides are numbered by twice the position of their middle.
  for (var y = -1; y < height; y++) {
    for (var x = -1; x < width; x++) {
      final a = at(x, y) > _half, b = at(x + 1, y) > _half;
      final c = at(x + 1, y + 1) > _half, d = at(x, y + 1) > _half;
      if (a == b && b == c && c == d) continue;
      final top = (2 * x + 1, 2 * y), right = (2 * x + 2, 2 * y + 1);
      final bottom = (2 * x + 1, 2 * y + 2), left = (2 * x, 2 * y + 1);
      Point pointAt((int, int) side) => side == top
          ? between(x, y, x + 1, y)
          : side == right
          ? between(x + 1, y, x + 1, y + 1)
          : side == bottom
          ? between(x, y + 1, x + 1, y + 1)
          : between(x, y, x, y + 1);
      void go((int, int) from, (int, int) to) =>
          (next[from] ??= []).add((to, pointAt(from)));
      // The ink is always on the left.
      final sides = [
        if (a != b) (top, b),
        if (b != c) (right, c),
        if (c != d) (bottom, d),
        if (d != a) (left, a),
      ];
      if (sides.length == 2) {
        // On the side where it enters, the ink is at the later corner.
        final into = sides.firstWhere((s) => s.$2).$1;
        go(into, sides.firstWhere((s) => s.$1 != into).$1);
      } else if (a) {
        go(left, top);
        go(right, bottom);
      } else {
        go(top, right);
        go(bottom, left);
      }
    }
  }

  final outlines = <List<Point>>[];
  while (next.isNotEmpty) {
    final start = next.keys.first;
    final outline = <Point>[];
    var side = start;
    while (next.containsKey(side)) {
      final steps = next[side]!;
      final (to, point) = steps.removeLast();
      if (steps.isEmpty) next.remove(side);
      outline.add(point);
      side = to;
      if (side == start) break;
    }
    if (outline.length > 5) outlines.add(outline);
  }
  if (outlines.isEmpty) return null;

  final all = outlines.expand((outline) => outline);
  final left = all.map((p) => p.$1).reduce(min);
  final right = all.map((p) => p.$1).reduce(max);
  final top = all.map((p) => p.$2).reduce(min);
  final bottom = all.map((p) => p.$2).reduce(max);
  final size = max(right - left, bottom - top);
  if (size < 2) return null;
  final scale = 8 / size;
  String place(double value, double low, double high) =>
      _short(5 + (value - (low + high) / 2) * scale);
  final path = StringBuffer();
  for (final outline in outlines) {
    final points = _simple(outline, .35);
    if (points.length < 3) continue;
    for (final (i, (x, y)) in points.indexed) {
      path.write(
        '${i == 0 ? 'M' : 'L'}${place(x, left, right)} '
        '${place(y, top, bottom)}',
      );
    }
    path.write('Z');
  }
  return path.isEmpty ? null : '$path';
}

/// How many points deep the ink is along each side, the size of the picture in
/// that direction, and where its points are. Starts [from] points inside.
List<(int, int, int Function(int depth, int i))> _sidesOf(
  List<double> ink,
  int width,
  int height, [
  int from = 0,
]) {
  int depthOf(int size, int across, int Function(int depth, int i) at) {
    for (var depth = from; depth < size; depth++) {
      var n = 0;
      for (var i = 0; i < across; i++) {
        if (ink[at(depth, i)] > _half) n++;
      }
      if (n < (across - 2 * from) * .85) return depth - from;
    }
    return size;
  }

  int top(int d, int i) => d * width + i;
  int bottom(int d, int i) => (height - 1 - d) * width + i;
  int left(int d, int i) => i * width + d;
  int right(int d, int i) => i * width + width - 1 - d;
  return [
    for (final at in [top, bottom]) (depthOf(height, width, at), height, at),
    for (final at in [left, right]) (depthOf(width, height, at), width, at),
  ];
}

void _removeEdgeLines(
  List<double> ink,
  int width,
  int height, {
  required bool isFrame,
}) {
  final sides = _sidesOf(ink, width, height);
  // In a square of the chart, a frame is a symbol.
  if (!isFrame && sides.every((side) => side.$1 > 0)) return;
  for (final (depth, size, at) in sides) {
    // Half a black square isn't a line.
    if (depth > size * .25) continue;
    // The edge of a line is a little softer.
    final last = depth == 0 ? 0 : depth + 1;
    for (var d = 0; d < last; d++) {
      for (var i = 0; i < width * height ~/ size; i++) {
        ink[at(d, i)] = 0;
      }
    }
  }
}

/// How dark a point of the symbol is at least. Thin lines are often only grey when
/// they are drawn small.
const _half = .36;

String _short(double value) {
  final text = value.toStringAsFixed(2);
  return text.contains('.') ? text.replaceFirst(RegExp(r'\.?0+$'), '') : text;
}

/// A closed outline without the points that hardly change it.
List<Point> _simple(List<Point> outline, double room) {
  // Starts at the two points that are farthest apart, more or less.
  double distance(Point a, Point b) =>
      pow(a.$1 - b.$1, 2) + pow(a.$2 - b.$2, 2).toDouble();
  var far = 0;
  for (var i = 1; i < outline.length; i++) {
    if (distance(outline[i], outline[0]) > distance(outline[far], outline[0])) {
      far = i;
    }
  }
  final ring = [...outline, outline.first];
  final keep = <int>{0, far};
  void divide(int from, int to) {
    var worst = room, at = -1;
    final (x1, y1) = ring[from];
    final (x2, y2) = ring[to];
    final length = sqrt(pow(x2 - x1, 2) + pow(y2 - y1, 2));
    for (var i = from + 1; i < to; i++) {
      final (x, y) = ring[i];
      final away = length == 0
          ? sqrt(pow(x - x1, 2) + pow(y - y1, 2))
          : ((x2 - x1) * (y1 - y) - (x1 - x) * (y2 - y1)).abs() / length;
      if (away > worst) (worst, at) = (away, i);
    }
    if (at < 0) return;
    keep.add(at);
    divide(from, at);
    divide(at, to);
  }

  divide(0, far);
  divide(far, ring.length - 1);
  return [for (final i in keep.toList()..sort()) outline[i]];
}
