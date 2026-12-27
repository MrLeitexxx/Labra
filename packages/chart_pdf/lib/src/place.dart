import 'dart:math';

import 'grid.dart';
import 'pdf_page.dart';

/// Where a part of a chart belongs in the whole.
class Place {
  const Place(
    this.column,
    this.row, {
    this.isTurned = false,
    this.fromMiddle = false,
  });

  /// What to add to a column and a row of the page. Null if not printed.
  final int? column, row;

  /// The chart is printed sideways: its rows run from the bottom to the top
  /// of the page.
  final bool isTurned;

  /// The numbers count from the middle of the chart, to both sides.
  final bool fromMiddle;

  /// A position on [grid], in squares of the whole chart.
  (double column, double row) of(Grid grid, double c, double r) => isTurned
      ? (grid.rows - r + (column ?? 0), c + (row ?? 0))
      : (c + (column ?? 0), r + (row ?? 0));

  @override
  String toString() =>
      '$column, $row${isTurned ? ', turned' : ''}'
      '${fromMiddle ? ', from the middle' : ''}';
}

class _Label {
  _Label(this.value, this.at, {this.isStacked = false});

  final int value;
  final double at;
  final bool isStacked;
}

/// Whether [digits] are a part of a text such as “Page 8 of 10” or a title. The
/// numbers along the edges stand alone, or next to a symbol on the chart.
bool _isInText(PdfPage page, Grid grid, List<Mark> digits) => page.chars.any(
  (c) =>
      !'0123456789'.contains(c.text!) &&
      c.text!.trim().isNotEmpty &&
      (c.baseline - digits.first.baseline).abs() < .6 &&
      (c.size - digits.first.size).abs() < .1 &&
      digits.any(
        (d) => max(c.left - d.right, d.left - c.right) < d.size * .6,
      ) &&
      !grid.has(c.x, c.y),
);

/// Reads the numbers printed along the edges of [grid].
Place findPlace(PdfPage page, Grid grid) {
  final digits = [
    for (final c in page.chars)
      if (c.text!.length == 1 && '0123456789'.contains(c.text!)) c,
  ];
  final top = <_Label>[], side = <_Label>[];
  for (var i = 0; i < digits.length;) {
    var j = i + 1;
    while (j < digits.length &&
        digits[j].font == digits[i].font &&
        (digits[j].size - digits[i].size).abs() < .1 &&
        _distance(digits[j], digits[j - 1]) <
            max(digits[j].height, digits[j].width) * 1.15) {
      j++;
    }
    final group = digits.sublist(i, j);
    i = j;
    final left = group.map((d) => d.left).reduce(min);
    final right = group.map((d) => d.right).reduce(max);
    final above = group.map((d) => d.top).reduce(min);
    final below = group.map((d) => d.bottom).reduce(max);
    final c = grid.columnAt((left + right) / 2);
    final r = grid.rowAt((above + below) / 2);
    // Other text on the page has numbers too, but further away.
    if (!grid.has((left + right) / 2, (above + below) / 2, 8)) continue;
    if (group.length > 4) continue;
    var value = int.parse(group.map((d) => d.text).join());
    final isStacked = group.length > 1 && below - above > right - left;
    if (value == 0 || value % 5 != 0) continue;
    final isOver = r < 0 || r > grid.rows;
    final isBeside = c < 0 || c > grid.columns;
    if (!isOver && !isBeside || _isInText(page, grid, group)) continue;
    if (isOver && c > -.5 && c < grid.columns + .5) {
      top.add(_Label(value, c, isStacked: isStacked));
    }
    if (isBeside && r > -.5 && r < grid.rows + .5) {
      side.add(_Label(value, r, isStacked: isStacked));
    }
  }
  bool areStacked(List<_Label> labels) =>
      labels.where((l) => l.isStacked).length * 2 > labels.length;
  final isTurned = areStacked(top) && areStacked(side);
  final (columns, m1) = isTurned
      ? _offset([for (final l in side) _Label(l.value, grid.rows - l.at)])
      : _offset(top);
  final (rows, m2) = _offset(isTurned ? top : side);
  return Place(columns, rows, isTurned: isTurned, fromMiddle: m1 || m2);
}

double _distance(Mark a, Mark b) => sqrt(pow(a.x - b.x, 2) + pow(a.y - b.y, 2));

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
  void vote(int offset, {required bool isBefore}) {
    final (n, middle) = votes[offset] ?? (0, false);
    votes[offset] = (n + 1, middle || isBefore);
  }

  for (final l in labels) {
    vote(l.value - (atLines ? l.at.round() : l.at.ceil()), isBefore: false);
    vote(-l.value - (atLines ? l.at.round() : l.at.floor()), isBefore: true);
  }
  final best = votes.entries.reduce((a, b) {
    if (a.value.$1 != b.value.$1) return a.value.$1 > b.value.$1 ? a : b;
    return a.value.$2 && !b.value.$2 ? b : a;
  });
  // One vote among many numbers is an accident.
  if (best.value.$1 == 1 && labels.length > 2) return (null, false);
  return (best.key, best.value.$2);
}
