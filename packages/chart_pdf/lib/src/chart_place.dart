import 'dart:math';
import 'dart:typed_data';

import 'grid.dart';
import 'pdf_file.dart';
import 'pdf_page.dart';
import 'place.dart';

/// Where a part of a chart is on a page, and in the whole chart. The app finds
/// this itself, or the user shows it.
class ChartPlace {
  const ChartPlace({
    required this.page,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
    required this.columns,
    required this.rows,
    this.column = 0,
    this.row = 0,
    this.isTurned = false,
  });

  ChartPlace.of(int page, Grid grid, Place place)
    : this(
        page: page,
        left: grid.left,
        top: grid.top,
        right: grid.right,
        bottom: grid.bottom,
        columns: grid.columns,
        rows: grid.rows,
        column: place.column ?? 0,
        row: place.row ?? 0,
        isTurned: place.isTurned,
      );

  /// Counted from 0.
  final int page;

  /// The outer edges of the squares, in points.
  final double left, top, right, bottom;

  /// How many squares there are on this page.
  final int columns, rows;

  /// The squares of the chart that are before this part.
  final int column, row;

  /// Printed sideways, with the rows from the bottom to the top of the page.
  final bool isTurned;

  Grid get grid => Grid(
    left: left,
    top: top,
    pitchX: (right - left) / columns,
    pitchY: (bottom - top) / rows,
    columns: columns,
    rows: rows,
  );

  Place get place => Place(column, row, isTurned: isTurned);

  ChartPlace copyWith({
    double? left,
    double? top,
    double? right,
    double? bottom,
    int? columns,
    int? rows,
    int? column,
    int? row,
  }) => ChartPlace(
    page: page,
    left: left ?? this.left,
    top: top ?? this.top,
    right: right ?? this.right,
    bottom: bottom ?? this.bottom,
    columns: columns ?? this.columns,
    rows: rows ?? this.rows,
    column: column ?? this.column,
    row: row ?? this.row,
    isTurned: isTurned,
  );

  @override
  String toString() => 'page ${page + 1}: $grid, from $column, $row';
}

/// Counts the squares in a part of a page that the user has shown, and moves
/// its edges to the nearest lines. A finger isn't as exact as that.
///
/// With [columns] and [rows] it only moves the edges. Null if there are no
/// squares to be seen.
ChartPlace? measurePlace(
  PdfFile file,
  int page,
  double left,
  double top,
  double right,
  double bottom, {
  int? columns,
  int? rows,
  bool fromPicture = false,
}) {
  for (final grid in findGrids(file.read(page))) {
    final near = max(grid.pitch * 3, (grid.right - grid.left) * .04);
    if ((columns == null || columns == grid.columns) &&
        (rows == null || rows == grid.rows) &&
        (grid.left - left).abs() < near &&
        (grid.right - right).abs() < near &&
        (grid.top - top).abs() < near &&
        (grid.bottom - bottom).abs() < near &&
        !fromPicture) {
      return ChartPlace.of(page, grid, findPlace(file.read(page), grid));
    }
  }
  final (pageWidth, pageHeight) = file.sizeOf(page);
  // The edge that is meant can be a little outside.
  final room = max(right - left, bottom - top) * .03;
  final l = max(.0, left - room), t = max(.0, top - room);
  final r = min(pageWidth, right + room), b = min(pageHeight, bottom + room);
  if (r - l < 8 || b - t < 8) return null;
  final scale = min(8.0, sqrt(6e6 / ((r - l) * (b - t))));
  final pixels = file.draw(
    page,
    l,
    t,
    ((r - l) * scale).floor(),
    ((b - t) * scale).floor(),
    scale,
  );
  final (across, down) = _changes(pixels);
  final x = _bestRule(
    across,
    (left - l) * scale,
    (right - l) * scale,
    count: columns,
  );
  final y = _bestRule(
    down,
    (top - t) * scale,
    (bottom - t) * scale,
    count: rows,
    pitch: x == null ? null : (x.$2 - x.$1) / x.$3,
  );
  if (x == null || y == null) return null;
  return ChartPlace(
    page: page,
    left: l + x.$1 / scale,
    right: l + x.$2 / scale,
    columns: x.$3,
    top: t + y.$1 / scale,
    bottom: t + y.$2 / scale,
    rows: y.$3,
  );
}

/// How much the colour changes on the average from each column of pixels to
/// the one two further on, and the same for the rows.
(Float64List, Float64List) _changes(Pixels pixels) {
  final Pixels(:width, :height, :colors) = pixels;
  final across = Float64List(width), down = Float64List(height);
  int gray(int color) =>
      (color >> 16) + 2 * (color >> 8 & 0xff) + (color & 0xff);
  for (var y = 1; y < height - 1; y++) {
    for (var x = 1; x < width - 1; x++) {
      final at = y * width + x;
      // A line goes all the way, and a symbol doesn't. So it matters how much
      // of the column changes, not how strongly.
      across[x] += min(
        _enough,
        (gray(colors[at + 1]) - gray(colors[at - 1])).abs() +
            (2 * gray(colors[at]) - gray(colors[at + 1]) - gray(colors[at - 1]))
                .abs(),
      );
      down[y] += min(
        _enough,
        (gray(colors[at + width]) - gray(colors[at - width])).abs() +
            (2 * gray(colors[at]) -
                    gray(colors[at + width]) -
                    gray(colors[at - width]))
                .abs(),
      );
    }
  }
  return (across, down);
}

/// A change of colour that is more than noise, for a sum of four parts.
const _enough = 60;

