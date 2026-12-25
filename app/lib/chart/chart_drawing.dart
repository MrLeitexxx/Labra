import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:chart/chart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import 'chart_look.dart';
import 'stitch_colors.dart';
import 'symbol_shapes.dart';

/// Draws a chart fast enough to move it smoothly, also with a million squares.
/// One unit of the canvas is one square.
///
/// - The squares are pictures with one pixel each. They are made in the
///   background, and this calls its listeners when one is ready to be drawn.
/// - Symbols and part stitches are recorded in blocks, and only near enough to
///   be read.
/// - Far away, lines and ornaments are pictures too, since there can be
///   thousands of them.
/// - Far away, highlighted stitches get markers that never become too small
///   to see.
class ChartDrawing extends ChangeNotifier {
  ChartDrawing(this.marks, ChartLook look)
    : _look = look,
      _colors = StitchColors(marks.chart, look),
      _symbols = [
        for (final svg in symbolsOf(marks.chart))
          readSymbol(svg) ?? (Path()..addRect(const Rect.fromLTWH(3, 3, 4, 4))),
      ];

  final Marks marks;
  Chart get chart => marks.chart;

  ChartLook get look => _look;
  ChartLook _look;
  set look(ChartLook look) {
    if (identical(look, _look)) return;
    _look = look;
    _colors = StitchColors(chart, look);
    _clearPictures();
  }

  StitchColors get colors => _colors;
  StitchColors _colors;

  /// The outline of the symbol of each colour, in a square of 10 by 10.
  List<Path> get symbols => _symbols;
  final List<Path> _symbols;

  /// Logical pixels for each square at which symbols can be read.
  static const readableScale = 9.0;

  /// The smallest marker for a highlighted stitch.
  static const _markerSize = 4.0;

  /// From here on, lines have an edge, and are drawn anew for each frame.
  static const _nearScale = 4.0;

  static const _tileSide = 256;
  final _tiles = <int, _Tile>{};

  /// Changes when the tiles have to be made again.
  int _version = 0;
  bool _isDisposed = false;

  /// The sizes of symbols that are prepared, in real pixels. Larger ones are
  /// so few on screen that they are drawn as outlines.
  static const _sheetSizes = [12, 16, 24, 32, 48, 64, 96];
  final _sheets = <int, SymbolSheet>{};

  /// How long preparing blocks may take in each frame, in microseconds.
  static const _patience = 5000;

  /// By sheet size, and the number of the block. The last used are at the end.
  final _blocks = <(int, int), _Block>{};

  /// Changes if there was no time to prepare everything on screen. The next
  /// frame can go on.
  final hasMore = ValueNotifier(0);

  /// By the squares on each side, and the number of the picture. The last used
  /// are at the end.
  final _farDetails = <(int, int), Image>{};

  /// Divided by what is done when the chart opens. This must be made again
  /// once stitches can be marked.
  late final List<_LineTile> _lines = _groupLines();
  late final Map<int, List<int>> _ornaments = _groupOrnaments();

  /// By the size of the groups that share a marker.
  final _markers = <int, Float32List>{};

  /// Call this when the app comes back to the screen, since the graphics chip
  /// may have forgotten its pictures.
  void refresh() {
    _clearAll();
    notifyListeners();
  }

  void _clearAll() {
    _clearPictures();
    for (final tile in _tiles.values) {
      tile.image?.dispose();
    }
    _tiles.clear();
    for (final block in _blocks.values) {
      block.picture.dispose();
    }
    _blocks.clear();
    for (final sheet in _sheets.values) {
      sheet.dispose();
    }
    _sheets.clear();
  }

  void _clearPictures() {
    // The old tiles and blocks stay on screen until the new ones are ready.
    _version++;
    for (final image in _farDetails.values) {
      image.dispose();
    }
    _farDetails.clear();
    _markers.clear();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _clearAll();
    hasMore.dispose();
    super.dispose();
  }

