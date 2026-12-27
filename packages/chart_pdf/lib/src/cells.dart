import 'dart:math';

import 'package:chart/chart.dart' show Corner;

import 'grid.dart';
import 'pdf_page.dart';
import 'place.dart';
import 'shape_book.dart';

/// A chart on a page, or a part of one.
class ChartPart {
  const ChartPart(this.page, this.grid, this.place);

  final PdfPage page;
  final Grid grid;
  final Place place;
}

/// Something in or between the squares.
class _Sight {
  _Sight(
    this.part,
    this.shape,
    this.scale,
    this.color,
    this.isChar,
    this.isDecoration,
    this.cx,
    this.cy,
    this.width,
    this.height,
    this.area,
    this.square,
  );

  final int part, shape;

  /// How large it is drawn, in squares.
  final double scale;
  final int color;
  final bool isChar;

  /// Can only be a knot, because the symbols of this chart are letters.
  bool isDecoration;

  /// Is only an outline.
  bool isLine = false;

  /// The middle, in squares of the whole chart.
  final double cx, cy;
  final double width, height;
  final Area area;

  /// The square that it is in.
  final Area square;

  /// Could be a knot or a bead.
  bool get isRound => (width - height).abs() < .1 && width > .3;

  int get column => cx.floor();
  int get row => cy.floor();
  double get x => cx - cx.floor();
  double get y => cy - cy.floor();
}

/// A place on a page, in points.
class Area {
  const Area(
    this.page,
    this.left,
    this.top,
    this.right,
    this.bottom, {
    this.isTurned = false,
  });

  /// Counted from 0.
  final int page;
  final double left, top, right, bottom;

  /// What is here lies on its side.
  final bool isTurned;

  double get size => max(right - left, bottom - top);

  Area around(Area other) => Area(
    page,
    min(left, other.left),
    min(top, other.top),
    max(right, other.right),
    max(bottom, other.bottom),
    isTurned: isTurned,
  );
}

/// A French knot or a bead that is drawn as a disc with the symbol of its
/// thread, and with another ring if it is a bead.
class DrawnOrnament {
  const DrawnOrnament(this.disc, this.symbol, this.parts, this.shape);

  final Mark disc;

  /// Where its symbol is.
  final (double left, double top, double right, double bottom) symbol;

  /// Everything that it consists of, each a [Mark] or a [Box].
  final Set<Object> parts;

  /// The same number for the same symbol with the same rings.
  final int shape;

  Area areaOn(int page, {bool isTurned = false}) => Area(
    page,
    symbol.$1,
    symbol.$2,
    symbol.$3,
    symbol.$4,
    isTurned: isTurned,
  );
}

/// The ornaments on [page], if they are drawn like that. Only in a chart with
/// letters, because a drawn symbol can look like this too.
List<DrawnOrnament> ornamentsOn(PdfPage page, ShapeBook shapes) {
  bool isRing(Mark m) {
    if ((m.width - m.height).abs() > m.size * .04) return false;
    final points = shapes.pointsOf(m.shape);
    // The points of its curves are a little outside.
    return points != null &&
        points.length > 8 &&
        points.every((p) {
          final far = sqrt(pow(p.$1 - .5, 2) + pow(p.$2 - .5, 2));
          return far > .46 && far < .62;
        });
  }

  final drawn = [
    for (final m in page.marks)
      if (m.kind != MarkKind.char) m,
  ];
  final result = <DrawnOrnament>[];
  for (var i = 0; i < drawn.length; i++) {
    final disc = drawn[i];
    if (disc.kind != MarkKind.fill || !isRing(disc)) continue;
    bool isIn(double left, double top, double right, double bottom) =>
        left > disc.left &&
        top > disc.top &&
        right < disc.right &&
        bottom < disc.bottom &&
        max(right - left, bottom - top) < disc.size * .75;
    // Everything in it is drawn right after it.
    final rings = <Mark>[], symbol = <Mark>[];
    for (final m in drawn.skip(i + 1)) {
      if (symbol.isEmpty &&
          m.kind == MarkKind.stroke &&
          (m.x - disc.x).abs() < disc.size * .05 &&
          (m.y - disc.y).abs() < disc.size * .05 &&
          m.size < disc.size * 1.05 &&
          isRing(m)) {
        rings.add(m);
      } else if (m.kind == MarkKind.fill &&
          isIn(m.left, m.top, m.right, m.bottom)) {
        symbol.add(m);
      } else {
        break;
      }
    }
    final boxes = [
      for (final b in page.boxes)
        if (isIn(b.left, b.top, b.right, b.bottom)) b,
    ];
    final pieces = [
      for (final m in symbol) (m.left, m.top, m.right, m.bottom),
      for (final b in boxes) (b.left, b.top, b.right, b.bottom),
    ];
    if (pieces.isEmpty) continue;
    // The same pieces can be at other places in another symbol.
    final places = shapes.outline(
      [
        for (final (left, top, right, bottom) in pieces)
          [(left, top), (right, bottom)],
      ],
      disc.left,
      disc.top,
      disc.size,
      isFilled: true,
    );
    final forms = symbol.map((m) => m.shape).join(' ');
    result.add(
      DrawnOrnament(
        disc,
        pieces.reduce(
          (a, b) => (
            min(a.$1, b.$1),
            min(a.$2, b.$2),
            max(a.$3, b.$3),
            max(a.$4, b.$4),
          ),
        ),
        {disc, ...rings, ...symbol, ...boxes},
        shapes.named('ornament ${rings.length} $places $forms'),
      ),
    );
    i += rings.length + symbol.length;
  }
  return result;
}

