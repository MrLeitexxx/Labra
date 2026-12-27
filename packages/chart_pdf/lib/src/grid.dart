import 'dart:math';

import 'pdf_page.dart';

/// How a line is drawn: its width in twentieths of a point, and its colour.
typedef LineStyle = (int width, int color);

LineStyle styleOf(Stroke stroke) => ((stroke.width * 20).round(), stroke.color);

/// Where the squares of a chart are on a page, in points.
class Grid {
  const Grid({
    required this.left,
    required this.top,
    required this.pitchX,
    required this.pitchY,
    required this.columns,
    required this.rows,
    this.styles = const {},
  });

  final double left, top;

  /// The width and height of a square.
  final double pitchX, pitchY;
  final int columns, rows;

  /// What the grid itself is drawn with. Other lines are stitches.
  final Set<LineStyle> styles;

  double get right => left + columns * pitchX;
  double get bottom => top + rows * pitchY;
  double get pitch => (pitchX + pitchY) / 2;
  int get count => columns * rows;

  double columnAt(double x) => (x - left) / pitchX;
  double rowAt(double y) => (y - top) / pitchY;

  /// Whether a position is in it, or at most [room] squares outside.
  bool has(double x, double y, [double room = 0]) {
    final c = columnAt(x), r = rowAt(y);
    return c >= -room && r >= -room && c <= columns + room && r <= rows + room;
  }

  @override
  String toString() =>
      '$columns×$rows of ${pitchX.toStringAsFixed(2)}×'
      '${pitchY.toStringAsFixed(2)} at ${left.toStringAsFixed(1)}, '
      '${top.toStringAsFixed(1)}';
}

/// Finds the charts on all [pages], the largest of each page first.
List<List<Grid>> findAllGrids(List<PdfPage> pages) {
  final all = [for (final page in pages) findGrids(page)];
  final pitches = [
    for (final grids in all)
      if (grids.isNotEmpty) grids.first.pitch,
  ];
  if (pitches.isEmpty) return all;
  // The last page of a chart can have only one or two columns left.
  for (final (i, page) in pages.indexed) {
    if (all[i].isNotEmpty) continue;
    all[i] = findGrids(page, pitch: pitches.first);
  }
  return all;
}

/// Finds everything on a page that can be a chart, the largest first.
///
/// If the size of the squares is known, narrow charts are found too.
List<Grid> findGrids(PdfPage page, {double? pitch}) {
  final inside = _edgesInSquares(page.strokes);
  if (inside.isNotEmpty) {
    final grids = _gridsOf(page, [
      for (final s in page.strokes)
        if (!inside.contains(s)) s,
    ], pitch);
    if (grids.isNotEmpty) return grids;
  }
  return _gridsOf(page, page.strokes, pitch);
}

List<Grid> _gridsOf(PdfPage page, List<Stroke> strokes, double? pitch) {
  final across = _lines(strokes, isAcross: true);
  final down = _lines(strokes, isAcross: false);
  final grids = <Grid>[];
  final least = pitch == null ? 4 : 2;
  for (final (acrossPart, downPart) in _connected(across, down, least)) {
    final styles = <LineStyle>{};
    final columns = _rule(downPart, styles, pitch);
    final rows = _rule(acrossPart, styles, pitch);
    if (columns == null || rows == null) continue;
    if (!_isSquare(columns.pitch, rows.pitch)) continue;
    grids.add(_grid(columns, rows, styles));
  }
  // Some charts have only a line after every tenth square, or none at all.
  final squares = _gridOfSquares(page, [
    for (final grid in grids) ...grid.styles,
  ]);
  if (squares != null) {
    final near = grids.where(
      (g) => g.has(
        (squares.left + squares.right) / 2,
        (squares.top + squares.bottom) / 2,
      ),
    );
    if (near.every((g) => g.pitch > squares.pitch * 1.8)) {
      grids
        ..removeWhere(near.toList().contains)
        ..add(squares);
    }
  }
  // Lines that are at the same height in two charts can look like one chart.
  bool isIn(Grid a, Grid b) =>
      a != b &&
      a.count < b.count &&
      b.has((a.left + a.right) / 2, (a.top + a.bottom) / 2);
  final both = [
    for (final grid in grids)
      if (grids.where((other) => isIn(other, grid)).length > 1) grid,
  ];
  grids.removeWhere(both.contains);
  return [
    for (final grid in grids)
      if (pitch != null
          ? (grid.pitch / pitch - 1).abs() < .02 && grid.count >= 10
          : grid.columns >= 5 && grid.rows >= 5 && grid.count >= 60)
        grid,
  ]..sort((a, b) => b.count - a.count);
}