  /// Draws what is in [visible]. A square is [scale] logical pixels wide, each
  /// of which has [pixelRatio] real ones. Without [details], it's only an
  /// overview.
  void paint(
    Canvas canvas,
    Rect visible,
    double scale, {
    required double pixelRatio,
    bool details = true,
  }) {
    final whole =
        Offset.zero & Size(chart.width.toDouble(), chart.height.toDouble());
    canvas.drawRect(
      whole,
      Paint()
        ..isAntiAlias = false
        ..color = Color(_colors.paper),
    );
    final part = visible.intersect(whole);
    if (part.isEmpty) return;
    if (_look.layers.hasCrosses) {
      _paintSquares(canvas, part, scale * pixelRatio);
      if (details && scale >= readableScale) {
        _paintBlocks(canvas, part, scale * pixelRatio);
      }
    }
    if (details) _paintGrid(canvas, part, scale);
    if (details && scale < _nearScale) {
      _paintFarDetails(canvas, part, scale, pixelRatio);
    } else if (details) {
      _paintDetails(canvas, part, scale);
    } else if (_look.layers.hasLines) {
      // Knots and beads would hide the chart if they were large enough to see.
      _paintLines(canvas, part, scale, thinnest: 0.8);
    }
    if (_look.isHighlighting && scale < _markerSize) {
      _paintMarkers(canvas, scale);
    }
  }

  // Squares ------------------------------------------------------------------

  void _paintSquares(Canvas canvas, Rect part, double pixels) {
    final paint = Paint()
      ..isAntiAlias = false
      ..filterQuality = pixels < 1
          ? FilterQuality.medium
          : pixels < 3
          ? FilterQuality.low
          : FilterQuality.none;
    _eachTile(part, _tileSide, (x, y, number) {
      final image = _imageOf(x, y, number);
      if (image == null) return;
      final size = Size(image.width.toDouble(), image.height.toDouble());
      canvas.drawImageRect(
        image,
        Offset.zero & size,
        Offset(x * _tileSide.toDouble(), y * _tileSide.toDouble()) & size,
        paint,
      );
    });
  }

  void _eachTile(
    Rect part,
    int side,
    void Function(int x, int y, int number) draw,
  ) {
    final columns = (chart.width / side).ceil();
    final rows = (chart.height / side).ceil();
    final right = min(columns, (part.right / side).ceil());
    final bottom = min(rows, (part.bottom / side).ceil());
    for (var y = part.top ~/ side; y < bottom; y++) {
      for (var x = part.left ~/ side; x < right; x++) {
        draw(x, y, y * columns + x);
      }
    }
  }

  /// What there is to show of a tile now, which may be nothing or an old
  /// picture.
  Image? _imageOf(int x, int y, int number) {
    final tile = _tiles[number] ??= _Tile();
    if (tile.version == _version || tile.isBusy) return tile.image;
    final version = _version;
    tile.isBusy = true;
    _makeTile(x, y, (image) {
      tile.isBusy = false;
      if (_isDisposed || _tiles[number] != tile) return image.dispose();
      tile.image?.dispose();
      tile
        ..image = image
        ..version = version;
      notifyListeners();
    });
    return tile.image;
  }