/// How a square can look: a symbol, or only a colour.
class Look {
  Look(this.id, this.name, this.shapes, this.samples, {this.fill});

  final int id;

  /// The same for the same symbol in another chart of the PDF.
  final String name;

  /// The numbers of the shapes that it consists of.
  final Set<int> shapes;

  /// The shapes that are the whole symbol, if it is drawn in several ways.
  final forms = <int>{};

  /// It is a letter of a font, so its shape is always the same.
  bool isLetter = false;

  /// Where to find it. Those that are quick to draw are first after
  /// [gatherSamples].
  final List<Area> samples;

  /// Some of the squares with it.
  final squares = <Area>[];

  /// A letter that is alone in its square, and that square.
  (Area letter, Area square)? inSquare;

  /// The colour, if there is no symbol.
  final int? fill;

  /// Colours behind it, with how often.
  final backgrounds = <int, int>{};

  /// Colours that it is drawn in, with how often.
  final inks = <int, int>{};

  /// The colour that is most often behind it.
  int get background => fill ?? _mostOf(backgrounds) ?? 0xffffff;

  /// The colour that it is most often drawn in.
  int get ink => _mostOf(inks) ?? 0;

  static int? _mostOf(Map<int, int> colors) => colors.isEmpty
      ? null
      : colors.entries.reduce((a, b) => b.value > a.value ? b : a).key;
}

/// The colour behind a small symbol has the form of the stitch in some charts:
/// a triangle of half the square for ¾, and only its quarter for ¼.
enum CornerFill { triangle, quarter }

/// What is in the squares of one chart.
class CellMap {
  final looks = <Look>[];

  /// The look of each square, by its column and row in the whole chart.
  final whole = <(int, int), int>{};

  /// Smaller symbols in the corners of a square.
  final corners = <(int, int), Map<Corner, int>>{};

  /// How much of its square the colour behind a small symbol fills, for the
  /// corners where that says something.
  final cornerFills = <(int, int, Corner), CornerFill>{};

  /// Squares where the symbol is on a disc, which means a knot.
  final discs = <(int, int)>{};

  /// Squares where the outline of the stitch shows which corners it covers.
  final outlined = <(int, int)>{};

  /// Symbols on the lines, such as French knots.
  final between = <(double x, double y, int look)>[];

  /// Where each square is on a page.
  final squares = <(int, int), Area>{};

  /// The colour of each square.
  final fills = <(int, int), int>{};

  /// Squares that are on two pages, and look different there.
  int conflicts = 0;

  /// Something in a square next to a whole symbol, that nobody reads.
  int ignored = 0;
}

extension on Grid {
  Area squareAt(int page, int column, int row, bool isTurned) => Area(
    page,
    left + column * pitchX,
    top + row * pitchY,
    left + (column + 1) * pitchX,
    top + (row + 1) * pitchY,
    isTurned: isTurned,
  );
}

/// Reads the squares of [parts], which belong to one chart.
CellMap readCells(List<ChartPart> parts, ShapeBook shapes) =>
    _CellReader(parts, shapes).read();

class _CellReader {
  _CellReader(this.parts, this.shapes);

  final List<ChartPart> parts;
  final ShapeBook shapes;
  final result = CellMap();

  /// Knots in the middle of a square that look like those on the lines. They can
  /// be only the edge of one that has a letter too.
  final _rings = <_Sight>[];

