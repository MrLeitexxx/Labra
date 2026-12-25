import 'dart:math';

import 'page_items.dart';

/// Evenly spaced lines in one direction.
class Rule {
  Rule(this.start, this.pitch, this.count);
  final double start, pitch;

  /// The number of squares between the first and the last line.
  final int count;

  double at(num square) => start + square * pitch;
  double place(double position) => (position - start) / pitch;
}

class Grid {
  Grid(this.columns, this.rows, this.styles);
  final Rule columns;

  /// Counted from the bottom, as in the PDF.
  final Rule rows;

  /// Line widths and colours that the grid itself is drawn with.
  final Set<(int, int)> styles;

  /// The column and row (from the top) as fractions.
  (double, double) place(double x, double y) =>
      (columns.place(x), rows.count - rows.place(y));

  static (int, int) style(Segment s) => ((s.width * 20).round(), s.color);
}

/// Finds the biggest set of evenly spaced lines, both ways.
Grid? findGrid(PageItems page) {
  final across = <(double, double, Segment)>[],
      down = <(double, double, Segment)>[];
  for (final s in page.segments) {
    final w = (s.x2 - s.x1).abs(), h = (s.y2 - s.y1).abs();
    if (h < .05 && w > 1) across.add(((s.y1 + s.y2) / 2, w, s));
    if (w < .05 && h > 1) down.add(((s.x1 + s.x2) / 2, h, s));
  }
  final styles = <(int, int)>{};
  final columns = _rule(down, styles), rows = _rule(across, styles);
  final fromLines =
      columns == null ||
          rows == null ||
          (columns.pitch / rows.pitch - 1).abs() > .2
      ? null
      : Grid(columns, rows, styles);
  final fromSquares = _gridOfSquares(page, styles);
  if (fromSquares == null) return fromLines;
  // Some charts have only a line after every tenth square.
  if (fromLines == null ||
      fromLines.columns.pitch > fromSquares.columns.pitch * 1.8) {
    return fromSquares;
  }
  return fromLines;
}