  void _makeTile(int tileX, int tileY, void Function(Image image) onReady) {
    final left = tileX * _tileSide, top = tileY * _tileSide;
    final width = min(_tileSide, chart.width - left);
    final height = min(_tileSide, chart.height - top);
    // Pictures want red first, and these numbers have it last.
    int swap(int argb) =>
        argb & 0xff00ff00 | argb >> 16 & 0xff | (argb & 0xff) << 16;
    final fill = Uint32List.fromList([for (final c in _colors.fill) swap(c)]);
    fill[0] = fill[1] = 0;
    final pixels = Uint32List(width * height);
    var at = 0;
    for (var y = top; y < top + height; y++) {
      var number = y * chart.width + left;
      for (var x = 0; x < width; x++, number++) {
        final color = chart.full[number];
        if (color != 0) {
          pixels[at] = fill[2 * color + (marks.isDone(number) ? 1 : 0)];
        }
        at++;
      }
      if (!_look.showParts) continue;
      final row = y * chart.width;
      final last = chart.firstPartFrom(row + left + width);
      for (var i = chart.firstPartFrom(row + left); i < last; i++) {
        final x = chart.partCells[i] - row - left;
        final place = (y - top) * width + x;
        final part = _colors.fill[_placeOf(chart.firstPart + i)];
        if (part == 0) continue;
        final share = switch (chart.parts[i].kind) {
          PartKind.quarter => 0.3,
          PartKind.petite => 0.25,
          PartKind.half || PartKind.threeQuarter => 0.5,
        };
        final below = pixels[place] == 0 ? _colors.paper : swap(pixels[place]);
        pixels[place] = swap(mix(below, part, share));
      }
    }
    // The faster way, without waiting, doesn't work on older devices.
    decodeImageFromPixels(
      pixels.buffer.asUint8List(),
      width,
      height,
      PixelFormat.rgba8888,
      onReady,
    );
  }

  int _placeOf(int number) =>
      StitchColors.placeOf(chart.colorOf(number), done: marks.isDone(number));

  // Symbols and part stitches ------------------------------------------------