/// Some programs show the colour of a square as an edge just inside it. Other
/// than the squares of a grid, those don't touch each other.
Set<Stroke> _edgesInSquares(List<Stroke> strokes) {
  final found = <(double left, double right, int first)>[];
  for (var i = 0; i + 3 < strokes.length; i++) {
    final a = strokes[i], b = strokes[i + 1];
    final c = strokes[i + 2], d = strokes[i + 3];
    if (a.path < 0 || a.path != d.path) continue;
    final w = max((a.x2 - a.x1).abs(), (b.x2 - b.x1).abs());
    final h = max((a.y2 - a.y1).abs(), (b.y2 - b.y1).abs());
    if (w < 3 || w > 40 || (w / h - 1).abs() > .1) continue;
    bool isNear(double a, double b) => (a - b).abs() < .05;
    final isRectangle =
        isNear(a.x1, a.x2) != isNear(a.y1, a.y2) &&
        isNear(b.x1, b.x2) != isNear(b.y1, b.y2) &&
        isNear(a.x1, a.x2) != isNear(b.x1, b.x2) &&
        isNear(a.x2, b.x1) &&
        isNear(a.y2, b.y1) &&
        isNear(b.x2, c.x1) &&
        isNear(b.y2, c.y1) &&
        isNear(c.x2, d.x1) &&
        isNear(c.y2, d.y1) &&
        isNear(d.x2, a.x1) &&
        isNear(d.y2, a.y1);
    if (!isRectangle) continue;
    final left = [a.x1, a.x2, b.x1, b.x2].reduce(min);
    found.add((left, left + w, i));
    i += 3;
  }
  if (found.length < 8) return const {};
  final rights = {for (final (_, right, _) in found) (right * 5).round()};
  final touching = found.where((f) {
    final left = (f.$1 * 5).round();
    return rights.contains(left) ||
        rights.contains(left - 1) ||
        rights.contains(left + 1);
  }).length;
  if (touching * 5 > found.length) return const {};
  return {
    for (final (_, _, first) in found) ...strokes.getRange(first, first + 4),
  };
}

bool _isSquare(double x, double y) => x / y > .75 && x / y < 1.34;

Grid _grid(_Rule columns, _Rule rows, Set<LineStyle> styles) => Grid(
  left: columns.start,
  top: rows.start,
  pitchX: columns.pitch,
  pitchY: rows.pitch,
  columns: columns.count,
  rows: rows.count,
  styles: styles,
);

/// Evenly spaced lines in one direction.
class _Rule {
  const _Rule(this.start, this.pitch, this.count);

  final double start, pitch;

  /// The number of squares between the first and the last line.
  final int count;
}

/// All pieces of one line together.
class _Line {
  _Line(this.at, this.from, this.to, this.pieces);

  /// How far it is from the top or the left.
  final double at;
  final double from, to;
  final List<Stroke> pieces;

  /// How much of it is drawn. Pieces on top of each other count once.
  late final double drawn = _drawn(pieces);
}

double _drawn(List<Stroke> pieces) {
  var total = .0, end = double.negativeInfinity;
  for (final (from, to) in _spans(pieces)) {
    if (to <= end) continue;
    total += to - max(from, end);
    end = to;
  }
  return total;
}

List<(double, double)> _spans(Iterable<Stroke> pieces) => [
  for (final s in pieces)
    if ((s.x1 - s.x2).abs() > (s.y1 - s.y2).abs())
      (min(s.x1, s.x2), max(s.x1, s.x2))
    else
      (min(s.y1, s.y2), max(s.y1, s.y2)),
]..sort((a, b) => a.$1.compareTo(b.$1));

/// The straight lines in one direction, put together from their pieces.
List<_Line> _lines(List<Stroke> strokes, {required bool isAcross}) {
  final found = <(double at, double from, double to, Stroke)>[];
  for (final s in strokes) {
    final w = (s.x2 - s.x1).abs(), h = (s.y2 - s.y1).abs();
    if (isAcross && h < .05 && w > .5) {
      found.add(((s.y1 + s.y2) / 2, min(s.x1, s.x2), max(s.x1, s.x2), s));
    } else if (!isAcross && w < .05 && h > .5) {
      found.add(((s.x1 + s.x2) / 2, min(s.y1, s.y2), max(s.y1, s.y2), s));
    }
  }
  found.sort((a, b) => a.$1.compareTo(b.$1));
  final lines = <_Line>[];
  var first = 0;
  for (var i = 1; i <= found.length; i++) {
    if (i < found.length && found[i].$1 - found[i - 1].$1 < .25) continue;
    final same = found.sublist(first, i)..sort((a, b) => a.$2.compareTo(b.$2));
    first = i;
    var start = 0, end = same.first.$3;
    void add(int from, int to) {
      final group = same.sublist(from, to);
      final length = group.fold(.0, (sum, l) => sum + l.$3 - l.$2);
      lines.add(
        _Line(
          group.fold(.0, (sum, l) => sum + l.$1 * (l.$3 - l.$2)) / length,
          group.first.$2,
          end,
          [for (final l in group) l.$4],
        ),
      );
    }

    for (var j = 1; j < same.length; j++) {
      if (same[j].$2 > end + 1.2) {
        add(start, j);
        start = j;
        end = same[j].$3;
      } else {
        end = max(end, same[j].$3);
      }
    }
    add(start, same.length);
  }
  return lines;
}

