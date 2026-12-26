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
  ChartDrawing(this._marks, ChartLook look)
    : _look = look,
      _colors = StitchColors(_marks.chart, look),
      _outlines = symbolsOf(_marks.chart) {
    _symbols = _read(_outlines);
  }

  Marks get marks => _marks;
  Marks _marks;
  Chart get chart => marks.chart;

  /// Draws another version of the chart from now on, which has the same size.
  void replace(Marks marks, ChartLook look) {
    _marks = marks;
    _look = look;
    _colors = StitchColors(chart, look);
    final outlines = symbolsOf(chart);
    if (!listEquals(outlines, _outlines)) {
      _outlines = outlines;
      _symbols = _read(outlines);
      _stamps = _allStamps();
      for (final sheet in _sheets.values) {
        sheet.dispose();
      }
      _sheets.clear();
    }
    _lines = _groupLines();
    _ornaments = _groupOrnaments();
    _clearPictures();
    notifyListeners();
  }

  static List<Path> _read(List<String> outlines) => [
    for (final svg in outlines)
      readSymbol(svg) ?? (Path()..addRect(const Rect.fromLTWH(3, 3, 4, 4))),
  ];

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
  late List<Path> _symbols;

  /// The same as they are in the chart.
  List<String> _outlines;

  /// The same, and after them a large cross that covers the whole square.
  late List<Path> _stamps = _allStamps();

  List<Path> _allStamps() => [
    ..._symbols,
    Path()
      ..addPolygon(const [
        Offset(0, 0), Offset(0.7, 0), Offset(10, 9.3), //
        Offset(10, 10), Offset(9.3, 10), Offset(0, 0.7),
      ], true)
      ..addPolygon(const [
        Offset(10, 0), Offset(10, 0.7), Offset(0.7, 10), //
        Offset(0, 10), Offset(0, 9.3), Offset(9.3, 0),
      ], true),
  ];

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

  /// The squares on each side of a block, with a sheet and without.
  static const _blockSide = 32, _largeBlockSide = 8;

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

  late Map<(int, int), _LineTile> _lines = _groupLines();
  late Map<int, List<int>> _ornaments = _groupOrnaments();

  /// By the size of the groups that share a marker.
  final _markers = <int, Markers>{};

  /// Call this when the app comes back to the screen, since the graphics chip
  /// may have forgotten its pictures.
  void refresh() {
    _clearAll();
    notifyListeners();
  }

  /// Draws the stitches of [change] anew, and leaves the rest as it is.
  void marksChanged(MarkChange change) {
    final flipped = change.flipped;
    if (flipped.isEmpty) return;
    if (flipped.length > 5000) {
      for (final tile in _lines.values) {
        tile.paths = null;
      }
      return _clearPictures();
    }
    final markers = _look.isHighlighting && _look.onlyLeft
        ? _markers.values
        : const <Markers>[];
    int columns(int side) => (chart.width / side).ceil();
    for (final number in flipped) {
      if (_look.highlighted.contains(chart.colorOf(number)) &&
          _look.kinds.contains(chart.kindOf(number))) {
        for (final marker in markers) {
          marker.change(number, marks.isDone(number) ? -1 : 1);
        }
      }
      if (number >= chart.firstPiece) {
        _detailChanged(number);
        continue;
      }
      final cell = number < chart.firstPart
          ? number
          : chart.partCells[number - chart.firstPart];
      final x = cell % chart.width, y = cell ~/ chart.width;
      int at(int side) => y ~/ side * columns(side) + x ~/ side;
      _tiles[at(_tileSide)]?.version = -1;
      for (final size in _sheetSizes) {
        _blocks[(size, at(_blockSide))]?.version = -1;
      }
      _blocks[(0, at(_largeBlockSide))]?.version = -1;
    }
  }

  /// A line or an ornament.
  void _detailChanged(int number) {
    final Rect area;
    if (number < chart.firstOrnament) {
      final piece = chart.pieces[number - chart.firstPiece];
      _lines[_lineTileOf(piece)]?.paths = null;
      area = _boundsOf(piece);
    } else {
      final item = chart.ornaments[number - chart.firstOrnament];
      area = Rect.fromCircle(center: Offset(item.x, item.y), radius: 1);
    }
    _farDetails.removeWhere((key, image) {
      final (side, place) = key;
      final columns = (chart.width / side).ceil();
      // Far away, lines are wider than a square.
      final isNear =
          (Offset(
                    (place % columns * side).toDouble(),
                    (place ~/ columns * side).toDouble(),
                  ) &
                  Size.square(side.toDouble()))
              .inflate(side / 32)
              .overlaps(area);
      if (isNear) image.dispose();
      return isNear;
    });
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
    } else if (_look.layers.isForBeads) {
      _paintOrnaments(canvas, part, scale);
    }
    if (_look.isHighlighting && scale < _markerSize) {
      _paintMarkers(canvas, scale);
    }
    if (details) _paintNotes(canvas, part, scale);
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
    // If anything changes from now on, this goes back to -1, and the tile is
    // made once more.
    tile
      ..isBusy = true
      ..version = _version;
    _makeTile(x, y, (image) {
      tile.isBusy = false;
      if (_isDisposed || _tiles[number] != tile) return image.dispose();
      tile.image?.dispose();
      tile.image = image;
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
    final fill = Uint32List.fromList([for (final c in _colors.far) swap(c)]);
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
        final part = _colors.far[_placeOf(chart.firstPart + i)];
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
    final side = size == null ? _largeBlockSide : _blockSide;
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
        : _sheets[sheetSize] ??= SymbolSheet(_stamps, sheetSize);
    final batch = sheet == null ? null : SymbolBatch(sheet);
    void stamp(int index, double x, double y, double size, int ink) {
      if (ink >> 24 == 0) return;
      if (batch != null) return batch.addSymbol(index, x, y, size, ink);
      canvas
        ..save()
        ..translate(x - size / 2, y - size / 2)
        ..scale(size / 10)
        ..drawPath(_stamps[index], Paint()..color = Color(ink))
        ..restore();
    }

    void symbol(int place, double x, double y, double size) {
      stamp((place >> 1) - 1, x, y, size, _colors.ink[place]);
      stamp(_symbols.length, x, y, size, _colors.cross[place]);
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
        final place = StitchColors.placeOf(color, done: marks.isDone(row + x));
        if (_colors.far[place] != _colors.fill[place]) {
          _square(canvas, batch, x, y, _colors.fill[place]);
        }
        symbol(place, x + 0.5, y + 0.5, 1);
      }
    }
    batch?.draw(canvas);
    return recorder.endRecording();
  }

  void _square(Canvas canvas, SymbolBatch? batch, int x, int y, Argb color) {
    if (batch != null) {
      batch.addSquare(x.toDouble(), y.toDouble(), color);
    } else {
      canvas.drawRect(
        Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1),
        Paint()
          ..isAntiAlias = false
          ..color = Color(color),
      );
    }
  }

  void _drawParts(
    Canvas canvas,
    SymbolBatch? batch,
    void Function(int place, double x, double y, double size) symbol,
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
      _square(canvas, batch, x, y, background);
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
          place,
          x + shape.symbolAt.x,
          y + shape.symbolAt.y,
          shape.symbolSize * 1.15,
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
    if (_look.showsKnots || _look.showsBeads) {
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

  static (int, int) _lineTileOf(LinePiece piece) {
    const side = 64;
    final (x1, y1) = piece.from;
    final (x2, y2) = piece.to;
    return ((x1 + x2) ~/ (2 * side), (y1 + y2) ~/ (2 * side));
  }

  static Rect _boundsOf(LinePiece piece) => Rect.fromPoints(
    Offset(piece.from.$1, piece.from.$2),
    Offset(piece.to.$1, piece.to.$2),
  );

  Map<(int, int), _LineTile> _groupLines() {
    final tiles = <(int, int), _LineTile>{};
    for (final (i, piece) in chart.pieces.indexed) {
      final tile = tiles[_lineTileOf(piece)] ??= _LineTile();
      tile.pieces.add(i);
      final bounds = _boundsOf(piece);
      tile.bounds = tile.bounds?.expandToInclude(bounds) ?? bounds;
    }
    return tiles;
  }

  Map<int, Path> _pathsOf(_LineTile tile) => tile.paths ??= () {
    final paths = <int, Path>{};
    for (final i in tile.pieces) {
      final LinePiece(:from, :to) = chart.pieces[i];
      (paths[_placeOf(chart.firstPiece + i)] ??= Path())
        ..moveTo(from.$1, from.$2)
        ..lineTo(to.$1, to.$2);
    }
    return paths;
  }();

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
      for (final tile in _lines.values)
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
          _pathsOf(tile).forEach((place, path) {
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
    final hasSymbols =
        _look.layers.isForBeads && _look.squares != SquareStyle.colors;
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
        final isKnot = item.kind == OrnamentKind.knot;
        if (!(isKnot ? _look.showsKnots : _look.showsBeads)) continue;
        final colors = isKnot ? _colors.knot : _colors.bead;
        final color = colors[_placeOf(chart.firstOrnament + i)];
        if (color >> 24 == 0) continue;
        final at = Offset(item.x, item.y);
        final radius = max(1 / scale, switch (item.kind) {
          OrnamentKind.knot => 0.2,
          // Large enough for a symbol, if there are only beads.
          OrnamentKind.bead || OrnamentKind.sequin => hasSymbols ? 0.46 : 0.32,
          OrnamentKind.button => 0.8,
        });
        final ink = Color(mix(color, inkOn(color), 0.7));
        canvas
          ..drawCircle(at, radius, Paint()..color = Color(color))
          ..drawCircle(at, radius, edge..color = ink);
        if (isKnot || scale <= 5) continue;
        if (hasSymbols && scale >= readableScale) {
          final side = min(radius, 0.46) * 1.3;
          canvas
            ..save()
            ..translate(at.dx - side / 2, at.dy - side / 2)
            ..scale(side / 10)
            ..drawPath(
              symbols[item.color - 1],
              Paint()..color = Color(inkOn(color)),
            )
            ..restore();
        } else {
          // A hole in the middle tells beads from knots.
          canvas.drawCircle(at, radius * 0.35, Paint()..color = ink);
        }
      }
    });
  }

  // Markers ------------------------------------------------------------------

  void _paintMarkers(Canvas canvas, double scale) {
    final side = (_markerSize / scale).ceil();
    // The view and the overview map each need another size.
    if (_markers.length > 8) _markers.clear();
    final points = (_markers[side] ??= Markers(
      StitchFinder(
        marks,
        colors: _look.highlighted,
        kinds: _look.kinds,
        onlyLeft: _look.onlyLeft,
      ),
      side,
    )).points;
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

  // Mistakes and parked threads ----------------------------------------------

  static const mistakeColor = Color(0xffe00000);
  static const parkedColor = Color(0xff1565c0);

  /// There are few of these, so they are drawn anew for each frame. They stay
  /// large enough to see, however far away.
  void _paintNotes(Canvas canvas, Rect part, double scale) {
    final near = part.inflate(12 / scale);
    bool isShown(int number) =>
        _look.layers.kinds.contains(chart.kindOf(number));
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xffffffff);
    for (final number in marks.parked) {
      if (!isShown(number)) continue;
      final cell = number < chart.firstPart
          ? number
          : chart.partCells[number - chart.firstPart];
      final corner = marks[number].corner!;
      final at = Offset(
        cell % chart.width + (corner.isLeft ? 0.0 : 1.0),
        cell ~/ chart.width + (corner.isTop ? 0.0 : 1.0),
      );
      if (!near.contains(at)) continue;
      final side = max(0.42, 9 / scale);
      final path = Path()
        ..addPolygon([
          at,
          at.translate(corner.isLeft ? side : -side, 0),
          at.translate(0, corner.isTop ? side : -side),
        ], true);
      canvas
        ..drawPath(path, edge..strokeWidth = max(0.08, 2.5 / scale))
        ..drawPath(path, Paint()..color = parkedColor);
    }
    final cross = Path();
    for (final number in marks.mistakes) {
      if (!isShown(number)) continue;
      final (:x, :y) = chart.middleOf(number);
      if (!near.contains(Offset(x, y))) continue;
      final isWhole = number < chart.firstPart;
      final side = max(isWhole ? 0.36 : 0.24, 4.5 / scale);
      cross
        ..moveTo(x - side, y - side)
        ..lineTo(x + side, y + side)
        ..moveTo(x + side, y - side)
        ..lineTo(x - side, y + side);
    }
    canvas
      ..drawPath(cross, edge..strokeWidth = max(0.26, 5 / scale))
      ..drawPath(
        cross,
        edge
          ..strokeWidth = max(0.13, 2.5 / scale)
          ..color = mistakeColor,
      );
  }
}

