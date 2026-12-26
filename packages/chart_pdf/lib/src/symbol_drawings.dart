import 'dart:math';

import 'cells.dart';
import 'pdf_file.dart';
import 'pdf_page.dart';
import 'pictures.dart';
import 'tracing.dart';

/// The outline of each of [looks] for the chart, as clean as possible.
///
/// Backstitch and the symbols next to it run through many squares of the chart.
/// A thread list has no such lines, but often a frame around the symbol. So the
/// symbol is drawn from the list, from several squares, and from what most of
/// these have in common. The drawing that is most like all squares is the one.
///
/// [listed] is where the list shows the same symbol, by the number of the look.
Map<Look, String?> drawSymbols(
  PdfFile file,
  CellMap cells,
  List<Look> looks,
  Map<int, Area> listed,
) {
  final drawable = [
    for (final look in looks)
      if (look.fill == null && look.samples.isNotEmpty) look,
  ];
  final inList = drawAreas(
    file,
    [for (final look in drawable) ?listed[look.id]],
    _size,
    edge: _edge,
  );
  final drawings = {
    for (final look in drawable)
      if (listed[look.id] case final area?) look: _alone(look, inList[area]!),
  };
  final squares = _chooseSquares(cells, [
    for (final look in drawable)
      // A letter in a list is right already, and comparing takes time.
      if (!look.isLetter || (drawings[look]?.isFramed ?? true)) look,
  ]);
  final onChart = drawAreas(
    file,
    squares.values.expand((own) => own),
    _squareSize,
    edge: _around,
  );
  // Without a whole square there is only one from a part stitch.
  final others = {
    for (final look in drawable)
      if (drawings[look] == null && squares[look]!.isEmpty)
        look: look.samples.first,
  };
  final parts = drawAreas(file, others.values, _size, edge: _edge);
  others.forEach((look, area) => drawings[look] = _alone(look, parts[area]!));

  return {
    for (final look in drawable)
      look: () {
        final own = [
          for (final square in squares[look] ?? const <Area>[])
            _cut(onChart[square]!, _placeOf(look)),
        ];
        return _best(
          [?drawings[look], if (own.isNotEmpty) _inSquare(look, _common(own))],
          [for (final pixels in own) _inSquare(look, pixels)],
        );
      }(),
  };
}

SymbolInk _alone(Look look, Pixels pixels) => SymbolInk(
  pixels,
  color: _colorOf(look),
  background: look.background,
  // The area is exactly around a letter, but not always around a shape.
  margin: look.isLetter ? (_size * _edge * .6).round() : 0,
  around: look.isLetter ? Around.nothing : Around.frame,
);

SymbolInk _inSquare(Look look, Pixels pixels) => SymbolInk(
  pixels,
  color: _colorOf(look),
  background: look.background,
  // Only a large letter is near the lines around the square.
  around: look.isLetter && !_isLarge(look) ? Around.nothing : Around.lines,
);

int? _colorOf(Look look) => look.background == look.ink ? null : look.ink;

/// In pixels, for a symbol by itself and for a square of the chart.
const _size = 72, _squareSize = 60;

/// The room around them, compared with their size.
const _edge = .06, _around = .2;

/// How many squares to compare, and how many of them near each other. Lines
/// often run through many squares in a row.
const _wanted = 5, _wantedInTile = 2;

/// The outline of the drawing that is most like [squares]. Of those that are
/// nearly as good, the first of [drawings].
String? _best(List<SymbolInk> drawings, List<SymbolInk> squares) {
  // With so few, a line can be in most of them.
  if (squares.length < 3) return traceSymbol(drawings.first);
  final pictures = [for (final square in squares) ?square.picture];
  double fit(SymbolInk drawing) {
    final picture = drawing.picture;
    if (picture == null || pictures.isEmpty) return 0;
    final values = [for (final other in pictures) picture.likenessMoved(other)]
      ..sort();
    return values[values.length ~/ 2];
  }

  // A square is always like itself.
  var best = drawings.first, most = -1.0;
  for (final (i, drawing) in [...drawings, ...squares].indexed) {
    final value = fit(drawing) - (i < drawings.length ? i * .12 : .18);
    if (value > most) (best, most) = (drawing, value);
  }
  return traceSymbol(best);
}

