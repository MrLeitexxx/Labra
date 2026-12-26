import 'dart:math';
import 'dart:typed_data';

import 'cells.dart';
import 'pdf_file.dart';
import 'pdf_page.dart';

/// What a symbol looks like, so that it can be compared with another one that
/// was drawn in another way or size.
class SymbolPicture {
  SymbolPicture._(this.ink, this.aspect);

  static const side = 20;

  /// How dark each point is, from 0 to 1. The symbol fills the whole square.
  final Float64List ink;

  /// Its width, compared with its height.
  final double aspect;

  /// The symbol in the middle of [pixels], or null if there is nothing.
  /// [isSquare] is for a square of a chart, where lines along the edge don't
  /// belong to the symbol. [isWhole] takes all of the picture instead of only
  /// the symbol.
  static SymbolPicture? of(
    Pixels pixels, {
    bool isSquare = false,
    bool isWhole = false,
  }) {
    final darkness = inkOf(pixels);
    final Pixels(:width, :height) = pixels;
    if (isSquare) _removeEdgeLines(darkness, width, height);
    return ofInk(darkness, width, height, isWhole: isWhole);
  }

  /// The symbol in what [inkOf] returns.
  static SymbolPicture? ofInk(
    List<double> darkness,
    int width,
    int height, {
    bool isWhole = false,
  }) {
    var left = width, top = height, right = -1, bottom = -1;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        if (darkness[y * width + x] < .4) continue;
        left = min(left, x);
        right = max(right, x);
        top = min(top, y);
        bottom = max(bottom, y);
      }
    }
    if (right < left) return null;
    if (isWhole) {
      left = top = 0;
      right = width - 1;
      bottom = height - 1;
    } else if (_insideFrame(darkness, width, height) case final inside?) {
      (left, top, right, bottom) = inside;
    }
    final w = right - left + 1, h = bottom - top + 1;
    final ink = List.filled(side * side, .0);
    for (var y = 0; y < side; y++) {
      for (var x = 0; x < side; x++) {
        // The average of what falls in this point.
        final x0 = left + x * w / side, x1 = left + (x + 1) * w / side;
        final y0 = top + y * h / side, y1 = top + (y + 1) * h / side;
        var sum = .0, n = 0;
        for (var v = y0.floor(); v < max(y1.ceil(), y0.floor() + 1); v++) {
          for (var u = x0.floor(); u < max(x1.ceil(), x0.floor() + 1); u++) {
            if (u >= width || v >= height) continue;
            sum += darkness[v * width + u];
            n++;
          }
        }
        ink[y * side + x] = n == 0 ? 0 : sum / n;
      }
    }
    return SymbolPicture._(_soft(ink), w / h);
  }

  static void _removeEdgeLines(List<double> darkness, int width, int height) {
    void clear(int count, int size, int Function(int depth, int i) at) {
      int? last;
      for (var depth = 0; depth < count; depth++) {
        var n = 0;
        for (var i = 0; i < size; i++) {
          if (darkness[at(depth, i)] > .15) n++;
        }
        if (n > size * .8) last = depth;
      }
      if (last == null) return;
      for (var depth = 0; depth <= last; depth++) {
        for (var i = 0; i < size; i++) {
          darkness[at(depth, i)] = 0;
        }
      }
    }

    final rows = (height * .12).round(), columns = (width * .12).round();
    clear(rows, width, (d, i) => d * width + i);
    clear(rows, width, (d, i) => (height - 1 - d) * width + i);
    clear(columns, height, (d, i) => i * width + d);
    clear(columns, height, (d, i) => i * width + width - 1 - d);
  }

  /// The symbol in a drawn square, without that square. Null if there is no
  /// square, or if it is empty and so is the symbol itself.
  static (int, int, int, int)? _insideFrame(
    List<double> darkness,
    int width,
    int height,
  ) {
    bool isRowDark(int y) {
      var n = 0;
      for (var x = 0; x < width; x++) {
        if (darkness[y * width + x] > .4) n++;
      }
      return n > width * .78;
    }

    bool isColumnDark(int x) {
      var n = 0;
      for (var y = 0; y < height; y++) {
        if (darkness[y * width + x] > .4) n++;
      }
      return n > height * .78;
    }

    int? last(int count, int from, int step, bool Function(int) isDark) {
      int? found;
      for (var i = 0; i < count; i++) {
        if (isDark(from + i * step)) found = from + i * step;
      }
      return found;
    }

    final top = last(height ~/ 5, 0, 1, isRowDark);
    final bottom = last(height ~/ 5, height - 1, -1, isRowDark);
    final left = last(width ~/ 5, 0, 1, isColumnDark);
    final right = last(width ~/ 5, width - 1, -1, isColumnDark);
    if (top == null || bottom == null || left == null || right == null) {
      return null;
    }
    var l = width, t = height, r = -1, b = -1;
    for (var y = top + 2; y < bottom - 1; y++) {
      for (var x = left + 2; x < right - 1; x++) {
        if (darkness[y * width + x] < .4) continue;
        l = min(l, x);
        r = max(r, x);
        t = min(t, y);
        b = max(b, y);
      }
    }
    // A black square isn't a frame.
    if (r < l || l == left + 2 && r == right - 2) return null;
    return (l, t, r, b);
  }

  /// A little blurred, so that a small shift doesn't matter.
  static Float64List _soft(List<double> ink) => Float64List.fromList([
    for (var y = 0; y < side; y++)
      for (var x = 0; x < side; x++)
        () {
          var sum = .0, weight = .0;
          for (var dy = -1; dy <= 1; dy++) {
            for (var dx = -1; dx <= 1; dx++) {
              final u = x + dx, v = y + dy;
              final k = dx == 0 && dy == 0
                  ? 4.0
                  : (dx == 0 || dy == 0 ? 2.0 : 1.0);
              weight += k;
              if (u < 0 || v < 0 || u >= side || v >= side) continue;
              sum += ink[v * side + u] * k;
            }
          }
          return sum / weight;
        }(),
  ]);

  /// More than [likeness] can be. This is quick, and most pictures are clearly
  /// different.
  double likenessAtMost(SymbolPicture other) => amount == 0 || other.amount == 0
      ? 0
      : min(amount, other.amount) / max(amount, other.amount);

  /// How much ink there is.
  late final double amount = ink.fold(0, (a, b) => a + b);

  /// Whether it is only a block of colour.
  bool get isSolid => amount > side * side * .88;

  /// The best [likeness] if one of them is moved a little.
  double likenessMoved(SymbolPicture other) {
    // Comparing takes time, and most are clearly different.
    if (min(amount, other.amount) < max(amount, other.amount) * .6) return 0;
    if (likeness(other) < .35) return 0;
    final a = ink, b = other.ink;
    var best = .0;
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -1; dx <= 1; dx++) {
        var both = .0, either = .0;
        for (var y = 1; y < side - 1; y++) {
          final end = y * side + side - 1, move = dy * side + dx;
          for (var i = y * side + 1; i < end; i++) {
            final p = a[i], q = b[i + move];
            if (p < q) {
              both += p;
              either += q;
            } else {
              both += q;
              either += p;
            }
          }
        }
        if (either > 0) best = max(best, both / either);
      }
    }
    return best;
  }

  /// From 0 for nothing in common to 1 for the same.
  double likeness(SymbolPicture other) {
    final a = ink, b = other.ink;
    var both = .0;
    for (var i = 0; i < a.length; i++) {
      final p = a[i], q = b[i];
      both += p < q ? p : q;
    }
    final either = amount + other.amount - both;
    if (either == 0) return 0;
    final ratio = aspect > other.aspect
        ? other.aspect / aspect
        : aspect / other.aspect;
    // A dash and a block fill their square in the same way.
    return both / either * min(1, ratio + .15);
  }
}