  /// Knots and beads that show it by how they are drawn.
  final _ornaments = <_Sight>[];
  final _looks = <String, int>{};
  final _samplesOf = <(int look, int part), int>{};

  CellMap read() {
    final all = <_Sight>[];
    for (final (i, part) in parts.indexed) {
      _fills(part);
      all.addAll(_sights(i, part));
    }
    final isInPieces = _isInPieces(all);
    final (inside, between) = isInPieces ? (all, <_Sight>[]) : _apart(all);
    final small = isInPieces ? <int, double>{} : _smallShapes(inside);

    // The next page can have the same knot again.
    final knots = <(double, double, int)>{};
    for (final sight in between) {
      final x = _tidy(sight.cx), y = _tidy(sight.cy);
      if (knots.add((x, y, sight.shape))) {
        result.between.add((x, y, _lookOf([sight], isKnot: true)));
      }
    }
    for (final sight in _ornaments) {
      final x = _tidy(sight.cx), y = _tidy(sight.cy);
      if (knots.add((x, y, sight.shape))) {
        result.between.add((x, y, _lookOf([sight])));
      }
    }
    final cells = <(int part, int column, int row), List<_Sight>>{};
    for (final sight in inside) {
      (cells[(sight.part, sight.column, sight.row)] ??= []).add(sight);
    }

    final groups = <(int, int, int), (List<_Sight>, String)>{};
    final counts = <String, int>{};
    for (final MapEntry(:key, value: all) in cells.entries) {
      final (_, column, row) = key;
      final outlined = {
        for (final s in all)
          for (final corner in _outlinedCorners(s, (column, row))) corner: s,
      };
      if (outlined.isNotEmpty) {
        result.outlined.add((column, row));
        result.corners.putIfAbsent(
          (column, row),
          () => {
            for (final s in all)
              if (!outlined.containsValue(s))
                Corner.at(left: s.x < .5, top: s.y < .5): _lookOf([s]),
            for (final MapEntry(key: corner, value: s) in outlined.entries)
              corner: _lookOf([s]),
          },
        );
        continue;
      }
      final large = [
        for (final s in _unique(all))
          if (!_isSmall(s, small)) s,
      ];
      if (large.isEmpty) {
        final corners = <Corner, int>{};
        for (final s in all) {
          corners[Corner.at(left: s.x < .5, top: s.y < .5)] = _lookOf([s]);
        }
        final before = result.corners[(column, row)];
        if (before != null && '$before' != '$corners') result.conflicts++;
        if (before == null) {
          result.corners[(column, row)] = corners;
          for (final s in all) {
            final fill = _cornerFill(s);
            if (fill != null) {
              result.cornerFills[(
                    column,
                    row,
                    Corner.at(left: s.x < .5, top: s.y < .5),
                  )] =
                  fill;
            }
          }
        }
        continue;
      }
      if (large.length < all.length) {
        for (final s in all) {
          if (!_isSmall(s, small)) continue;
          // A knot on top of the stitch, if there are such knots elsewhere.
          if (knots.any((k) => k.$3 == s.shape)) {
            result.between.add((
              _tidy(s.cx),
              _tidy(s.cy),
              _lookOf([s], isKnot: true),
            ));
          } else {
            result.ignored++;
          }
        }
      }
      final name = _nameOf(large);
      groups[key] = (large, name);
      counts[name] = (counts[name] ?? 0) + 1;
    }

    // Something small that is only sometimes in the square isn't a part of the
    // symbol, such as the end of a line.
    final common = {
      for (final MapEntry(:key, :value) in counts.entries)
        if (!key.contains('+') || value >= 4) key,
    };
    for (final MapEntry(key: (_, column, row), value: (group, name))
        in groups.entries) {
      var sights = group;
      if (!common.contains(name) && group.length > 1) {
        final byCount = [
          for (final sight in group) (counts[_nameOf([sight])] ?? 0, sight),
        ]..sort((a, b) => b.$1 - a.$1);
        if (byCount.first.$1 >= 4) {
          sights = [byCount.first.$2];
          for (final (_, s) in byCount.skip(1)) {
            if (knots.any((k) => k.$3 == s.shape)) {
              result.between.add((
                _tidy(s.cx),
                _tidy(s.cy),
                _lookOf([s], isKnot: true),
              ));
            } else {
              result.ignored++;
            }
          }
        }
      }
      final look = _lookOf(sights);
      final before = result.whole[(column, row)];
      if (before != null) {
        if (before != look) result.conflicts++;
        continue;
      }
      result.whole[(column, row)] = look;
      result.squares[(column, row)] = sights.first.square;
      if (sights.length == 1) {
        result.looks[look].inSquare ??= (
          sights.first.area,
          sights.first.square,
        );
      }
    }

    for (final s in _rings) {
      result.between.add((
        _tidy(s.cx),
        _tidy(s.cy),
        _lookOf([s], isKnot: true),
      ));
    }
    _knotsOnDiscs(cells);
    _colorsOnly();
    for (final MapEntry(:key, :value) in result.whole.entries) {
      final fill = result.fills[key] ?? 0xffffff;
      final backgrounds = result.looks[value].backgrounds;
      backgrounds[fill] = (backgrounds[fill] ?? 0) + 1;
    }
    return result;
  }