/// Lines that touch each other belong to the same chart.
Iterable<(List<_Line>, List<_Line>)> _connected(
  List<_Line> across,
  List<_Line> down,
  int least,
) {
  // Short ones are stitches or symbols.
  across = [
    for (final l in across)
      if (l.to - l.from > 7) l,
  ];
  down = [
    for (final l in down)
      if (l.to - l.from > 7) l,
  ];
  final parent = [for (var i = 0; i < across.length + down.length; i++) i];
  int root(int i) {
    while (parent[i] != i) {
      i = parent[i] = parent[parent[i]];
    }
    return i;
  }

  for (final (i, a) in across.indexed) {
    for (final (j, d) in down.indexed) {
      if (d.at < a.from - .8 || d.at > a.to + .8) continue;
      if (a.at < d.from - .8 || a.at > d.to + .8) continue;
      parent[root(i)] = root(across.length + j);
    }
  }
  final parts = <int, (List<_Line>, List<_Line>)>{};
  for (final (i, line) in across.indexed) {
    (parts[root(i)] ??= ([], [])).$1.add(line);
  }
  for (final (j, line) in down.indexed) {
    (parts[root(across.length + j)] ??= ([], [])).$2.add(line);
  }
  return [for (final (across, down) in parts.values) ..._apart(across, down)]
      .where((p) => p.$1.length >= least && p.$2.length >= least);
}

/// Charts next to each other, which something else on the page connects, such
/// as the frame of a photo.
List<(List<_Line>, List<_Line>)> _apart(List<_Line> across, List<_Line> down) {
  for (final (lines, others, isAcross) in [
    (across, down, true),
    (down, across, false),
  ]) {
    final spans = <(double, double, int)>[];
    for (final line in lines) {
      final i = spans.indexWhere(
        (s) => (s.$1 - line.from).abs() < 2 && (s.$2 - line.to).abs() < 2,
      );
      if (i < 0) {
        spans.add((line.from, line.to, 1));
      } else {
        spans[i] = (spans[i].$1, spans[i].$2, spans[i].$3 + 1);
      }
    }
    final wide = [
      for (final span in spans)
        if (span.$3 >= 6 && span.$2 - span.$1 > 25) span,
    ];
    final charts = [
      for (final a in wide)
        if (wide.every(
          (b) =>
              identical(a, b) ||
              a.$2 < b.$1 ||
              a.$1 > b.$2 ||
              b.$2 - b.$1 < a.$2 - a.$1,
        ))
          a,
    ];
    if (charts.length < 2) continue;
    return [
      for (final (from, to, _) in charts)
        if ([
              for (final l in lines)
                if (l.from > from - 2 && l.to < to + 2) l,
            ]
            case final own)
          if ([
                for (final l in others)
                  if (l.at > from - 2 && l.at < to + 2) l,
              ]
              case final cross)
            isAcross ? (own, cross) : (cross, own),
    ];
  }
  return [(across, down)];
}

