import 'dart:math';

import 'cells.dart';
import 'pdf_file.dart';
import 'pdf_page.dart';
import 'pictures.dart';

/// Reads the squares of [parts] from how the pages look. This is for PDFs that
/// have the whole chart as one picture, where [readCells] finds nothing.
///
/// It only finds whole squares.
CellMap readPictureCells(PdfFile file, List<ChartPart> parts) =>
    _PictureReader(file).read(parts);

class _Square {
  _Square(this.cell, this.area, this.color, this.ink, this.picture);

  final (int, int) cell;
  final Area area;

  /// Behind the symbol.
  final int color;
  final int ink;

  /// Null if there is only a colour.
  final SymbolPicture? picture;
}

/// Squares that look the same.
class _Kind {
  _Kind(this.color, this.picture, this.look);

  final int color;
  final SymbolPicture? picture;
  final Look look;
  int count = 1;

  /// The one that this is really.
  _Kind? into;
}

class _PictureReader {
  _PictureReader(this.file);

  final PdfFile file;
  final result = CellMap();

  /// Pixels for the side of a square.
  static const _side = 28;

  CellMap read(List<ChartPart> parts) {
    final squares = <(int, int), _Square>{};
    for (final part in parts) {
      for (final square in _squaresOf(part)) {
        final before = squares[square.cell];
        if (before == null) {
          squares[square.cell] = square;
        } else if (!_isSame(before, square)) {
          result.conflicts++;
        }
      }
    }
    final colors = _mainColors(squares.values);
    final kinds = <int, List<_Kind>>{};
    final kindOf = <_Square, _Kind>{};
    for (final square in squares.values) {
      final color = colors[square.color]!;
      result.fills[square.cell] = color;
      result.squares[square.cell] = square.area;
      if (square.picture == null && color == 0xffffff) continue;
      kindOf[square] = _kindOf(square, color, kinds[color] ??= []);
    }
    for (final own in kinds.values) {
      _unite(own);
    }
    for (final MapEntry(key: square, value: own) in kindOf.entries) {
      var kind = own;
      while (kind.into != null) {
        kind = kind.into!;
      }
      final color = colors[square.color]!;
      result.whole[square.cell] = kind.look.id;
      kind.look.backgrounds[color] = (kind.look.backgrounds[color] ?? 0) + 1;
      if (square.picture != null) {
        kind.look.inks[square.ink] = (kind.look.inks[square.ink] ?? 0) + 1;
      }
      if (kind.look.samples.length < 40) {
        kind.look.samples.add(square.area);
        kind.look.squares.add(square.area);
      }
    }
    return result;
  }

  /// The kind of [square] among those with the same colour.
  _Kind _kindOf(_Square square, int color, List<_Kind> kinds) {
    final picture = square.picture;
    _Kind? same;
    var best = .7;
    for (final kind in kinds) {
      final other = kind.picture;
      if (picture == null || other == null) {
        if (picture == other) {
          kind.count++;
          return kind;
        }
        continue;
      }
      final likeness = picture.likenessMoved(other);
      if (likeness > best) (same, best) = (kind, likeness);
      if (likeness > .9) break;
    }
    if (same != null) {
      same.count++;
      return same;
    }
    final id = result.looks.length;
    final look = Look(
      id,
      picture == null ? 'color $color' : 'picture $id',
      {},
      [],
      fill: picture == null ? color : null,
    );
    result.looks.add(look);
    final kind = _Kind(color, picture, look);
    kinds.add(kind);
    return kind;
  }

  /// A line through a square makes its symbol look different. Those are rare,
  /// and still the most like the right one.
  void _unite(List<_Kind> kinds) {
    kinds.sort((a, b) => b.count - a.count);
    for (final (i, kind) in kinds.indexed) {
      if (kind.picture == null) continue;
      _Kind? same;
      var best = .0, second = .0;
      for (final other in kinds.take(i)) {
        if (other.picture == null || other.into != null) continue;
        if (other.count < kind.count * 8) continue;
        final likeness = kind.picture!.likenessMoved(other.picture!);
        if (likeness > best) {
          second = best;
          (same, best) = (other, likeness);
        } else {
          second = max(second, likeness);
        }
      }
      if (best > .45 && best > second + .08) kind.into = same;
    }
  }