/// Some whole squares of each of [looks].
Map<Look, List<Area>> _chooseSquares(CellMap cells, List<Look> looks) {
  final byId = {for (final look in looks) look.id: look};
  // Drawing a part of a page takes the longest, so it is good to have many
  // symbols in the same one.
  final byTile = <PictureTile, Map<Look, List<Area>>>{};
  cells.whole.forEach((cell, id) {
    final look = byId[id], square = cells.squares[cell];
    if (look == null || square == null) return;
    final tile = tileOf(square, _squareSize, edge: _around);
    ((byTile[tile] ??= {})[look] ??= []).add(square);
  });
  final result = {for (final look in looks) look: <Area>[]};
  for (final most in [_wantedInTile, _wanted]) {
    int useOf(Map<Look, List<Area>> tile) {
      var use = 0;
      tile.forEach((look, own) {
        use += min(min(most, own.length), _wanted - result[look]!.length);
      });
      return use;
    }

    // What a tile is good for only gets less, so the old value is enough to
    // see that it isn't the best.
    final open = {
      for (final MapEntry(key: tile, value: own) in byTile.entries)
        tile: useOf(own),
    };
    while (true) {
      PictureTile? best;
      var use = 0;
      for (final tile in open.keys.toList()) {
        if (open[tile]! <= use) continue;
        final now = open[tile] = useOf(byTile[tile]!);
        if (now > use) (best, use) = (tile, now);
      }
      if (best == null) break;
      open.remove(best);
      byTile[best]!.forEach((look, own) {
        final have = result[look]!;
        final n = min(min(most, own.length), _wanted - have.length);
        final some = [
          for (var i = 0; i < n; i++) own[(i + .5) * own.length ~/ n],
        ];
        have.addAll(some);
        own.removeWhere(some.contains);
      });
    }
  }
  return result;
}

/// Where the symbol of [look] is in its square, from 0 to 1, if it is only one
/// letter or shape.
(double, double, double, double)? _exactPlace(Look look) {
  if (look.inSquare == null) return null;
  final (symbol, square) = look.inSquare!;
  final Area(:left, :top, :right, :bottom) = square;
  final width = right - left, height = bottom - top;
  final (l, t, r, b) = (
    (symbol.left - left) / width,
    (symbol.top - top) / height,
    (symbol.right - left) / width,
    (symbol.bottom - top) / height,
  );
  return square.isTurned ? (1 - b, l, 1 - t, r) : (l, t, r, b);
}

bool _isLarge(Look look) => switch (_exactPlace(look)) {
  (final l, final t, final r, final b) =>
    min(l, t) < _line || max(r, b) > 1 - _line,
  null => true,
};

/// How far a line at the edge of a square can reach into it.
const _line = .07;

/// What to look at in the squares of [look], from 0 to 1.
(double, double, double, double) _placeOf(Look look) {
  const least = .1;
  final exact = _exactPlace(look);
  if (exact == null) return (least, least, 1 - least, 1 - least);
  final (l, t, r, b) = exact;
  if (look.isLetter) {
    final more = max(r - l, b - t) * _edge * .4;
    return (
      max(_line, l - more),
      max(_line, t - more),
      min(1 - _line, r + more),
      min(1 - _line, b + more),
    );
  }
  // The place of a shape isn't always exact.
  const low = .03;
  return (
    l.clamp(low, least),
    t.clamp(low, least),
    r.clamp(1 - least, 1 - low),
    b.clamp(1 - least, 1 - low),
  );
}

/// The [place] in a square that is drawn with [_around] around it.
Pixels _cut(Pixels pixels, (double, double, double, double) place) {
  final Pixels(:width, :height) = pixels;
  final (left, top, right, bottom) = place;
  int at(double value, int size) =>
      ((value + _around) / (1 + 2 * _around) * size).round().clamp(0, size);
  final x = at(left, width), y = at(top, height);
  return pixels.cut(
    x,
    y,
    max(1, at(right, width) - x),
    max(1, at(bottom, height) - y),
  );
}

/// What most of [pictures] have at each point.
Pixels _common(List<Pixels> pictures) {
  if (pictures.length == 1) return pictures.single;
  // Rounding makes some of them one pixel larger.
  final width = pictures.map((p) => p.width).reduce(min);
  final height = pictures.map((p) => p.height).reduce(min);
  final middle = pictures.length ~/ 2;
  final values = List.filled(pictures.length, 0);
  int common(int x, int y, int shift) {
    for (final (i, picture) in pictures.indexed) {
      values[i] = picture.at(x, y) >> shift & 0xff;
    }
    values.sort();
    // Lines are mostly darker than what they cross. So of two, the lighter one.
    return values[middle];
  }

  return Pixels(width, height, [
    for (var y = 0; y < height; y++)
      for (var x = 0; x < width; x++)
        common(x, y, 16) << 16 | common(x, y, 8) << 8 | common(x, y, 0),
  ]);
}
