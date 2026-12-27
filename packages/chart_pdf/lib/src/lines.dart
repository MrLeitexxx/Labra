import 'dart:math';

import 'cells.dart';
import 'grid.dart';
import 'pdf_page.dart';
import 'shape_book.dart';
import 'thread_list.dart';

/// A line on a chart that isn't a part of the grid, in squares of the whole
/// chart.
class DrawnLine {
  const DrawnLine(this.x1, this.y1, this.x2, this.y2, this.look);

  final double x1, y1, x2, y2;

  /// The width is in squares here.
  final LineLook look;

  @override
  String toString() => '($x1, $y1) - ($x2, $y2) ${look.key}';
}

/// Finds the backstitches of [parts], which belong to one chart.
List<DrawnLine> readLines(List<ChartPart> parts, ShapeBook shapes) {
  // The next page can repeat them, and the same line can be drawn twice: a wide
  // one, and a narrow one in another colour on top.
  final found = <(double, double, double, double), Map<int, List<Stroke>>>{};
  // Lines that go on outside the grid. That is a stitch if the next page has
  // the same one, and could be anything otherwise.
  final leaving = <((double, double, double, double), int)>{};
  for (final (index, part) in parts.indexed) {
    final ChartPart(:page, :grid, :place) = part;
    final symbols = _symbolPaths(page, grid);
    final gridStyles = _gridStyles(page, grid);
    for (final s in [..._bars(page, grid, shapes), ...page.strokes]) {
      if (symbols.contains(s.path)) continue;
      if (s.width > grid.pitch * .6 || s.width < grid.pitch * .03) continue;
      final isIn1 = grid.has(s.x1, s.y1, .3), isIn2 = grid.has(s.x2, s.y2, .3);
      if (!isIn1 && !isIn2) continue;
      final isLeaving = !isIn1 || !isIn2;
      if (!isLeaving && !grid.has((s.x1 + s.x2) / 2, (s.y1 + s.y2) / 2, .1)) {
        continue;
      }
      final c1 = grid.columnAt(s.x1), r1 = grid.rowAt(s.y1);
      final c2 = grid.columnAt(s.x2), r2 = grid.rowAt(s.y2);
      final isStraight = (c1 - c2).abs() < .05 || (r1 - r2).abs() < .05;
      final length = sqrt(pow(c1 - c2, 2) + pow(r1 - r2, 2));
      if (length < .3) continue;
      if (isStraight && gridStyles.contains(styleOf(s))) continue;
      // Marks of the middle, and frames.
      if (isStraight &&
          length > 12 &&
          length > .95 * ((r1 - r2).abs() < .05 ? grid.columns : grid.rows)) {
        continue;
      }
      if (length < 1.05 && !_isOnHalves(c1, r1) && !_isOnHalves(c2, r2)) {
        continue;
      }
      // An arrow at the middle of the chart can be on two pages as well.
      if (isLeaving && ![c1, r1, c2, r2].every(_isWhole)) continue;
      final (x1, y1) = place.of(grid, _tidy(c1), _tidy(r1));
      final (x2, y2) = place.of(grid, _tidy(c2), _tidy(r2));
      if (x1 == x2 && y1 == y2) continue;
      final isForward = x1 < x2 || x1 == x2 && y1 < y2;
      final key = isForward ? (x1, y1, x2, y2) : (x2, y2, x1, y1);
      if (isLeaving) leaving.add((key, index));
      final here = (found[key] ??= {})[index] ??= [];
      // A later one of the same width covers the one before. Some programs
      // draw everything in grey first.
      here
        ..removeWhere((o) => (o.width - s.width).abs() < .05)
        ..add(s);
    }
  }
  final result = <_Placed>[];
  for (final MapEntry(key: place, value: pages) in found.entries) {
    if (pages.length == 1 && leaving.contains((place, pages.keys.single))) {
      continue;
    }
    for (final MapEntry(key: part, value: strokes) in pages.entries) {
      // Two in one color and width are two threads next to each other.
      final isOne =
          strokes.map((s) => (s.width * 10).round()).toSet().length > 1;
      for (final own
          in isOne
              ? [strokes]
              : [
                  for (final s in strokes) [s],
                ]) {
        final look = lookOfLine(own);
        final width = look.width / parts[part].grid.pitch;
        result.add(
          _Placed(
            place,
            part,
            LineLook(look.colors, width, look.dash),
            _greyness(own),
          ),
        );
      }
    }
  }
  return _withoutRepeats(result);
}