_Rule? _rule(List<_Line> lines, Set<LineStyle> styles, double? known) {
  // Pieces of one line, with a gap where something else was drawn.
  lines.sort((a, b) => a.at.compareTo(b.at));
  // Some programs draw a thick line as several thin ones next to each other.
  final places = <(double at, double drawn)>[];
  for (var i = 0; i < lines.length;) {
    var j = i + 1;
    while (j < lines.length &&
        lines[j].at - lines[j - 1].at < .45 &&
        lines[j].at - lines[i].at < 1.7) {
      j++;
    }
    final group = lines.sublist(i, j);
    i = j;
    final most = group.map((l) => l.drawn).reduce(max);
    final main = group.where((l) => l.drawn > most * .5);
    places.add((
      (main.first.at + main.last.at) / 2,
      _drawn([for (final line in group) ...line.pieces]),
    ));
  }
  final longest = places.map((p) => p.$2).reduce(max);
  // Drawn pieces of a pattern are far shorter than a line of the grid.
  final long = [
    for (final (at, drawn) in places)
      if (drawn > longest * .3) at,
  ];
  if (long.length < (known == null ? 4 : 2)) return null;
  final gaps = [for (var i = 1; i < long.length; i++) long[i] - long[i - 1]];
  // The gap that most others agree with.
  var pitch = known ?? .0, votes = known == null ? 0 : 3;
  for (final gap in gaps) {
    if (gap < 1.5 || known != null) continue;
    final same = gaps.where((g) => (g / gap - 1).abs() < .04);
    if (same.length > votes) {
      votes = same.length;
      pitch = same.reduce((a, b) => a + b) / same.length;
    }
  }
  if (votes < 3) return null;
  // The longest run of lines on one spacing. A line may be missing, where
  // something else was drawn over it.
  var best = <double>[];
  for (var i = 0; i < long.length; i++) {
    final run = [long[i]];
    for (var j = i + 1; j < long.length; j++) {
      final steps = (long[j] - run.last) / pitch;
      if (steps > 3.5) break;
      if (steps > .5 && (steps - steps.round()).abs() < .12) run.add(long[j]);
    }
    // A lone line further away is a frame or an ornament, not the grid.
    bool isFar(double a, double b) => (a - b).abs() > pitch * 1.5;
    while (run.length > 4 &&
        (isFar(run.last, run[run.length - 2]) ||
            isFar(run.last, run[run.length - 3]) &&
                run.length > 6 &&
                isFar(run[run.length - 2], run[run.length - 3]))) {
      run.removeLast();
    }
    while (run.length > 4 && isFar(run[0], run[1])) {
      run.removeAt(0);
    }
    if (run.length > best.length) best = run;
  }
  final squares = ((best.last - best.first) / pitch).round();
  final exact = (best.last - best.first) / squares;
  // How the grid is drawn: looks that are mostly long lines at its places. A
  // pattern can have lines like the frame, so one long line isn't enough.
  final looks = <LineStyle, (int fits, int all)>{};
  for (final line in lines) {
    final k = (line.at - best.first) / exact;
    final isLong = line.to - line.from > longest * .25;
    final fits = isLong && (k - k.roundToDouble()).abs() < .05;
    for (final style in {for (final piece in line.pieces) styleOf(piece)}) {
      final (yes, all) = looks[style] ?? (0, 0);
      looks[style] = (yes + (fits ? 1 : 0), all + 1);
    }
  }
  styles.addAll([
    for (final MapEntry(:key, value: (yes, all)) in looks.entries)
      if (yes * 2 > all) key,
  ]);
  return _Rule(best.first, exact, squares);
}

/// The grid that coloured squares or pictures of one size make together.
Grid? _gridOfSquares(PdfPage page, List<LineStyle> styles) {
  final sizes = <int, List<(double left, double top, double size)>>{};
  void add(double left, double top, double width, double height) {
    if (width < 1.5 || (width / height - 1).abs() > .25) return;
    (sizes[(width * 5).round()] ??= []).add((left, top, width));
  }

  for (final b in page.boxes) {
    add(b.left, b.top, b.width, b.height);
  }
  for (final m in page.marks) {
    if (m.kind == MarkKind.picture) add(m.left, m.top, m.width, m.height);
  }
  if (sizes.isEmpty) return null;
  final most = sizes.values.reduce((a, b) => b.length > a.length ? b : a);
  if (most.length < 50) return null;
  final size = most.first.$3;
  _Rule? rule(double Function((double, double, double)) at) {
    final places = most.map(at).toList()..sort();
    final edges = <double>[];
    for (final p in places) {
      if (edges.isEmpty || p - edges.last > size * .3) edges.add(p);
    }
    if (edges.length < 4) return null;
    final gaps = [
      for (var i = 1; i < edges.length; i++) edges[i] - edges[i - 1],
    ]..sort();
    final pitch = gaps[gaps.length ~/ 2];
    final count = ((edges.last - edges.first) / pitch).round();
    final exact = (edges.last - edges.first) / count;
    // Every edge must be on the grid, or it isn't one.
    final off = edges.where((e) {
      final k = (e - edges.first) / exact;
      return (k - k.roundToDouble()).abs() > .15;
    });
    if (off.length > edges.length * .1) return null;
    return _Rule(edges.first - (exact - size) / 2, exact, count + 1);
  }

  final columns = rule((s) => s.$1), rows = rule((s) => s.$2);
  if (columns == null || rows == null) return null;
  if (!_isSquare(columns.pitch, rows.pitch)) return null;
  return _grid(columns, rows, {...styles});
}