/// How much each point differs from the background, which is the colour that
/// most of the edge has. From 0 to 1.
///
/// The background isn't [notPaper] if there is something else: a line along the
/// edge can have the colour of the symbol. A [background] that isn't white is
/// used if the picture has it, because what is outside of it can be there too.
List<double> inkOf(Pixels pixels, {int? notPaper, int background = 0xffffff}) {
  final Pixels(:width, :height, :colors) = pixels;
  final edge = <int, int>{};
  void count(int x, int y) {
    // Nearly the same colours count as one.
    final color = pixels.at(x, y) & 0xf8f8f8;
    edge[color] = (edge[color] ?? 0) + 1;
  }

  for (var x = 0; x < width; x++) {
    count(x, 0);
    count(x, height - 1);
  }
  for (var y = 1; y < height - 1; y++) {
    count(0, y);
    count(width - 1, y);
  }
  int distance(int a, int b) {
    final red = ((a >> 16 & 0xff) - (b >> 16 & 0xff)).abs();
    final green = ((a >> 8 & 0xff) - (b >> 8 & 0xff)).abs();
    final blue = ((a & 0xff) - (b & 0xff)).abs();
    return max(red, max(green, blue));
  }

  var candidates = edge.entries.toList();
  if (notPaper != null) {
    final others = [
      for (final entry in candidates)
        if (distance(entry.key, notPaper) > 96) entry,
    ];
    final most = others.fold(0, (most, entry) => max(most, entry.value));
    if (most > (width + height) * .2) candidates = others;
  }
  var paper = candidates.reduce((a, b) => b.value > a.value ? b : a).key;
  if (background != 0xffffff && distance(paper, background) > 32) {
    final like = <int, int>{};
    for (final color in colors) {
      if (distance(color, background) > 32) continue;
      like[color] = (like[color] ?? 0) + 1;
    }
    final found = like.values.fold(0, (sum, n) => sum + n);
    if (found > colors.length * .15) {
      paper = like.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    }
  }

  final values = [for (final color in colors) distance(color, paper)];
  var most = 48;
  for (final value in values) {
    if (value > most) most = value;
  }
  return [for (final value in values) value / most];
}