/// Where to put markers so that every stitch that a finder wants is at or near
/// one. Stitches in the same group of [side] by [side] squares share one, in
/// the middle of them.
class Markers {
  Markers(StitchFinder finder, this.side) : _chart = finder.chart {
    finder.forEach((_, x, y) => _change(x, y, 1));
  }

  final Chart _chart;
  final int side;

  /// The sum of the places in each group, and how many there are.
  final _groups = <int, (double, double, int)>{};

  /// Two numbers for each marker.
  Float32List get points => _points ??= () {
    final result = Float32List(2 * _groups.length);
    var at = 0;
    for (final (x, y, count) in _groups.values) {
      result[at++] = x / count;
      result[at++] = y / count;
    }
    return result;
  }();
  Float32List? _points;

  /// Adds a stitch, or takes it away if [by] is -1.
  void change(int number, int by) {
    final (:x, :y) = _chart.middleOf(number);
    _change(x, y, by);
  }

  void _change(double x, double y, int by) {
    final key = (y ~/ side) * (_chart.width ~/ side + 1) + x ~/ side;
    final (sumX, sumY, count) = _groups[key] ?? (0.0, 0.0, 0);
    if (count + by <= 0) {
      _groups.remove(key);
    } else {
      _groups[key] = (sumX + by * x, sumY + by * y, count + by);
    }
    _points = null;
  }
}

class _Block {
  _Block(this.picture, this.version);

  final Picture picture;
  int version;
}

class _Tile {
  Image? image;
  int version = -1;
  bool isBusy = false;
}

/// Lines that are close together.
class _LineTile {
  /// Their places in [Chart.pieces].
  final pieces = <int>[];
  Rect? bounds;

  /// By the place of their colour. Null if that has to be made anew.
  Map<int, Path>? paths;
}