  /// The nearest half square, or else the nearest tenth.
  static double _tidy(double v) {
    final half = (v * 2).roundToDouble() / 2;
    return (v - half).abs() < .1 ? half : (v * 10).roundToDouble() / 10;
  }

  /// Drawn shapes by the square that their middle is in, for each part.
  late final List<Map<(int, int), List<Mark>>> _filled = [
    for (final ChartPart(:page, :grid) in parts)
      () {
        final result = <(int, int), List<Mark>>{};
        for (final m in page.marks) {
          if (m.kind != MarkKind.fill) continue;
          final w = m.width / grid.pitchX, h = m.height / grid.pitchY;
          if (w < .35 || h < .35 || w > 1.1 || h > 1.1) continue;
          final key = (grid.columnAt(m.x).floor(), grid.rowAt(m.y).floor());
          (result[key] ??= []).add(m);
        }
        return result;
      }(),
  ];

  /// Closed lines that aren't larger than a square, by the square that they are
  /// in, for each part.
  late final List<Map<(int, int), List<List<Stroke>>>> _outlines = [
    for (final ChartPart(:page, :grid) in parts)
      () {
        final paths = <int, List<Stroke>>{};
        for (final s in page.strokes) {
          if (s.path >= 0) (paths[s.path] ??= []).add(s);
        }
        final result = <(int, int), List<List<Stroke>>>{};
        for (final path in paths.values) {
          if (path.length < 3) continue;
          final Stroke(x1: x, y1: y) = path.first;
          if ((path.last.x2 - x).abs() > .1 || (path.last.y2 - y).abs() > .1) {
            continue;
          }
          final left = path.map((s) => s.x1).reduce(min);
          final top = path.map((s) => s.y1).reduce(min);
          final w = path.map((s) => s.x1).reduce(max) - left;
          final h = path.map((s) => s.y1).reduce(max) - top;
          if (max(w, h) > grid.pitch * 1.05) continue;
          if (min(w, h) < grid.pitch * .4) continue;
          final key = (
            grid.columnAt(left + w / 2).floor(),
            grid.rowAt(top + h / 2).floor(),
          );
          (result[key] ??= []).add(path);
        }
        return result;
      }(),
  ];

  /// The corners inside the line around a symbol, if it isn't around the whole
  /// square.
  Set<Corner> _outlinedCorners(_Sight s, (int, int) cell) {
    final grid = parts[s.part].grid;
    final x = (s.area.left + s.area.right) / 2;
    final y = (s.area.top + s.area.bottom) / 2;
    final column = grid.columnAt(x).floor(), row = grid.rowAt(y).floor();
    for (final path
        in _outlines[s.part][(column, row)] ?? const <List<Stroke>>[]) {
      if (!_isInside(path, x, y)) continue;
      final left = path.map((s) => s.x1).reduce(min);
      final top = path.map((s) => s.y1).reduce(min);
      final w = path.map((s) => s.x1).reduce(max) - left;
      final h = path.map((s) => s.y1).reduce(max) - top;
      // The symbol itself can have an outline.
      if ((w - s.area.right + s.area.left).abs() < grid.pitch * .05 &&
          (h - s.area.bottom + s.area.top).abs() < grid.pitch * .05) {
        continue;
      }
      if (max(w, h) < grid.pitch * .62) {
        final corner = Corner.at(
          left: grid.columnAt(left + w / 2) - column < .5,
          top: grid.rowAt(top + h / 2) - row < .5,
        );
        result.cornerFills[(cell.$1, cell.$2, corner)] = CornerFill.quarter;
        return {corner};
      }
      if (min(w, h) < grid.pitch * .8) continue;
      final corners = {
        for (final corner in Corner.values)
          // Both sides of the corner, because a triangle has only one of them
          // at its sharp corners.
          if ([(.04, .12), (.12, .04)].every(
            (p) => _isInside(
              path,
              left + (corner.isLeft ? p.$1 : 1 - p.$1) * w,
              top + (corner.isTop ? p.$2 : 1 - p.$2) * h,
            ),
          ))
            corner,
      };
      if (corners.isEmpty || corners.length == 4) continue;
      // A triangle of half the square has only one whole corner.
      if (corners.length == 1) {
        result.cornerFills[(cell.$1, cell.$2, corners.single)] =
            CornerFill.triangle;
      }
      return corners;
    }
    return const {};
  }

