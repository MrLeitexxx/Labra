import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:chart/chart.dart';
import 'package:path_parsing/path_parsing.dart';

/// Reads the outline of a symbol, in a square of 10 by 10. Null if it can't be
/// read: it comes from a file, so it could be anything.
ui.Path? readSymbol(String svg) {
  final path = ui.Path()..fillType = ui.PathFillType.nonZero;
  try {
    writeSvgPathDataToPath(svg, _PathWriter(path));
  } catch (_) {
    return null;
  }
  final bounds = path.getBounds();
  return bounds.isEmpty || !bounds.isFinite ? null : path;
}

class _PathWriter extends PathProxy {
  _PathWriter(this.path);

  final ui.Path path;

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
  @override
  void lineTo(double x, double y) => path.lineTo(x, y);
  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => path.cubicTo(x1, y1, x2, y2, x3, y3);
  @override
  void close() => path.close();
}

/// Everything that a square can have in it, in one picture, in white: the
/// symbols of a chart, and the shapes of part stitches. Stamping them from
/// there is far faster than drawing each outline again.
class SymbolSheet {
  factory SymbolSheet(List<ui.Path> symbols, int size) {
    // With a little space around, so that nothing of a neighbour shows.
    final step = size + 2;
    final count = symbols.length + 1 + 2 * _shapeCount;
    final columns = sqrt(count).ceil();
    final rows = (count / columns).ceil();
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final fill = ui.Paint()..color = const ui.Color(0xffffffff);
    final edge = ui.Paint()
      ..color = const ui.Color(0xffffffff)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 10 * partEdge;
    void draw(int place, ui.Path path, ui.Paint paint) => canvas
      ..save()
      ..translate(place % columns * step + 1.0, place ~/ columns * step + 1.0)
      ..scale(size / 10)
      ..clipRect(const ui.Rect.fromLTWH(0, 0, 10, 10))
      ..drawPath(path, paint)
      ..restore();

    for (final (i, symbol) in symbols.indexed) {
      draw(i, symbol, fill);
    }
    var place = symbols.length;
    draw(
      place++,
      ui.Path()..addRect(const ui.Rect.fromLTWH(0, 0, 10, 10)),
      fill,
    );
    for (final kind in PartKind.values) {
      for (final corner in Corner.values) {
        final path = outlineOf(_stitchLike(kind, corner), 10);
        draw(place++, path, fill);
        draw(place++, path, edge);
      }
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(columns * step, rows * step);
    picture.dispose();
    return SymbolSheet._(image, size, columns, symbols.length);
  }

  SymbolSheet._(this.image, this.size, this._columns, this._solid);

  /// How wide the edge of a part stitch is, in squares.
  static const partEdge = 0.03;

  static final _shapeCount = PartKind.values.length * Corner.values.length;

  static PartStitch _stitchLike(PartKind kind, Corner corner) => switch (kind) {
    PartKind.quarter => PartStitch.quarter(corner, 1),
    PartKind.petite => PartStitch.petite(corner, 1),
    PartKind.threeQuarter => PartStitch.threeQuarter(
      bare: corner.opposite,
      color: 1,
    ),
    PartKind.half => PartStitch.half(slash: corner.isTop, color: 1),
  };

  /// The shape of a part stitch, in a square of [side] by [side].
  static ui.Path outlineOf(PartStitch stitch, double side) =>
      ui.Path()..addPolygon([
        for (final (:x, :y) in PartShape.of(stitch, const []).outline)
          ui.Offset(x * side, y * side),
      ], true);

  final ui.Image image;

  /// The width and height of a symbol, in pixels.
  final int size;
  final int _columns;

  /// The place of a full square. The shapes come after it.
  final int _solid;

  int _shapeOf(PartStitch stitch) {
    final corner = stitch.kind == PartKind.half
        ? stitch.corners.contains(Corner.topRight)
              ? Corner.topLeft
              : Corner.bottomLeft
        : stitch.ownCorner!;
    return _solid +
        1 +
        2 * (stitch.kind.index * Corner.values.length + corner.index);
  }

  void dispose() => image.dispose();
}

/// Collects what to stamp from a [SymbolSheet], and draws it all at once. What
/// was added last is on top.
class SymbolBatch {
  SymbolBatch(this.sheet);

  final SymbolSheet sheet;

  // Lists of numbers that grow would be several times slower.
  var _transforms = Float32List(4 * 1100);
  var _places = Float32List(4 * 1100);
  var _colors = Int32List(1100);
  int _count = 0;

  /// Draws symbol number [index] with its middle at [x], [y], and [side] wide.
  void addSymbol(int index, double x, double y, double side, int color) =>
      _add(index, 0, x - side / 2, y - side / 2, side, color);

  /// Fills the square at [x], [y].
  void addSquare(double x, double y, int color) =>
      // Without its border, which mixes with what is around it.
      _add(sheet._solid, sheet.size / 4, x, y, 1, color);

  /// Draws a part stitch in the square at [x], [y].
  void addPart(PartStitch stitch, double x, double y, int fill, int edge) {
    final place = sheet._shapeOf(stitch);
    _add(place, 0, x, y, 1, fill);
    _add(place + 1, 0, x, y, 1, edge);
  }

  void _add(
    int place,
    double inset,
    double x,
    double y,
    double side,
    int color,
  ) {
    if (_count == _colors.length) _grow();
    final step = sheet.size + 2;
    final left = place % sheet._columns * step + 1.0 + inset;
    final top = place ~/ sheet._columns * step + 1.0 + inset;
    final size = sheet.size - 2 * inset;
    final at = 4 * _count;
    _transforms[at] = side / size;
    _transforms[at + 2] = x;
    _transforms[at + 3] = y;
    _places[at] = left;
    _places[at + 1] = top;
    _places[at + 2] = left + size;
    _places[at + 3] = top + size;
    _colors[_count++] = color;
  }

  void _grow() {
    _transforms = Float32List(2 * _transforms.length)..setAll(0, _transforms);
    _places = Float32List(2 * _places.length)..setAll(0, _places);
    _colors = Int32List(2 * _colors.length)..setAll(0, _colors);
  }

  void draw(ui.Canvas canvas) {
    if (_count == 0) return;
    canvas.drawRawAtlas(
      sheet.image,
      Float32List.sublistView(_transforms, 0, 4 * _count),
      Float32List.sublistView(_places, 0, 4 * _count),
      Int32List.sublistView(_colors, 0, _count),
      ui.BlendMode.modulate,
      null,
      ui.Paint()..filterQuality = ui.FilterQuality.low,
    );
  }
}