/// A line on one page.
class _Placed {
  _Placed(
    (double, double, double, double) place,
    this.part,
    this.look,
    this.grey,
  ) : x1 = place.$1,
      y1 = place.$2,
      x2 = place.$3,
      y2 = place.$4;

  double x1, y1, x2, y2;
  final int part;
  final LineLook look;
  final int grey;

  late final double _length = sqrt(pow(x2 - x1, 2) + pow(y2 - y1, 2));
  late final double _dx = (x2 - x1) / _length, _dy = (y2 - y1) / _length;

  /// Where it starts and ends on the endless line that it is a part of.
  late double from = x1 * _dx + y1 * _dy;
  late double to = from + _length;

  /// The same for all parts of that endless line.
  (int, int, int) get direction => (
    (_dx * 200).round(),
    (_dy * 200).round(),
    ((x1 * _dy - y1 * _dx) * 10).round(),
  );

  /// Adds what [other] has more of the same line.
  void join(_Placed other) {
    if (other.from < from) {
      from = other.from;
      x1 = other.x1;
      y1 = other.y1;
    }
    if (other.to > to) {
      to = other.to;
      x2 = other.x2;
      y2 = other.y2;
    }
  }
}

/// The next page often repeats some squares, and shows only a piece of the
/// lines there, or draws them in grey.
List<DrawnLine> _withoutRepeats(List<_Placed> all) {
  final kept = <(int, int, int), List<_Placed>>{};
  for (final line in all..sort((a, b) => a.grey.compareTo(b.grey))) {
    final own = kept[line.direction] ??= [];
    final same = own
        .where(
          (o) =>
              o.part != line.part &&
              (o.look.key == line.look.key || line.grey > o.grey) &&
              min(o.to, line.to) - max(o.from, line.from) > .05,
        )
        .firstOrNull;
    same == null ? own.add(line) : same.join(line);
  }
  return [
    for (final own in kept.values)
      for (final o in own) DrawnLine(o.x1, o.y1, o.x2, o.y2, o.look),
  ];
}

/// How far the darkest or brightest line is from a full colour. Black is one.
int _greyness(List<Stroke> strokes) => strokes
    .map((s) => min(s.color >> 16, min(s.color >> 8 & 0xff, s.color & 0xff)))
    .reduce(min);

/// What the grid is drawn with: styles with which most lines go all the way
/// across.
Set<LineStyle> _gridStyles(PdfPage page, Grid grid) {
  final lengths = <LineStyle, Map<(bool, int), double>>{};
  for (final s in page.strokes) {
    if (!grid.has((s.x1 + s.x2) / 2, (s.y1 + s.y2) / 2, .1)) continue;
    final c1 = grid.columnAt(s.x1), r1 = grid.rowAt(s.y1);
    final c2 = grid.columnAt(s.x2), r2 = grid.rowAt(s.y2);
    final isDown = (c1 - c2).abs() < .05;
    if (!isDown && (r1 - r2).abs() > .05) continue;
    final line = (isDown, ((isDown ? c1 : r1) * 4).round());
    final all = lengths[styleOf(s)] ??= {};
    all[line] = (all[line] ?? 0) + (isDown ? r2 - r1 : c2 - c1).abs();
  }
  return {
    for (final MapEntry(key: style, value: lines) in lengths.entries)
      if (lines.entries
              .where(
                (e) => e.value > .95 * (e.key.$1 ? grid.rows : grid.columns),
              )
              .fold(0.0, (sum, e) => sum + e.value) >
          .6 * lines.values.fold(0.0, (sum, length) => sum + length))
        style,
  };
}