  static bool _isInside(List<Stroke> path, double x, double y) {
    var isInside = false;
    for (final Stroke(:x1, :y1, :x2, :y2) in path) {
      if (y1 > y != y2 > y && x < x1 + (x2 - x1) * (y - y1) / (y2 - y1)) {
        isInside = !isInside;
      }
    }
    return isInside;
  }

  CornerFill? _cornerFill(_Sight s) {
    final grid = parts[s.part].grid;
    final x = (s.area.left + s.area.right) / 2;
    final y = (s.area.top + s.area.bottom) / 2;
    final key = (grid.columnAt(x).floor(), grid.rowAt(y).floor());
    CornerFill? result;
    for (final m in _filled[s.part][key] ?? const <Mark>[]) {
      if (m.shape == s.shape || m.color == s.color) continue;
      if (x < m.left || x > m.right || y < m.top || y > m.bottom) continue;
      final size = max(m.width / grid.pitchX, m.height / grid.pitchY);
      if (size < .62) return CornerFill.quarter;
      if (size > .8) result = CornerFill.triangle;
    }
    return result;
  }

  /// A symbol on a disc instead of a square is a knot, if most symbols of the
  /// chart are on a square.
  void _knotsOnDiscs(Map<(int, int, int), List<_Sight>> cells) {
    final found = <(int, int), Mark>{};
    for (final MapEntry(key: (_, column, row), value: all) in cells.entries) {
      final s = all.first;
      if (!result.whole.containsKey((column, row))) continue;
      final grid = parts[s.part].grid;
      final key = (
        grid.columnAt((s.area.left + s.area.right) / 2).floor(),
        grid.rowAt((s.area.top + s.area.bottom) / 2).floor(),
      );
      for (final m in _filled[s.part][key] ?? const <Mark>[]) {
        final w = m.width / grid.pitchX, h = m.height / grid.pitchY;
        if (all.any((s) => s.shape == m.shape) || (w - h).abs() > .1) continue;
        // In a square with a colour it would be on top of a stitch.
        if (m.color == 0xffffff || result.fills[(column, row)] != 0xffffff) {
          continue;
        }
        if (w < .7 || (grid.columnAt(m.x) % 1 - .5).abs() > .1) continue;
        found[(column, row)] = m;
      }
    }
    if (found.length * 3 > result.whole.length) return;
    result.discs.addAll(found.keys);
  }

  /// The colours behind the symbols.
  void _fills(ChartPart part) {
    final ChartPart(:page, :grid, :place) = part;
    // The colour at four points of each square, because some programs paint in
    // strips of half a square.
    final wide = grid.columns * 2;
    final points = List<int?>.filled(wide * grid.rows * 2, null);
    for (final box in page.boxes) {
      final columns = box.width / grid.pitchX, rows = box.height / grid.pitchY;
      if (columns < .4 || rows < .4) continue;
      // The paper.
      if (columns * rows > max(60, grid.count * .5)) continue;
      final left = grid.columnAt(box.left) * 2, top = grid.rowAt(box.top) * 2;
      final right = min(left + columns * 2, wide.toDouble());
      final bottom = min(top + rows * 2, grid.rows * 2.0);
      for (var y = max(0, (top - .4).ceil()); y + .4 < bottom; y++) {
        for (var x = max(0, (left - .4).ceil()); x + .4 < right; x++) {
          points[y * wide + x] = box.color;
        }
      }
    }
    int? fillOf(int c, int r) {
      final at = r * 2 * wide + c * 2;
      final color = points[at];
      return color == points[at + 1] &&
              color == points[at + wide] &&
              color == points[at + wide + 1]
          ? color
          : null;
    }

    for (var c = 0; c < grid.columns; c++) {
      for (var r = 0; r < grid.rows; r++) {
        final (x, y) = place.of(grid, c + .5, r + .5);
        final cell = (x.floor(), y.floor());
        final fill = fillOf(c, r) ?? 0xffffff;
        // Pages often repeat some squares of the page before, in grey. Empty
        // squares aren't white there, and the others are lighter.
        final before = result.fills[cell];
        if (before == null) {
          result.fills[cell] = fill;
        } else if (before != fill) {
          if (before == 0xffffff || fill == 0xffffff) {
            result.fills[cell] = 0xffffff;
          } else if (_vividness(fill) > _vividness(before)) {
            result.fills[cell] = fill;
          }
        }
      }
    }
  }