/// Draws all [areas], each about [size] pixels at its longest side, with a
/// narrow edge around it. With a negative [edge] it is a little less than the
/// area, such as a square without its lines.
Map<Area, Pixels> drawAreas(
  PdfFile file,
  Iterable<Area> areas,
  int size, {
  double edge = .06,
}) {
  final result = <Area, Pixels>{};
  // Drawing one piece takes about as long as a large part of the page. So those
  // near each other are cut out of one picture.
  final byTile = <PictureTile, List<Area>>{};
  for (final area in areas.toSet()) {
    final tile = tileOf(area, size, edge: edge);
    if (file.drawn[(area, tile.scale, edge)] case final known?) {
      result[area] = known;
    } else {
      (byTile[tile] ??= []).add(area);
    }
  }
  final tiles = byTile.keys.toList()..sort((a, b) => a.page - b.page);
  for (final tile in tiles) {
    final own = byTile[tile]!, scale = tile.scale;
    final boxes = [
      for (final Area(:left, :top, :right, :bottom, size: side) in own)
        (
          ((left - side * edge) * scale).floor(),
          ((top - side * edge) * scale).floor(),
          ((right + side * edge) * scale).ceil(),
          ((bottom + side * edge) * scale).ceil(),
        ),
    ];
    final left = boxes.map((b) => b.$1).reduce(min);
    final top = boxes.map((b) => b.$2).reduce(min);
    final picture = file.draw(
      tile.page,
      left / scale,
      top / scale,
      boxes.map((b) => b.$3).reduce(max) - left,
      boxes.map((b) => b.$4).reduce(max) - top,
      scale,
    );
    for (final (i, area) in own.indexed) {
      final (l, t, r, b) = boxes[i];
      final piece = picture.cut(l - left, t - top, r - l, b - t);
      result[area] = file.drawn[(area, scale, edge)] = area.isTurned
          ? _upright(piece)
          : piece;
    }
  }
  return result;
}

/// The tile that has [area] when it is drawn in [size] pixels.
PictureTile tileOf(Area area, int size, {double edge = .06}) {
  final step = (log(size / max(area.size, .5)) / _step).round();
  final scale = exp(step * _step), more = area.size * edge;
  return PictureTile(
    area.page,
    step,
    ((area.left - more) * scale).floor() ~/ tileSize,
    ((area.top - more) * scale).floor() ~/ tileSize,
  );
}

/// A part of a page at some size.
class PictureTile {
  const PictureTile(this.page, this.step, this.x, this.y);

  final int page, step;

  /// Its place, in tiles.
  final int x, y;

  /// Pixels for each point.
  double get scale => exp(step * _step);

  @override
  bool operator ==(Object other) =>
      other is PictureTile &&
      other.page == page &&
      other.step == step &&
      other.x == x &&
      other.y == y;

  @override
  int get hashCode => Object.hash(page, step, x, y);
}

/// In pixels.
const tileSize = 1200;

const _step = .4;

Pixels _upright(Pixels pixels) {
  final Pixels(:width, :height) = pixels;
  return Pixels(height, width, [
    for (var y = 0; y < width; y++)
      for (var x = 0; x < height; x++) pixels.at(y, height - 1 - x),
  ]);
}