/// The first and last line and the number of squares between them, near [from]
/// and [to].
(double, double, int)? _bestRule(
  Float64List changes,
  double from,
  double to, {
  int? count,
  double? pitch,
}) {
  final length = to - from;
  // A wide line changes only at its two edges. So the most within a tenth of a
  // square counts.
  var wide = changes;
  int widthAt(double step) => max(1, (step * .1).round());
  final byWidth = <int, Float64List>{};
  void widen(double step) =>
      wide = byWidth[widthAt(step)] ??= _mostNear(changes, widthAt(step));
  double at(double x) {
    final i = x.round();
    return i < 0 || i >= wide.length ? 0 : wide[i];
  }

  final average = changes.fold(.0, (a, b) => a + b) / changes.length;
  if (average == 0) return null;

  /// How clear the lines are, compared with what is between them.
  double clearness(double a, double b, int n) {
    final step = (b - a) / n;
    var lines = .0, between = .0;
    for (var i = 0; i <= n; i++) {
      lines += at(a + i * step);
      if (i < n) between += at(a + (i + .5) * step);
    }
    return lines / (n + 1) - between / n;
  }

  (double, double, double)? bestOf(int n) {
    final step = length / n;
    widen(step);
    // Nearly half a square to each side, or a few pixels if the squares are tiny.
    final reach = max(min(step * .45, length * .025), 3.0),
        move = max(1.0, step / 12);
    (double, double, double)? best;
    for (var a = from - reach; a <= from + reach; a += move) {
      for (var b = to - reach; b <= to + reach; b += move) {
        if (a < -2 || b > changes.length + 1) continue;
        final value = clearness(a, b, n);
        if (best == null || value > best.$3) best = (a, b, value);
      }
    }
    return best;
  }

  final (int, int) counts;
  if (count != null) {
    counts = (count, count);
  } else if (pitch != null) {
    final n = (length / pitch).round();
    counts = (max(1, n - 1), n + 1);
  } else {
    counts = (4, max(4, length ~/ 5));
  }
  final all = <(int, (double, double, double))>[];
  for (var n = counts.$1; n <= counts.$2; n++) {
    if (bestOf(n) case final best?) all.add((n, best));
  }
  if (all.isEmpty) return null;
  final most = all.map((e) => e.$2.$3).reduce(max);
  if (count == null && most < average * .25) return null;
  // Every second or tenth line gives as much, so the finest one is right.
  if (pitch != null || count != null) {
    final (n, (a, b, _)) = all.firstWhere((e) => e.$2.$3 == most);
    return _centred(changes, a, b, n);
  }
  // The middle of the squares can look like a line too, because the symbols
  // are there. It is weaker than the real ones.
  var best = _finest(all, most);
  for (var isSure = false; !isSure;) {
    isSure = true;
    for (final other in all) {
      final parts = (best.$1 / other.$1).round();
      if (parts < 2 || parts > 4 || (best.$1 / parts - other.$1).abs() > .5) {
        continue;
      }
      final (a, b, value) = other.$2;
      if (other.$1 < 8 || value < best.$2.$3 * .7) continue;
      final step = (b - a) / other.$1;
      widen(step);
      final lines = [for (var i = 0; i <= other.$1; i++) at(a + i * step)];
      final between = [
        for (var i = 0; i < other.$1; i++)
          for (var k = 1; k < parts; k++) at(a + (i + k / parts) * step),
      ];
      // Nearly all of the lines have to be there.
      if (_share(between, .5) > _share(lines, .2) * .85) continue;
      best = other;
      isSure = false;
      break;
    }
  }
  // One more or less fits nearly as well in places.
  for (final other in all) {
    if ((other.$1 - best.$1).abs() <= 1 && other.$2.$3 > best.$2.$3) {
      best = other;
    }
  }
  final (n, (a, b, _)) = best;
  return _centred(changes, a, b, n);
}

/// Moves a rule to the middle of its lines, which can be wide.
(double, double, int) _centred(Float64List changes, double a, double b, int n) {
  final step = (b - a) / n, reach = max(2, (step * .2).round());
  final sums = [
    for (var by = -reach; by <= reach; by++)
      () {
        var sum = .0;
        for (var i = 0; i <= n; i++) {
          final x = (a + i * step).round() + by;
          if (x >= 0 && x < changes.length) sum += changes[x];
        }
        return sum;
      }(),
  ];
  // Without what is there everywhere.
  final least = sums.reduce(min) * .5 + sums.reduce(max) * .5;
  var weight = .0, place = .0;
  for (final (i, sum) in sums.indexed) {
    if (sum <= least) continue;
    weight += sum - least;
    place += (sum - least) * (i - reach);
  }
  final by = weight == 0 ? 0 : place / weight;
  return (a + by, b + by, n);
}

/// For each place the most of what is up to [width] away.
Float64List _mostNear(Float64List values, int width) {
  final result = Float64List(values.length);
  for (var i = 0; i < values.length; i++) {
    var most = .0;
    final last = min(values.length - 1, i + width);
    for (var j = max(0, i - width); j <= last; j++) {
      most = max(most, values[j]);
    }
    result[i] = most;
  }
  return result;
}

/// The value that [part] of all [values] are below.
double _share(List<double> values, double part) =>
    (values.toList()..sort())[(values.length * part).floor()];

(int, (double, double, double)) _finest(
  List<(int, (double, double, double))> all,
  double most,
) {
  // The lines after ten squares are often stronger, so the others give less.
  for (final share in const [.5, .3]) {
    final last = all.lastIndexWhere((e) => e.$2.$3 >= most * share);
    // The best near it.
    var best = all[last];
    for (final other in all) {
      if ((other.$1 - best.$1).abs() <= 2 && other.$2.$3 > best.$2.$3) {
        best = other;
      }
    }
    if (best.$2.$3 >= most * .45 || share == .3) return best;
  }
  return all.last;
}