  List<DrawnOrnament> _ornamentsOf(ChartPart part) => [
    for (final o in ornamentsOn(part.page, shapes))
      if (part.grid.has(o.disc.x, o.disc.y) &&
          o.disc.size < part.grid.pitch * 1.1)
        o,
  ];

  static bool _isLetters(List<_Sight> sights) =>
      sights.every((s) => s.isChar || s.isDecoration);

  /// Whether the symbols are letters. A page can also have only knots.
  late final bool _hasLetters = parts.any((part) {
    final sights = _sightsBut(0, part, {
      for (final o in _ornamentsOf(part)) ...o.parts,
    });
    return sights.any((s) => s.isChar) && _isLetters(sights);
  });

  List<_Sight> _sights(int index, ChartPart part) {
    final ChartPart(:page, :grid, :place) = part;
    final ornaments = _ornamentsOf(part);
    if (ornaments.isNotEmpty) {
      final others = _sightsBut(index, part, {
        for (final o in ornaments) ...o.parts,
      });
      // Where the symbols are drawn too, a disc can be a part of one.
      if (_isLetters(others) || _hasLetters) {
        for (final DrawnOrnament(:disc, :shape, :areaOn) in ornaments) {
          final (cx, cy) = place.of(
            grid,
            grid.columnAt(disc.x),
            grid.rowAt(disc.y),
          );
          final area = areaOn(page.index, isTurned: place.isTurned);
          _ornaments.add(
            _Sight(
              index,
              shape,
              disc.size / grid.pitch,
              disc.color,
              false,
              false,
              cx,
              cy,
              disc.width / grid.pitchX,
              disc.height / grid.pitchY,
              area,
              area,
            ),
          );
        }
        return others;
      }
    }
    return _sightsBut(index, part, const {});
  }

  /// Everything that could be a symbol, without [known].
  List<_Sight> _sightsBut(int index, ChartPart part, Set<Object> known) {
    final ChartPart(:page, :grid, :place) = part;
    final found = <_Sight>[];
    void add(
      int shape,
      double size,
      int color,
      double left,
      double top,
      double right,
      double bottom, {
      bool isChar = false,
    }) {
      final c = grid.columnAt((left + right) / 2);
      final r = grid.rowAt((top + bottom) / 2);
      if (c < 0 || r < 0 || c >= grid.columns || r >= grid.rows) return;
      final (cx, cy) = place.of(grid, c, r);
      final w = (right - left) / grid.pitchX, h = (bottom - top) / grid.pitchY;
      found.add(
        _Sight(
          index,
          shape,
          size / grid.pitch,
          color,
          isChar,
          false,
          cx,
          cy,
          place.isTurned ? h : w,
          place.isTurned ? w : h,
          Area(page.index, left, top, right, bottom, isTurned: place.isTurned),
          grid.squareAt(page.index, c.floor(), r.floor(), place.isTurned),
        ),
      );
    }

    final pitch = grid.pitch;
    final strokes = <int, List<Stroke>>{};
    for (final s in page.strokes) {
      (strokes[s.path] ??= []).add(s);
    }
    for (final m in page.marks) {
      final size = max(m.width, m.height) / pitch;
      if (size > 1.3 || known.contains(m)) continue;
      switch (m.kind) {
        case MarkKind.char:
          break;
        case MarkKind.picture:
          if (size < .2) continue;
        case MarkKind.fill:
          // A larger one is the colour behind a part stitch.
          if (size < .12 || size > .86) continue;
        case MarkKind.stroke:
          continue;
      }
      add(
        m.shape,
        m.size,
        m.color,
        m.left,
        m.top,
        m.right,
        m.bottom,
        isChar: m.kind == MarkKind.char,
      );
    }
    for (final b in page.boxes) {
      final w = b.width / pitch, h = b.height / pitch;
      if (max(w, h) > .8 || max(w, h) < .12 || min(w, h) < .06) continue;
      if (known.contains(b)) continue;
      final aspect = (w / h * 5).round();
      final shape = shapes.named('box $aspect');
      add(
        shape,
        max(b.width, b.height),
        b.color,
        b.left,
        b.top,
        b.right,
        b.bottom,
      );
    }
    // Symbols that are drawn with a pen. Lines from corner to corner, or to
    // the middle of a side, are stitches.
    for (final m in page.marks) {
      if (m.kind != MarkKind.stroke || known.contains(m)) continue;
      final size = max(m.width, m.height) / pitch;
      if (size > .95 || size < .12) continue;
      // A piece of the grid.
      bool isOnGrid(double at) => (at - at.roundToDouble()).abs() < .1;
      if (m.height < pitch * .06 && isOnGrid(grid.rowAt(m.y)) ||
          m.width < pitch * .06 && isOnGrid(grid.columnAt(m.x))) {
        continue;
      }
      final pieces = strokes[m.path];
      if (pieces != null &&
          pieces.every(
            (s) => _isOnLines(grid, s.x1, s.y1) && _isOnLines(grid, s.x2, s.y2),
          )) {
        continue;
      }
      final before = found.length;
      add(m.shape, m.size, m.color, m.left, m.top, m.right, m.bottom);
      if (found.length > before) found.last.isLine = true;
    }
    // Charts with letters or pictures don't draw other symbols, so the rest is
    // decoration.
    final cells = <(int, int), int>{};
    for (final s in found) {
      final kind = s.isChar ? 1 : 2;
      cells[(s.column, s.row)] = (cells[(s.column, s.row)] ?? 0) | kind;
    }
    final withChar = cells.values.where((kind) => kind & 1 != 0).length;
    if (withChar * 10 > cells.length * 7) {
      return [
        for (final s in found)
          if (s.isChar || s.isRound) s..isDecoration = !s.isChar,
      ];
    }
    return found;
  }