/// The grid that coloured squares or pictures of one size make together.
Grid? _gridOfSquares(PageItems page, Set<(int, int)> styles) {
  final sizes = <int, List<Item>>{};
  for (final item in [...page.boxes, ...page.pictures]) {
    if (item.width < 1.5 || (item.width / item.height - 1).abs() > .25)
      continue;
    (sizes[(item.width * 5).round()] ??= []).add(item);
  }
  if (sizes.isEmpty) return null;
  final most = sizes.values.reduce((a, b) => b.length > a.length ? b : a);
  if (most.length < 50) return null;
  Rule? rule(double Function(Item) at) {
    final places = most.map(at).toList()..sort();
    final edges = <double>[];
    for (final p in places) {
      if (edges.isEmpty || p - edges.last > most.first.width * .3) edges.add(p);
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
    final inset = (exact - most.first.width) / 2;
    return Rule(edges.first - inset, exact, count + 1);
  }

  final columns = rule((i) => i.left), rows = rule((i) => i.bottom);
  if (columns == null || rows == null) return null;
  if ((columns.pitch / rows.pitch - 1).abs() > .2) return null;
  return Grid(columns, rows, styles);
}

Rule? _rule(List<(double, double, Segment)> lines, Set<(int, int)> styles) {
  if (lines.isEmpty) return null;
  lines.sort((a, b) => a.$1.compareTo(b.$1));
  // Lines at the same place count as one, however many pieces they have.
  final places = <(double, double)>[];
  var from = 0;
  for (var i = 1; i <= lines.length; i++) {
    if (i < lines.length && lines[i].$1 - lines[i - 1].$1 < .3) continue;
    final group = lines.sublist(from, i);
    final length = group.fold(.0, (sum, l) => sum + l.$2);
    places.add((
      group.fold(.0, (sum, l) => sum + l.$1 * l.$2) / length,
      _covered(group.map((l) => l.$3)),
    ));
    from = i;
  }
  final longest = places.map((p) => p.$2).reduce(max);
  // Drawn pieces of a pattern are far shorter than a line of the grid.
  final long = [
    for (final p in places)
      if (p.$2 > longest * .3) p.$1,
  ];
  if (long.length < 4) return null;
  final gaps = [for (var i = 1; i < long.length; i++) long[i] - long[i - 1]]
    ..sort();
  // The gap that most others agree with.
  var pitch = .0, votes = 0;
  for (final gap in gaps) {
    if (gap < 1.5) continue;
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
    bool lone(double a, double b) => (a - b).abs() > pitch * 1.5;
    while (run.length > 4 &&
        (lone(run.last, run[run.length - 2]) ||
            lone(run.last, run[run.length - 3]) &&
                run.length > 6 &&
                lone(run[run.length - 2], run[run.length - 3]))) {
      run.removeLast();
    }
    while (run.length > 4 && lone(run[0], run[1])) {
      run.removeAt(0);
    }
    if (run.length > best.length) best = run;
  }
  final squares = ((best.last - best.first) / pitch).round();
  final exact = (best.last - best.first) / squares;
  // How the grid is drawn: looks that are mostly long lines at its places. A
  // pattern can have lines like the frame, so one long line isn't enough.
  final looks = <(int, int), (int, int)>{};
  for (final l in lines) {
    final k = (l.$1 - best.first) / exact;
    final fits = l.$2 > longest * .25 && (k - k.roundToDouble()).abs() < .05;
    final (yes, all) = looks[Grid.style(l.$3)] ?? (0, 0);
    looks[Grid.style(l.$3)] = (yes + (fits ? 1 : 0), all + 1);
  }
  styles.addAll([
    for (final MapEntry(:key, value: (yes, all)) in looks.entries)
      if (yes * 2 > all) key,
  ]);
  return Rule(best.first, exact, squares);
}

/// How much of a line is drawn. Pieces on top of each other count once.
double _covered(Iterable<Segment> pieces) {
  final spans = [
    for (final s in pieces)
      if ((s.x1 - s.x2).abs() > (s.y1 - s.y2).abs())
        (min(s.x1, s.x2), max(s.x1, s.x2))
      else
        (min(s.y1, s.y2), max(s.y1, s.y2)),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  var total = .0, end = double.negativeInfinity;
  for (final (from, to) in spans) {
    if (to <= end) continue;
    total += to - max(from, end);
    end = to;
  }
  return total;
}

/// Where a page belongs in the whole chart.
class Place {
  const Place(
    this.column,
    this.row, {
    this.turned = false,
    this.middle = false,
  });

  /// What to add to a column and a row of the page; null if not printed.
  final int? column, row;

  /// The chart is printed sideways: its rows run from the bottom to the top
  /// of the page.
  final bool turned;

  /// The numbers count from the middle of the chart, to both sides.
  final bool middle;

  (double, double) of(Grid grid, double c, double r) => turned
      ? (grid.rows.count - r + (column ?? 0), c + (row ?? 0))
      : (c + (column ?? 0), r + (row ?? 0));

  @override
  String toString() =>
      '$column, $row${turned ? ', turned' : ''}'
      '${middle ? ', from the middle' : ''}';
}

class _Label {
  _Label(this.value, this.at, this.stacked);
  final int value;
  final double at;
  final bool stacked;
}

/// Reads the numbers printed along the edges.
Place findPlace(PageItems page, Grid grid) {
  final digits = [
    for (final c in page.chars)
      if (RegExp(r'^\d$').hasMatch(c.text!)) c,
  ];
  final top = <_Label>[], side = <_Label>[];
  for (var i = 0; i < digits.length;) {
    var j = i + 1;
    while (j < digits.length &&
        digits[j].key.split(' ').first == digits[i].key.split(' ').first &&
        sqrt(
              pow(digits[j].x - digits[j - 1].x, 2) +
                  pow(digits[j].y - digits[j - 1].y, 2),
            ) <
            max(digits[j].height, digits[j].width) * 1.15) {
      j++;
    }
    final group = digits.sublist(i, j);
    i = j;
    final left = group.map((d) => d.left).reduce(min);
    final right = group.map((d) => d.right).reduce(max);
    final bottom = group.map((d) => d.bottom).reduce(min);
    final height = group.map((d) => d.top).reduce(max);
    final value = int.parse(group.take(5).map((d) => d.text).join());
    if (value == 0 || value % 5 != 0) continue;
    final (c, r) = grid.place((left + right) / 2, (bottom + height) / 2);
    final stacked = group.length > 1 && height - bottom > right - left;
    final insideColumns = c > -.5 && c < grid.columns.count + .5;
    final insideRows = r > -.5 && r < grid.rows.count + .5;
    final above = r < 0 || r > grid.rows.count;
    final beside = c < 0 || c > grid.columns.count;
    // Other text on the page has numbers too, but further away.
    if (c < -8 || r < -8) continue;
    if (c > grid.columns.count + 8 || r > grid.rows.count + 8) continue;
    if (above && insideColumns) top.add(_Label(value, c, stacked));
    if (beside && insideRows) side.add(_Label(value, r, stacked));
  }
  final turned =
      top.where((l) => l.stacked).length * 2 > top.length &&
      side.where((l) => l.stacked).length * 2 > side.length;
  final (columns, m1) = turned
      ? _offset([
          for (final l in side) _Label(l.value, grid.rows.count - l.at, false),
        ])
      : _offset(top);
  final (rows, m2) = _offset(turned ? top : side);
  return Place(columns, rows, turned: turned, middle: m1 || m2);
}

/// What to add to the position of a label to get its number, and whether the
/// numbers count from the middle.
(int?, bool) _offset(List<_Label> labels) {
  if (labels.isEmpty) return (null, false);
  // A number is printed at the line after the square, or in the square.
  final atLines =
      labels.where((l) => (l.at - l.at.roundToDouble()).abs() < .3).length * 2 >
      labels.length;
  // Left of the middle, square 10 is 10 squares before it. So numbers that
  // count from the middle agree on where it is, from both sides.
  final votes = <int, (int, bool)>{};
  void vote(int offset, bool down) {
    final (n, middle) = votes[offset] ?? (0, false);
    votes[offset] = (n + 1, middle || down);
  }

  for (final l in labels) {
    vote(l.value - (atLines ? l.at.round() : l.at.ceil()), false);
    vote(-l.value - (atLines ? l.at.round() : l.at.floor()), true);
  }
  final best = votes.entries.reduce((a, b) {
    if (a.value.$1 != b.value.$1) return a.value.$1 > b.value.$1 ? a : b;
    return a.value.$2 && !b.value.$2 ? b : a;
  });
  // One vote among many numbers is an accident.
  if (best.value.$1 == 1 && labels.length > 2) return (null, false);
  return (best.key, best.value.$2);
}