  void _paintBlocks(Canvas canvas, Rect part, double pixels) {
    final size = _sheetSizes.where((size) => size >= pixels).firstOrNull;
    final side = size == null ? 8 : 32;
    var visible = 0;
    var isLate = false;
    final clock = Stopwatch()..start();
    _eachTile(part, side, (x, y, number) {
      visible++;
      final key = (size ?? 0, number);
      var block = _blocks.remove(key);
      if (block?.version != _version) {
        if (clock.elapsedMicroseconds < _patience) {
          block?.picture.dispose();
          block = _Block(_recordBlock(x, y, side, size), _version);
        } else {
          isLate = true;
          // Symbols of nearly the right size are better than none.
          if (block == null && size != null) {
            final others = [
              for (final other in _sheetSizes) ?_blocks[(other, number)],
            ];
            if (others.isNotEmpty) canvas.drawPicture(others.last.picture);
          }
        }
      }
      if (block == null) return;
      _blocks[key] = block;
      canvas.drawPicture(block.picture);
    });
    while (_blocks.length > max(200, 3 * visible)) {
      _blocks.remove(_blocks.keys.first)!.picture.dispose();
    }
    if (isLate) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (!_isDisposed) hasMore.value++;
      });
    }
  }

  Picture _recordBlock(int blockX, int blockY, int side, int? sheetSize) {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final sheet = sheetSize == null
        ? null
        : _sheets[sheetSize] ??= SymbolSheet(_symbols, sheetSize);
    final batch = sheet == null ? null : SymbolBatch(sheet);
    void symbol(int color, double x, double y, double size, int ink) {
      if (ink >> 24 == 0) return;
      if (batch != null) return batch.addSymbol(color - 1, x, y, size, ink);
      canvas
        ..save()
        ..translate(x - size / 2, y - size / 2)
        ..scale(size / 10)
        ..drawPath(_symbols[color - 1], Paint()..color = Color(ink))
        ..restore();
    }

    final left = blockX * side, right = min(left + side, chart.width);
    final bottom = min((blockY + 1) * side, chart.height);
    for (var y = blockY * side; y < bottom; y++) {
      final row = y * chart.width;
      if (_look.showParts) {
        _drawParts(canvas, batch, symbol, row, left, right, y);
      }
      for (var x = left; x < right; x++) {
        final color = chart.full[row + x];
        if (color == 0) continue;
        final done = marks.isDone(row + x);
        final ink = _colors.ink[StitchColors.placeOf(color, done: done)];
        symbol(color, x + 0.5, y + 0.5, 1, ink);
      }
    }
    batch?.draw(canvas);
    return recorder.endRecording();
  }

  void _drawParts(
    Canvas canvas,
    SymbolBatch? batch,
    void Function(int color, double x, double y, double size, int ink) symbol,
    int row,
    int left,
    int right,
    int y,
  ) {
    final last = chart.firstPartFrom(row + right);
    var from = chart.firstPartFrom(row + left);
    while (from < last) {
      final cell = chart.partCells[from];
      var to = from + 1;
      while (to < last && chart.partCells[to] == cell) {
        to++;
      }
      final x = cell - row;
      // Below is a pixel with a mix of these colours, for the overview.
      final full = chart.full[cell];
      final below = full == 0 ? 0 : _colors.fill[_placeOf(cell)];
      final background = below == 0 ? _colors.paper : below;
      if (batch != null) {
        batch.addSquare(x.toDouble(), y.toDouble(), background);
      } else {
        canvas.drawRect(
          Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1),
          Paint()
            ..isAntiAlias = false
            ..color = Color(background),
        );
      }
      final stitches = chart.parts.sublist(from, to);
      for (final (i, stitch) in stitches.indexed) {
        final place = _placeOf(chart.firstPart + from + i);
        final fill = _colors.fill[place];
        if (fill == 0) continue;
        final shape = PartShape.of(stitch, stitches);
        final ink = _colors.ink[place];
        final edge = mix(fill, inkOn(fill), ink >> 24 == 0 ? 0.25 : 0.5);
        if (batch != null) {
          batch.addPart(stitch, x.toDouble(), y.toDouble(), fill, edge);
        } else {
          final path = SymbolSheet.outlineOf(
            stitch,
            1,
          ).shift(Offset(x.toDouble(), y.toDouble()));
          canvas
            ..drawPath(path, Paint()..color = Color(fill))
            ..drawPath(
              path,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = SymbolSheet.partEdge
                ..color = Color(edge),
            );
        }
        symbol(
          stitch.color,
          x + shape.symbolAt.x,
          y + shape.symbolAt.y,
          shape.symbolSize * 1.15,
          ink,
        );
      }
      from = to;
    }
  }

  // Grid ---------------------------------------------------------------------

  void _paintGrid(Canvas canvas, Rect part, double scale) {
    final ink = inkOn(_colors.paper);
    void lines(int step, double width, double opacity) {
      final path = Path();
      for (
        var x = (part.left / step).ceil() * step;
        x <= part.right;
        x += step
      ) {
        path
          ..moveTo(x.toDouble(), part.top)
          ..lineTo(x.toDouble(), part.bottom);
      }
      for (
        var y = (part.top / step).ceil() * step;
        y <= part.bottom;
        y += step
      ) {
        path
          ..moveTo(part.left, y.toDouble())
          ..lineTo(part.right, y.toDouble());
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width / scale
          ..color = Color(ink).withValues(alpha: opacity),
      );
    }

    // Lines that are close together would hide the chart.
    if (scale > 5) lines(1, 1, min(0.3, (scale - 5) / 15));
    if (scale > 1) lines(10, 1.5, min(0.65, (scale - 1) / 5));
    canvas.drawRect(
      Offset.zero & Size(chart.width.toDouble(), chart.height.toDouble()),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 / scale
        ..color = Color(ink).withValues(alpha: 0.65),
    );
    if (!_look.showCenter) return;
    final paint = Paint()
      ..strokeWidth = 1.5 / scale
      ..color = const Color(0xb0e02020);
    final x = chart.width / 2, y = chart.height / 2;
    canvas
      ..drawLine(Offset(x, part.top), Offset(x, part.bottom), paint)
      ..drawLine(Offset(part.left, y), Offset(part.right, y), paint);
  }

  // Lines and ornaments ------------------------------------------------------

  void _paintDetails(Canvas canvas, Rect part, double scale) {
    if (_look.layers.hasCrosses && _look.showOrnaments) {
      _paintOrnaments(canvas, part, scale);
    }
    if (_look.layers.hasLines) _paintLines(canvas, part, scale);
  }

  /// Draws them from pictures of 512 pixels, for the nearest larger power of
  /// two in pixels for each square.
  void _paintFarDetails(
    Canvas canvas,
    Rect part,
    double scale,
    double pixelRatio,
  ) {
    if (chart.pieces.isEmpty && chart.ornaments.isEmpty) return;
    const pixels = 512;
    var level = 16.0;
    while (level / 2 >= scale * pixelRatio) {
      level /= 2;
    }
    final side = pixels ~/ level;
    final paint = Paint()..filterQuality = FilterQuality.low;
    var visible = 0;
    _eachTile(part, side, (x, y, number) {
      visible++;
      final key = (side, number);
      final area = Rect.fromLTWH(
        x * side.toDouble(),
        y * side.toDouble(),
        side.toDouble(),
        side.toDouble(),
      );
      var image = _farDetails.remove(key);
      if (image == null) {
        final recorder = PictureRecorder();
        _paintDetails(
          Canvas(recorder)
            ..scale(level)
            ..translate(-area.left, -area.top),
          area,
          level / pixelRatio,
        );
        final picture = recorder.endRecording();
        image = picture.toImageSync(pixels, pixels);
        picture.dispose();
      }
      _farDetails[key] = image;
      canvas.drawImageRect(
        image,
        const Rect.fromLTWH(0, 0, pixels + 0.0, pixels + 0.0),
        area,
        paint,
      );
    });
    while (_farDetails.length > max(40, 2 * visible)) {
      _farDetails.remove(_farDetails.keys.first)!.dispose();
    }
  }

  List<_LineTile> _groupLines() {
    const side = 64;
    final tiles = <(int, int), _LineTile>{};
    for (final (i, piece) in chart.pieces.indexed) {
      final (x1, y1) = piece.from;
      final (x2, y2) = piece.to;
      final key = ((x1 + x2) ~/ (2 * side), (y1 + y2) ~/ (2 * side));
      final tile = tiles[key] ??= _LineTile();
      final place = _placeOf(chart.firstPiece + i);
      (tile.paths[place] ??= Path())
        ..moveTo(x1, y1)
        ..lineTo(x2, y2);
      final bounds = Rect.fromPoints(Offset(x1, y1), Offset(x2, y2));
      tile.bounds = tile.bounds?.expandToInclude(bounds) ?? bounds;
    }
    return [...tiles.values];
  }

  /// Lines are never thinner than [thinnest], in logical pixels.
  void _paintLines(
    Canvas canvas,
    Rect part,
    double scale, {
    double thinnest = 1.4,
  }) {
    // Far away, lines are wider than a square.
    final near = part.inflate(max(1, 3 / scale));
    final tiles = [
      for (final tile in _lines)
        if (tile.bounds!.inflate(0.01).overlaps(near)) tile,
    ];
    if (tiles.isEmpty) return;
    final width = max(0.16, thinnest / scale);
    final edge = max(0.07, 1 / scale);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    // What is highlighted goes over the rest, and all edges below all lines.
    for (final highlighted in const [0, 1]) {
      final wide = highlighted == 1 ? 1.5 * width : width;
      // An edge would make faded lines stand out again.
      final hasEdge =
          scale >= _nearScale && (highlighted == 1 || !_look.isHighlighting);
      for (final edges in [if (hasEdge) true, false]) {
        paint.strokeWidth = edges ? wide + 2 * edge : wide;
        for (final tile in tiles) {
          tile.paths.forEach((place, path) {
            if (_colors.isHighlighted[place] != highlighted) return;
            final color = _colors.line[place];
            if (color >> 24 == 0) return;
            paint.color = edges
                ? lightness(color) < 140
                      ? const Color(0xb0ffffff)
                      : const Color(0x90000000)
                : Color(color);
            canvas.drawPath(path, paint);
          });
        }
      }
    }
  }

  static const _ornamentSide = 64;

  Map<int, List<int>> _groupOrnaments() {
    final columns = (chart.width / _ornamentSide).ceil();
    final result = <int, List<int>>{};
    for (final (i, item) in chart.ornaments.indexed) {
      // On the edge of the chart, it still belongs to the last tile.
      final x = min(item.x, chart.width - 0.1) ~/ _ornamentSide;
      final y = min(item.y, chart.height - 0.1) ~/ _ornamentSide;
      (result[y * columns + x] ??= []).add(i);
    }
    return result;
  }

  void _paintOrnaments(Canvas canvas, Rect part, double scale) {
    if (_ornaments.isEmpty) return;
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(0.05, min(1, scale / 4) / scale);
    final whole = Rect.fromLTWH(
      0,
      0,
      chart.width.toDouble(),
      chart.height.toDouble(),
    );
    _eachTile(part.inflate(1).intersect(whole), _ornamentSide, (_, _, tile) {
      for (final i in _ornaments[tile] ?? const <int>[]) {
        final item = chart.ornaments[i];
        final color = _colors.ornament[_placeOf(chart.firstOrnament + i)];
        if (color >> 24 == 0) continue;
        final at = Offset(item.x, item.y);
        final radius = max(1 / scale, switch (item.kind) {
          OrnamentKind.knot => 0.2,
          OrnamentKind.bead || OrnamentKind.sequin => 0.32,
          OrnamentKind.button => 0.8,
        });
        final ink = Color(mix(color, inkOn(color), 0.7));
        canvas
          ..drawCircle(at, radius, Paint()..color = Color(color))
          ..drawCircle(at, radius, edge..color = ink);
        // A hole in the middle tells beads from knots.
        if (item.kind != OrnamentKind.knot && scale > 5) {
          canvas.drawCircle(at, radius * 0.35, Paint()..color = ink);
        }
      }
    });
  }

  // Markers ------------------------------------------------------------------

  /// Where to put markers so that every highlighted stitch is at or near one.
  /// Stitches in the same group of [side] by [side] squares share one, in the
  /// middle of them.
  static Float32List markersFor(StitchFinder finder, int side) {
    final chart = finder.chart;
    final columns = chart.width ~/ side + 1;
    final groups = <int, (double, double, int)>{};
    finder.forEach((_, x, y) {
      final key = (y ~/ side) * columns + x ~/ side;
      final (sumX, sumY, count) = groups[key] ?? (0.0, 0.0, 0);
      groups[key] = (sumX + x, sumY + y, count + 1);
    });
    final result = Float32List(2 * groups.length);
    var at = 0;
    for (final (x, y, count) in groups.values) {
      result[at++] = x / count;
      result[at++] = y / count;
    }
    return result;
  }

  void _paintMarkers(Canvas canvas, double scale) {
    final side = (_markerSize / scale).ceil();
    // The view and the overview map each need another size.
    if (_markers.length > 8) _markers.clear();
    final points = _markers[side] ??= markersFor(
      StitchFinder(
        marks,
        colors: _look.highlighted,
        kinds: _look.kinds,
        onlyLeft: _look.onlyLeft,
      ),
      side,
    );
    final paint = Paint()..strokeCap = StrokeCap.square;
    canvas
      ..drawRawPoints(
        PointMode.points,
        points,
        paint
          ..strokeWidth = (_markerSize + 2) / scale
          ..color = const Color(0xff000000),
      )
      ..drawRawPoints(
        PointMode.points,
        points,
        paint
          ..strokeWidth = _markerSize / scale
          ..color = Color(opaque(_look.highlightColor)),
      );
  }
}

class _Block {
  _Block(this.picture, this.version);

  final Picture picture;
  final int version;
}

class _Tile {
  Image? image;
  int version = -1;
  bool isBusy = false;
}

/// Lines that are close together, by the place of their colour.
class _LineTile {
  final paths = <int, Path>{};
  Rect? bounds;
}