/// Stitches that are drawn as long narrow shapes from corner to corner.
Iterable<Stroke> _bars(PdfPage page, Grid grid, ShapeBook shapes) sync* {
  // With an edge in another colour, it is where a ½ stitch covers the square.
  final edged = {for (final s in page.strokes) s.path};
  for (final m in page.marks) {
    if (m.kind != MarkKind.fill || !grid.has(m.x, m.y)) continue;
    if (edged.contains(m.path)) continue;
    if (max(m.width, m.height) < grid.pitch * .6) continue;
    final points = shapes.pointsOf(m.shape);
    if (points == null || points.length < 4) continue;
    final n = points.length;
    final x = points.fold(0.0, (sum, p) => sum + p.$1) / n;
    final y = points.fold(0.0, (sum, p) => sum + p.$2) / n;
    // The direction in which it is longest.
    var xx = .0, yy = .0, xy = .0;
    for (final (px, py) in points) {
      xx += (px - x) * (px - x);
      yy += (py - y) * (py - y);
      xy += (px - x) * (py - y);
    }
    final angle = atan2(2 * xy, xx - yy) / 2;
    final dx = cos(angle), dy = sin(angle);
    var from = double.infinity, to = -double.infinity, wide = .0;
    for (final (px, py) in points) {
      final along = (px - x) * dx + (py - y) * dy;
      from = min(from, along);
      to = max(to, along);
      wide = max(wide, ((px - x) * dy - (py - y) * dx).abs() * 2);
    }
    final size = max(m.width, m.height);
    if (to - from < wide * 2 || wide * size > grid.pitch * .5) continue;
    final s = Stroke(
      m.left + (x + from * dx) * size,
      m.top + (y + from * dy) * size,
      m.left + (x + to * dx) * size,
      m.top + (y + to * dy) * size,
      width: wide * size,
      color: m.color,
    );
    // A dash can also be a symbol, but that is never on the lines.
    final c1 = grid.columnAt(s.x1), r1 = grid.rowAt(s.y1);
    final c2 = grid.columnAt(s.x2), r2 = grid.rowAt(s.y2);
    if (!_isOnHalves(c1, r1) || !_isOnHalves(c2, r2)) continue;
    if ((c1 - c2).abs() < .1 && !_isWhole(c1)) continue;
    if ((r1 - r2).abs() < .1 && !_isWhole(r1)) continue;
    // With a symbol on it, it is the colour of a ½ stitch.
    final (cx, cy) = ((s.x1 + s.x2) / 2, (s.y1 + s.y2) / 2);
    final hasSymbol = page.marks.any(
      (o) =>
          o.kind != MarkKind.stroke &&
          o.shape != m.shape &&
          (o.x - cx).abs() < grid.pitch * .25 &&
          (o.y - cy).abs() < grid.pitch * .25 &&
          max(o.width, o.height) < grid.pitch * .9,
    );
    if (hasSymbol) continue;
    yield s;
  }
}

/// The numbers of the paths that are symbols, and not lines from corner to
/// corner.
Set<int> _symbolPaths(PdfPage page, Grid grid) {
  final strokes = <int, List<Stroke>>{};
  for (final s in page.strokes) {
    if (s.path >= 0) (strokes[s.path] ??= []).add(s);
  }
  // The outline of one square isn't a symbol, but no stitch either.
  bool isLoop(List<Stroke> pieces, double most) {
    if (pieces.length < 3) return false;
    final xs = [
      for (final s in pieces) ...[s.x1, s.x2],
    ];
    final ys = [
      for (final s in pieces) ...[s.y1, s.y2],
    ];
    return max(
              xs.reduce(max) - xs.reduce(min),
              ys.reduce(max) - ys.reduce(min),
            ) <
            grid.pitch * most &&
        (pieces.first.x1 - pieces.last.x2).abs() < .1 &&
        (pieces.first.y1 - pieces.last.y2).abs() < .1;
  }

  // Some programs show the colour of each square as an edge just inside it, and
  // draw all of one colour at once.
  bool isOutline(List<Stroke> pieces) {
    final loops = <List<Stroke>>[];
    for (final s in pieces) {
      final last = loops.lastOrNull?.last;
      if (last != null &&
          (last.x2 - s.x1).abs() < .01 &&
          (last.y2 - s.y1).abs() < .01) {
        loops.last.add(s);
      } else {
        loops.add([s]);
      }
    }
    return loops.length == 1
        ? isLoop(pieces, 1.05)
        : loops.every((loop) => isLoop(loop, .95));
  }

  return {
    for (final MapEntry(:key, :value) in strokes.entries)
      if (isOutline(value)) key,
    for (final m in page.marks)
      if (m.kind == MarkKind.stroke &&
          max(m.width, m.height) < grid.pitch * .95 &&
          !(strokes[m.path] ?? const []).every(
            (s) =>
                _isOnHalves(grid.columnAt(s.x1), grid.rowAt(s.y1)) &&
                _isOnHalves(grid.columnAt(s.x2), grid.rowAt(s.y2)),
          ))
        m.path,
  };
}

bool _isWhole(double v) => (v - v.roundToDouble()).abs() < .12;

bool _isOnHalves(double c, double r) => _isHalf(c) && _isHalf(r);

bool _isHalf(double v) => (v * 2 - (v * 2).roundToDouble()).abs() < .3;

/// The nearest half square, or else the nearest tenth.
double _tidy(double v) {
  final half = (v * 2).roundToDouble() / 2;
  return (v - half).abs() < .1 ? half : (v * 10).roundToDouble() / 10;
}
