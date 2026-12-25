import 'grid.dart';
import 'page_items.dart';

/// A line that isn't part of the grid, in squares of the whole chart.
typedef Drawn = ({
  double x1,
  double y1,
  double x2,
  double y2,
  int color,
  int width,
});

class ReadChart {
  /// What is in each square: the looks of the things found there.
  final squares = <(int, int), Set<String>>{};
  final lines = <Drawn>{};

  /// Squares that are on two pages, and look different there.
  int conflicts = 0;

  /// Where in the square we met each pen stroke.
  final strokes = <String, List<(double, double)>>{};
  final pages = <String>[];
}

/// Reads [pages] (counted from 0) of [file] as one chart.
ReadChart readChart(PdfFile file, Iterable<int> pages) {
  final result = ReadChart();
  for (final index in pages) {
    final page = file.read(index);
    final grid = findGrid(page);
    if (grid == null) {
      result.pages.add('${index + 1}: no grid');
      continue;
    }
    final at = findPlace(page, grid);
    final found = <(int, int), Set<String>>{};
    final pitch = grid.columns.pitch;
    // Some symbols are drawn with a pen. Then it matters where in the square
    // each stroke is, because "=" and "–" have the same strokes.
    String stroke(Item item, double c, double r) {
      final x = c - c.floor(), y = r - r.floor();
      final known = result.strokes[item.key] ??= [];
      var i = known.indexWhere(
        (k) => (k.$1 - x).abs() < .08 && (k.$2 - y).abs() < .08,
      );
      if (i < 0) {
        known.add((x, y));
        i = known.length - 1;
      }
      return '${item.key} #$i';
    }

    void put(Item item, {double least = 0, bool drawn = false}) {
      if (item.width > pitch * 1.3 || item.height > pitch * 1.3) return;
      if (item.width < pitch * least && item.height < pitch * least) return;
      final (c, r) = grid.place(item.x, item.y);
      if (c < 0 || r < 0) return;
      if (c >= grid.columns.count || r >= grid.rows.count) return;
      final (x, y) = at.of(grid, c, r);
      (found[(x.floor(), y.floor())] ??= {}).add(
        drawn ? stroke(item, c, r) : item.key,
      );
    }

    page.chars.forEach(put);
    page.pictures.forEach(put);
    for (final shape in page.shapes) {
      if (shape.key.startsWith('fill')) put(shape, least: .15);
    }
    if (found.length < page.boxes.length / 2) {
      for (final shape in page.shapes) {
        if (shape.key.startsWith('line') &&
            shape.width < pitch * .95 &&
            shape.height < pitch * .95) {
          put(shape, drawn: true);
        }
      }
    }
    // A square without a symbol, but with a colour of its own.
    final bare = <Item>[
      for (final b in page.boxes)
        if ((b.width / pitch - 1).abs() < .1 && b.color != 0xffffff) b,
    ];
    final filled = {...found.keys};
    for (final b in bare) {
      final (c, r) = grid.place(b.x, b.y);
      if (c < 0 || r < 0 || c >= grid.columns.count || r >= grid.rows.count)
        continue;
      final (x, y) = at.of(grid, c, r);
      final cell = (x.floor(), y.floor());
      if (!filled.contains(cell)) {
        (found[cell] ??= {}).add('colour ${b.color.toRadixString(16)}');
      }
    }
    for (final entry in found.entries) {
      final before = result.squares[entry.key];
      if (before == null) {
        result.squares[entry.key] = entry.value;
      } else if (before.length != entry.value.length ||
          !before.containsAll(entry.value)) {
        result.conflicts++;
      }
    }
    var lines = 0;
    for (final s in page.segments) {
      final (x1, y1) = grid.place(s.x1, s.y1);
      final (x2, y2) = grid.place(s.x2, s.y2);
      if ([x1, x2].any((v) => v < -.1 || v > grid.columns.count + .1)) continue;
      if ([y1, y2].any((v) => v < -.1 || v > grid.rows.count + .1)) continue;
      if (grid.styles.contains(Grid.style(s)) || s.width < pitch * .06)
        continue;
      // The frame, or a line of the grid in the look of something else.
      if ((x2 - x1).abs() > grid.columns.count * .9 && (y1 - y2).abs() < .05 ||
          (y2 - y1).abs() > grid.rows.count * .9 && (x1 - x2).abs() < .05) {
        continue;
      }
      double tidy(double v) => (v * 4).round() / 4;
      final from = at.of(grid, x1, y1), to = at.of(grid, x2, y2);
      var line = (
        x1: tidy(from.$1),
        y1: tidy(from.$2),
        x2: tidy(to.$1),
        y2: tidy(to.$2),
        color: s.color,
        width: (s.width / pitch * 100).round(),
      );
      if (line.x1 > line.x2 || line.x1 == line.x2 && line.y1 > line.y2) {
        line = (
          x1: line.x2,
          y1: line.y2,
          x2: line.x1,
          y2: line.y1,
          color: line.color,
          width: line.width,
        );
      }
      if (line.x1 == line.x2 && line.y1 == line.y2) continue;
      if (result.lines.add(line)) lines++;
    }
    result.pages.add(
      '${index + 1}: ${grid.columns.count}×${grid.rows.count} '
      'squares of ${pitch.toStringAsFixed(2)}, starts at $at, '
      '${found.length} filled, $lines new lines',
    );
  }
  return result;
}