  Iterable<_Square> _squaresOf(ChartPart part) sync* {
    final ChartPart(:page, :grid, :place) = part;
    final scale = _side / min(grid.pitchX, grid.pitchY);
    final width = (grid.columns * grid.pitchX * scale).ceil() + 2;
    // A large chart at once would need too much memory.
    final step = max(1, 6000000 ~/ (width * _side));
    for (var first = 0; first < grid.rows; first += step) {
      final rows = min(step, grid.rows - first);
      final top = grid.top + first * grid.pitchY;
      final band = file.draw(
        page.index,
        grid.left,
        top,
        width,
        (rows * grid.pitchY * scale).ceil() + 2,
        scale,
      );
      final w = grid.pitchX * scale, h = grid.pitchY * scale;
      for (var r = 0; r < rows; r++) {
        for (var c = 0; c < grid.columns; c++) {
          // Without the lines around it.
          final piece = band.cut(
            (c * w + w * _edge).round(),
            (r * h + h * _edge).round(),
            (w * (1 - 2 * _edge)).round(),
            (h * (1 - 2 * _edge)).round(),
          );
          final (x, y) = place.of(grid, c + .5, first + r + .5);
          yield _look(
            (x.floor(), y.floor()),
            Area(
              page.index,
              grid.left + c * grid.pitchX,
              top + r * grid.pitchY,
              grid.left + (c + 1) * grid.pitchX,
              top + (r + 1) * grid.pitchY,
              isTurned: place.isTurned,
            ),
            piece,
          );
        }
      }
    }
  }

  static const _edge = .15;

  _Square _look((int, int) cell, Area area, Pixels pixels) {
    final Pixels(:width, :height, :colors) = pixels;
    // The colour behind a symbol is what most of the edge has.
    final edge = <int, int>{};
    void count(int color) {
      final near = color & 0xf0f0f0;
      edge[near] = (edge[near] ?? 0) + 1;
    }

    for (var x = 0; x < width; x++) {
      count(pixels.at(x, 0));
      count(pixels.at(x, height - 1));
    }
    for (var y = 1; y < height - 1; y++) {
      count(pixels.at(0, y));
      count(pixels.at(width - 1, y));
    }
    final most = edge.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    final behind = _average(
      colors.where((c) => _distance(c, most | 0x080808) < 24),
    )!;
    final other = colors.where((c) => _distance(c, behind) > 70).toList();
    final hasSymbol = other.length > colors.length * .06;
    return _Square(
      cell,
      area,
      behind,
      hasSymbol ? _average(other)! : 0,
      hasSymbol ? SymbolPicture.of(pixels, isWhole: true) : null,
    );
  }

  static bool _isSame(_Square a, _Square b) =>
      _distance(a.color, b.color) < 40 &&
      (a.picture == null) == (b.picture == null) &&
      (a.picture == null || a.picture!.likenessMoved(b.picture!) > .5);

  /// Pictures in PDFs are often compressed, so that the same colour is a little
  /// different in each square. Gives the colour that each one is meant to be.
  static Map<int, int> _mainColors(Iterable<_Square> squares) {
    final counts = <int, int>{};
    for (final square in squares) {
      counts[square.color] = (counts[square.color] ?? 0) + 1;
    }
    // Those that have the most others near them are the centres.
    final all = counts.keys.toList();
    final near = <int, int>{};
    for (final color in all) {
      var n = 0;
      for (final other in all) {
        if (_distance(color, other) <= 6) n += counts[other]!;
      }
      near[color] = n;
    }
    all.sort((a, b) => near[b]! - near[a]!);
    final centres = <int>[];
    final result = <int, int>{};
    for (final color in all) {
      final isWhite =
          (color & 0xff) > 236 &&
          (color >> 8 & 0xff) > 236 &&
          (color >> 16) > 236;
      if (isWhite) {
        result[color] = 0xffffff;
        continue;
      }
      int? centre;
      var best = near[color]! < 4 ? 30 : 15;
      for (final other in centres) {
        final distance = _distance(color, other);
        if (distance < best) (centre, best) = (other, distance);
      }
      if (centre == null) centres.add(centre = color);
      result[color] = centre;
    }
    return result;
  }

  static int? _average(Iterable<int> colors) {
    var r = 0, g = 0, b = 0, n = 0;
    for (final color in colors) {
      r += color >> 16;
      g += color >> 8 & 0xff;
      b += color & 0xff;
      n++;
    }
    return n == 0 ? null : r ~/ n << 16 | g ~/ n << 8 | b ~/ n;
  }

  static int _distance(int a, int b) => max(
    ((a >> 16) - (b >> 16)).abs(),
    max(
      ((a >> 8 & 0xff) - (b >> 8 & 0xff)).abs(),
      ((a & 0xff) - (b & 0xff)).abs(),
    ),
  );
}