  /// How far a colour is from white.
  static int _vividness(int color) =>
      765 - (color >> 16) - (color >> 8 & 0xff) - (color & 0xff);

  static bool _isOnLines(Grid grid, double x, double y) {
    bool isHalf(double v) => (v * 2 - (v * 2).roundToDouble()).abs() < .12;
    return isHalf(grid.columnAt(x)) && isHalf(grid.rowAt(y));
  }

  /// Whether most symbols are drawn as several shapes. The size and the place
  /// of a piece say nothing then.
  static bool _isInPieces(List<_Sight> sights) {
    final cells = <(int, int, int), List<_Sight>>{};
    for (final s in sights) {
      (cells[(s.part, s.column, s.row)] ??= []).add(s);
    }
    bool isInPieces(List<_Sight> all) =>
        !all.any((s) => s.isChar) &&
        _unique(all).where((s) => max(s.width, s.height) < .8).length > 1;
    return cells.length > 20 &&
        cells.values.where(isInPieces).length * 10 > cells.length * 3;
  }

  /// Tells symbols in the squares from those on the lines, such as knots.
  (List<_Sight> inside, List<_Sight> between) _apart(List<_Sight> sights) {
    // A symbol is always at the same place in its square, more or less in the
    // middle. The same symbol anywhere else is a knot.
    final places = <(int, int), Map<(int, int), int>>{};
    (int, int) kindOf(_Sight s) => (s.shape, (s.scale * 12).round());
    (int, int) placeOf(_Sight s) => ((s.x * 8).floor(), (s.y * 8).floor());
    for (final s in sights) {
      final at = places[kindOf(s)] ??= {};
      at[placeOf(s)] = (at[placeOf(s)] ?? 0) + 1;
    }
    bool isInside(_Sight s) => s.x > .14 && s.x < .86 && s.y > .14 && s.y < .86;
    final homes = <(int, int), (double, double)?>{};
    for (final MapEntry(:key, :value) in places.entries) {
      final total = value.values.reduce((a, b) => a + b);
      final (x, y) = value.entries
          .reduce((a, b) => b.value > a.value ? b : a)
          .key;
      final near = value.entries
          .where((e) => (e.key.$1 - x).abs() <= 1 && (e.key.$2 - y).abs() <= 1)
          .fold(0, (sum, e) => sum + e.value);
      homes[key] = near * 2 > total ? ((x + .5) / 8, (y + .5) / 8) : null;
    }
    final inside = <_Sight>[], between = <_Sight>[], open = <_Sight>[];
    for (final s in sights) {
      final home = homes[kindOf(s)];
      final isAtHome =
          home != null &&
          home.$1 > .15 &&
          home.$1 < .85 &&
          home.$2 > .15 &&
          home.$2 < .85 &&
          (home.$1 - s.x).abs() < .25 &&
          (home.$2 - s.y).abs() < .25;
      // Small symbols of part stitches are in any corner.
      if (isAtHome || isInside(s)) {
        (s.isDecoration ? open : inside).add(s);
      } else {
        between.add(s);
      }
    }
    // Something round alone in a square is a knot if there are more of them on
    // the lines. Otherwise at least say that it is there.
    final taken = {for (final s in inside) (s.column, s.row)};
    final knots = {for (final s in between) kindOf(s)};
    for (final s in open) {
      if (knots.contains(kindOf(s))) {
        _rings.add(s);
      } else if (!s.isLine && taken.add((s.column, s.row))) {
        result.ignored++;
      }
    }
    return (inside, between);
  }

  /// For each font and each drawn shape, the size below which it is a symbol of
  /// a part stitch.
  Map<int, double> _smallShapes(List<_Sight> sights) {
    // All letters of a chart have the same size, except in part stitches.
    final sizes = <int, int>{};
    final largest = <int, double>{};
    for (final s in sights) {
      if (s.isChar) {
        final key = (s.scale * 20).round();
        sizes[key] = (sizes[key] ?? 0) + 1;
      } else {
        largest[s.shape] = max(largest[s.shape] ?? 0, s.scale);
      }
    }
    if (sizes.isNotEmpty) {
      final total = sizes.values.reduce((a, b) => a + b);
      final common = [
        for (final MapEntry(:key, :value) in sizes.entries)
          if (value > total * .02 || value > 40) key,
      ];
      largest[-1] = common.isEmpty ? 0 : common.reduce(max) / 20;
    }
    return largest;
  }

  /// In the middle of its square it isn't one of a part stitch.
  static bool _isSmall(_Sight s, Map<int, double> largest) =>
      (s.x - .5).abs() > .08 &&
      (s.y - .5).abs() > .08 &&
      s.scale < (largest[s.isChar ? -1 : s.shape] ?? 0) * .75;

  /// Without what is there twice, such as a shape and its outline.
  static List<_Sight> _unique(List<_Sight> all) {
    if (all.length == 1) return all;
    final result = <_Sight>[];
    for (final s in all) {
      final isThere = result.any(
        (o) =>
            (o.cx - s.cx).abs() < .06 &&
            (o.cy - s.cy).abs() < .06 &&
            (o.width - s.width).abs() < .08 &&
            (o.height - s.height).abs() < .08,
      );
      if (!isThere) result.add(s);
    }
    return result;
  }

  static String _nameOf(List<_Sight> sights) {
    if (sights.length == 1) return '${sights.single.shape}';
    return (sights
            .map((s) => '${s.shape}@${(s.x * 5).round()},${(s.y * 5).round()}')
            .toList()
          ..sort())
        .join('+');
  }

  int _lookOf(List<_Sight> sights, {bool isKnot = false}) {
    var area = sights.first.area;
    for (final s in sights.skip(1)) {
      area = area.around(s.area);
    }
    // Knots are often only dots in several colours.
    final name = isKnot && !sights.first.isChar
        ? '${_nameOf(sights)} in ${sights.first.color}'
        : _nameOf(sights);
    final id = _looks.putIfAbsent(name, () {
      result.looks.add(
        Look(result.looks.length, name, {for (final s in sights) s.shape}, []),
      );
      return result.looks.length - 1;
    });
    final look = result.looks[id];
    look.isLetter = sights.length == 1 && sights.first.isChar;
    if (sights.length == 1) look.forms.add(sights.first.shape);
    // Some of each page, to have a choice of which to draw.
    final here = _samplesOf.update(
      (id, sights.first.part),
      (n) => n + 1,
      ifAbsent: () => 1,
    );
    if (here <= 3 && look.samples.length < 60) {
      look.samples.add(area);
      look.squares.add(sights.first.square);
    }
    final ink = sights.first.color;
    look.inks[ink] = (look.inks[ink] ?? 0) + 1;
    return id;
  }

  /// Squares with a colour but no symbol.
  void _colorsOnly() {
    final ids = <int, int>{};
    final counts = <int, int>{};
    for (final color in result.fills.values) {
      counts[color] = (counts[color] ?? 0) + 1;
    }
    for (final MapEntry(key: cell, value: color) in result.fills.entries) {
      if (result.whole.containsKey(cell) || result.corners.containsKey(cell)) {
        continue;
      }
      if (color == 0xffffff) continue;
      final id = ids[color] ??= () {
        result.looks.add(
          Look(result.looks.length, 'color $color', const {}, [], fill: color),
        );
        return result.looks.length - 1;
      }();
      result.whole[cell] = id;
    }
  }
}
