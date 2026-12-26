import 'dart:ffi' as ffi;
import 'dart:math';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:pdfium_dart/pdfium_dart.dart';

import 'pdf_page.dart';
import 'cells.dart' show Area;
import 'shape_book.dart';

/// The PDF needs a password, or another one.
class PdfPasswordException extends FormatException {
  const PdfPasswordException() : super('The PDF needs a password');
}

typedef _Matrix = (double, double, double, double, double, double);

Point _apply(_Matrix m, double x, double y) =>
    (m.$1 * x + m.$3 * y + m.$5, m.$2 * x + m.$4 * y + m.$6);

/// [inner] first, then [outer].
_Matrix _join(_Matrix inner, _Matrix outer) => (
  inner.$1 * outer.$1 + inner.$2 * outer.$3,
  inner.$1 * outer.$2 + inner.$2 * outer.$4,
  inner.$3 * outer.$1 + inner.$4 * outer.$3,
  inner.$3 * outer.$2 + inner.$4 * outer.$4,
  inner.$5 * outer.$1 + inner.$6 * outer.$3 + outer.$5,
  inner.$5 * outer.$2 + inner.$6 * outer.$4 + outer.$6,
);

/// A PDF, read with Google's PDFium.
///
/// PDFium can't work on two things at once, so use only one of these at a
/// time, also from other isolates. [close] it afterwards.
class PdfFile {
  PdfFile(Uint8List bytes, {String password = ''}) {
    if (!_started) _pdf.FPDF_InitLibrary();
    _started = true;
    _data = malloc<ffi.Uint8>(bytes.length)
      ..asTypedList(bytes.length).setAll(0, bytes);
    final text = password.toNativeUtf8();
    _document = _pdf.FPDF_LoadMemDocument64(
      _data.cast(),
      bytes.length,
      text.cast(),
    );
    // Right away: on Windows every other call can change it.
    final error = _pdf.FPDF_GetLastError();
    malloc.free(text);
    if (_document == ffi.nullptr) {
      malloc.free(_data);
      if (error == 4 || error == 0 && _isLocked(bytes)) {
        throw const PdfPasswordException();
      }
      throw FormatException('PDFium error $error');
    }
  }

  /// Whether the end of the file says that the rest is encrypted.
  static bool _isLocked(Uint8List bytes) => String.fromCharCodes(
    bytes,
    max(0, bytes.length - 4096),
  ).contains('/Encrypt');

  static final _pdf = getPdfium();
  static var _started = false;

  late final ffi.Pointer<ffi.Uint8> _data;
  late final FPDF_DOCUMENT _document;
  final shapes = ShapeBook();
  var _path = 0;
  var _isClosed = false;

  int get pageCount => _pdf.FPDF_GetPageCount(_document);

  String get title => _about('Title');

  /// The program that made the PDF, as far as it says.
  String get creator => _about('Creator');

  String _about(String tag) => using((arena) {
    final name = tag.toNativeUtf8(allocator: arena);
    final size = _pdf.FPDF_GetMetaText(_document, name.cast(), ffi.nullptr, 0);
    if (size <= 2) return '';
    final text = arena<ffi.Uint16>(size ~/ 2);
    _pdf.FPDF_GetMetaText(_document, name.cast(), text.cast(), size);
    return String.fromCharCodes(text.asTypedList(size ~/ 2 - 1)).trim();
  });

  void close() {
    if (_isClosed) return;
    _isClosed = true;
    _closePage();
    _pdf.FPDF_CloseDocument(_document);
    malloc.free(_data);
  }

  /// The last page stays open, because opening one can take long.
  (int, FPDF_PAGE)? _open;

  T _withPage<T>(int index, T Function(FPDF_PAGE page) use) {
    if (_open?.$1 != index) {
      _closePage();
      final page = _pdf.FPDF_LoadPage(_document, index);
      if (page == ffi.nullptr) {
        throw FormatException('Page ${index + 1} is damaged');
      }
      _open = (index, page);
    }
    return use(_open!.$2);
  }

  void _closePage() {
    if (_open != null) _pdf.FPDF_ClosePage(_open!.$2);
    _open = null;
  }

  /// The size of a page in points.
  (double width, double height) sizeOf(int index) => _withPage(
    index,
    (page) => (_pdf.FPDF_GetPageWidthF(page), _pdf.FPDF_GetPageHeightF(page)),
  );

  /// Everything on page [index], counted from 0.
  PdfPage read(int index) => _withPage(index, (page) {
    final result = PdfPage(
      index,
      _pdf.FPDF_GetPageWidthF(page),
      _pdf.FPDF_GetPageHeightF(page),
    );
    final toScreen = _toScreen(page);
    _characters(page, toScreen, result);
    final count = _pdf.FPDFPage_CountObjects(page);
    for (var i = 0; i < count; i++) {
      _object(_pdf.FPDFPage_GetObject(page, i), toScreen, result, 0);
    }
    return result;
  });

  /// Draws a part of page [index], which starts at [left], [top] in points,
  /// with [scale] pixels for each point.
  Pixels draw(
    int index,
    double left,
    double top,
    int width,
    int height,
    double scale,
  ) => _withPage(index, (page) => _draw(page, left, top, width, height, scale));

  /// Pieces that were drawn before, because the same are wanted again.
  final drawn = <(Area, double scale, double edge), Pixels>{};

  Pixels _draw(
    FPDF_PAGE page,
    double left,
    double top,
    int width,
    int height,
    double scale,
  ) {
    final bitmap = _pdf.FPDFBitmap_Create(width, height, 0);
    if (bitmap == ffi.nullptr) throw const FormatException('Too large');
    try {
      _pdf.FPDFBitmap_FillRect(bitmap, 0, 0, width, height, 0xffffffff);
      _pdf.FPDF_RenderPageBitmap(
        bitmap,
        page,
        (-left * scale).round(),
        (-top * scale).round(),
        (_pdf.FPDF_GetPageWidthF(page) * scale).round(),
        (_pdf.FPDF_GetPageHeightF(page) * scale).round(),
        0,
        0,
      );
      final stride = _pdf.FPDFBitmap_GetStride(bitmap) ~/ 4;
      final from = _pdf.FPDFBitmap_GetBuffer(bitmap)
          .cast<ffi.Uint32>()
          .asTypedList(stride * height);
      final colors = Uint32List(width * height);
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          colors[y * width + x] = from[y * stride + x] & 0xffffff;
        }
      }
      return Pixels(width, height, colors);
    } finally {
      _pdf.FPDFBitmap_Destroy(bitmap);
    }
  }

  /// From the PDF's own directions, where up is more and a page can be turned,
  /// to those of a screen.
  _Matrix _toScreen(FPDF_PAGE page) => using((arena) {
    final box = arena<FS_RECTF>();
    if (_pdf.FPDF_GetPageBoundingBox(page, box) == 0) {
      return (1, 0, 0, -1, 0, _pdf.FPDF_GetPageHeightF(page));
    }
    final FS_RECTF(:left, :top, :right, :bottom) = box.ref;
    return switch (_pdf.FPDFPage_GetRotation(page)) {
      1 => (0, 1, 1, 0, -bottom, -left),
      2 => (-1, 0, 0, 1, right, -bottom),
      3 => (0, -1, -1, 0, top, right),
      _ => (1, 0, 0, -1, -left, top),
    };
  });

  void _characters(FPDF_PAGE page, _Matrix toScreen, PdfPage result) {
    final text = _pdf.FPDFText_LoadPage(page);
    if (text == ffi.nullptr) return;
    using((arena) {
      final box = arena<ffi.Double>(4);
      final name = arena<ffi.Uint8>(256);
      final flags = arena<ffi.Int>();
      final rgba = arena<ffi.UnsignedInt>(4);
      final matrix = arena<FS_MATRIX>();
      final count = _pdf.FPDFText_CountChars(text);
      for (var i = 0; i < count; i++) {
        if (_pdf.FPDFText_IsGenerated(text, i) == 1) continue;
        final code = _pdf.FPDFText_GetUnicode(text, i);
        if (code == 32 || code == 10 || code == 13 || code == 0xa0) continue;
        if (_pdf.FPDFText_GetCharBox(text, i, box, box + 1, box + 2, box + 3) ==
            0) {
          continue;
        }
        final a = _apply(toScreen, box[0], box[2]);
        final b = _apply(toScreen, box[1], box[3]);
        final left = min(a.$1, b.$1), right = max(a.$1, b.$1);
        final top = min(a.$2, b.$2), bottom = max(a.$2, b.$2);
        if (right - left < .01 && bottom - top < .01) continue;
        final length = _pdf.FPDFText_GetFontInfo(
          text,
          i,
          name.cast(),
          256,
          flags,
        );
        final font = String.fromCharCodes(
          name.asTypedList((length - 1).clamp(0, 255)),
        );
        _pdf.FPDFText_GetFillColor(text, i, rgba, rgba + 1, rgba + 2, rgba + 3);
        var size = _pdf.FPDFText_GetFontSize(text, i);
        if (_pdf.FPDFText_GetMatrix(text, i, matrix) != 0) {
          final m = matrix.ref;
          size *= sqrt((m.a * m.d - m.b * m.c).abs());
        }
        var baseline = bottom;
        if (_pdf.FPDFText_GetCharOrigin(text, i, box, box + 1) != 0) {
          baseline = _apply(toScreen, box[0], box[1]).$2;
        }
        result.marks.add(
          Mark(
            kind: MarkKind.char,
            shape: shapes.named('$font $code'),
            size: size,
            left: left,
            top: top,
            right: right,
            bottom: bottom,
            color: _blend(rgba),
            text: code == 0 ? '\ufffd' : String.fromCharCode(code),
            font: font,
            baseline: baseline,
          ),
        );
      }
    });
    _pdf.FPDFText_ClosePage(text);
  }

  /// The colour as it looks on white paper.
  static int _blend(ffi.Pointer<ffi.UnsignedInt> rgba) {
    int part(int value) =>
        (255 - (255 - value) * rgba[3] / 255).round().clamp(0, 255);
    return part(rgba[0]) << 16 | part(rgba[1]) << 8 | part(rgba[2]);
  }

  _Matrix _matrixOf(FPDF_PAGEOBJECT object, Arena arena) {
    final m = arena<FS_MATRIX>();
    if (_pdf.FPDFPageObj_GetMatrix(object, m) == 0) return (1, 0, 0, 1, 0, 0);
    return (m.ref.a, m.ref.b, m.ref.c, m.ref.d, m.ref.e, m.ref.f);
  }

  void _object(
    FPDF_PAGEOBJECT object,
    _Matrix outer,
    PdfPage result,
    int depth,
  ) => using((arena) {
    final matrix = _join(_matrixOf(object, arena), outer);
    switch (_pdf.FPDFPageObj_GetType(object)) {
      case 2:
        _pathObject(object, matrix, result, arena);
      case 3:
        _picture(object, matrix, result, arena);
      case 5 when depth < 8:
        final count = _pdf.FPDFFormObj_CountObjects(object);
        for (var i = 0; i < count; i++) {
          _object(
            _pdf.FPDFFormObj_GetObject(object, i),
            matrix,
            result,
            depth + 1,
          );
        }
    }
  });

  void _picture(
    FPDF_PAGEOBJECT object,
    _Matrix m,
    PdfPage result,
    Arena arena,
  ) {
    final (left, top, right, bottom) = _around([
      for (final (x, y) in const [
        (0.0, 0.0),
        (1.0, 0.0),
        (0.0, 1.0),
        (1.0, 1.0),
      ])
        _apply(m, x, y),
    ]);
    if (right - left < .1 || bottom - top < .1) return;
    final size = _pdf.FPDFImageObj_GetImageDataRaw(object, ffi.nullptr, 0);
    var hash = result.marks.length;
    // Photos aren't symbols, and take long.
    if (size < 1 << 16) {
      final bytes = arena<ffi.Uint8>(max(1, size));
      _pdf.FPDFImageObj_GetImageDataRaw(object, bytes.cast(), size);
      hash = 17;
      for (final byte in bytes.asTypedList(size)) {
        hash = (hash * 31 + byte) & 0xffffffffffff;
      }
    }
    result.marks.add(
      Mark(
        kind: MarkKind.picture,
        shape: shapes.named('picture $size $hash'),
        size: max(right - left, bottom - top),
        left: left,
        top: top,
        right: right,
        bottom: bottom,
        color: 0,
      ),
    );
  }

  void _pathObject(
    FPDF_PAGEOBJECT object,
    _Matrix m,
    PdfPage result,
    Arena arena,
  ) {
    final fill = arena<ffi.Int>(), stroke = arena<ffi.Int>();
    _pdf.FPDFPath_GetDrawMode(object, fill, stroke);
    if (fill.value == 0 && stroke.value == 0) return;
    final rgba = arena<ffi.UnsignedInt>(4);
    final number = arena<ffi.Float>(2);
    int color({required bool ofStroke}) {
      (ofStroke
          ? _pdf.FPDFPageObj_GetStrokeColor
          : _pdf.FPDFPageObj_GetFillColor)(
        object,
        rgba,
        rgba + 1,
        rgba + 2,
        rgba + 3,
      );
      return _blend(rgba);
    }

    final contours = <List<Point>>[];
    var hasCurves = false;
    final count = _pdf.FPDFPath_CountSegments(object);
    for (var i = 0; i < count; i++) {
      final segment = _pdf.FPDFPath_GetPathSegment(object, i);
      _pdf.FPDFPathSegment_GetPoint(segment, number, number + 1);
      final point = _apply(m, number[0], number[1]);
      switch (_pdf.FPDFPathSegment_GetType(segment)) {
        case 2:
          contours.add([point]);
        case final type:
          if (type != 0) hasCurves = true;
          if (contours.isEmpty) contours.add([]);
          contours.last.add(point);
      }
      if (_pdf.FPDFPathSegment_GetClose(segment) != 0 &&
          contours.last.first != contours.last.last) {
        contours.last.add(contours.last.first);
      }
    }
    contours.removeWhere((contour) => contour.length < 2);
    if (contours.isEmpty) return;
    _path++;

    if (stroke.value != 0) {
      final strokeColor = color(ofStroke: true);
      _pdf.FPDFPageObj_GetStrokeWidth(object, number);
      final width = number[0] * sqrt((m.$1 * m.$4 - m.$2 * m.$3).abs());
      final isOutline =
          fill.value != 0 && strokeColor == color(ofStroke: false);
      if (!hasCurves && !isOutline) {
        final dash = _dash(object, arena);
        for (final contour in contours) {
          for (var i = 1; i < contour.length; i++) {
            final (x1, y1) = contour[i - 1];
            final (x2, y2) = contour[i];
            if (x1 == x2 && y1 == y2) continue;
            result.strokes.add(
              Stroke(
                x1,
                y1,
                x2,
                y2,
                width: width,
                color: strokeColor,
                dash: dash,
                path: _path,
              ),
            );
          }
        }
      }
      if (fill.value == 0) {
        _shapes(contours, strokeColor, result, isFilled: false);
        return;
      }
    }

    final fillColor = color(ofStroke: false);
    // Many squares can be drawn at once.
    final rest = <List<Point>>[];
    for (final contour in contours) {
      if (hasCurves || !_isRectangle(contour)) {
        rest.add(contour);
        continue;
      }
      final (left, top, right, bottom) = _around(contour);
      final w = right - left, h = bottom - top;
      if (min(w, h) < 2 && max(w, h) > 8 * min(w, h)) {
        final x = (left + right) / 2, y = (top + bottom) / 2;
        result.strokes.add(
          w > h
              ? Stroke(
                  left,
                  y,
                  right,
                  y,
                  width: h,
                  color: fillColor,
                  path: _path,
                )
              : Stroke(
                  x,
                  top,
                  x,
                  bottom,
                  width: w,
                  color: fillColor,
                  path: _path,
                ),
        );
      } else {
        rest.add(contour);
      }
    }
    _shapes(
      rest,
      fillColor,
      result,
      isFilled: true,
      isOpaque: _pdf.FPDFPageObj_HasTransparency(object) == 0,
    );
  }

  /// Adds what [contours] draw together. A large path can be many symbols.
  void _shapes(
    List<List<Point>> contours,
    int color,
    PdfPage result, {
    required bool isFilled,
    bool isOpaque = false,
  }) {
    if (contours.isEmpty) return;
    for (final group in _groups(contours)) {
      final (left, top, right, bottom) = _around(group.expand((c) => c));
      final size = max(right - left, bottom - top);
      if (size < .05) continue;
      if (isFilled && group.every(_isRectangle)) {
        // A frame is two rectangles, and those of a symbol belong together.
        if (group.length == 1) {
          if (isOpaque && min(right - left, bottom - top) > 25) {
            _hide(result, left, top, right, bottom);
          }
          result.boxes.add(Box(left, top, right, bottom, color));
          continue;
        }
      }
      result.marks.add(
        Mark(
          kind: isFilled ? MarkKind.fill : MarkKind.stroke,
          shape: shapes.outline(group, left, top, size, isFilled: isFilled),
          size: size,
          left: left,
          top: top,
          right: right,
          bottom: bottom,
          color: color,
          path: _path,
        ),
      );
    }
  }

  /// Forgets what is under a large box. Some programs draw the same grid on
  /// each page, and cover the part that isn't used.
  static void _hide(
    PdfPage page,
    double left,
    double top,
    double right,
    double bottom,
  ) {
    bool isUnder(double l, double t, double r, double b) =>
        l > left - .1 && t > top - .1 && r < right + .1 && b < bottom + .1;
    page.marks.removeWhere(
      (m) =>
          m.kind != MarkKind.char && isUnder(m.left, m.top, m.right, m.bottom),
    );
    page.boxes.removeWhere((b) => isUnder(b.left, b.top, b.right, b.bottom));
    page.strokes.removeWhere(
      (s) => isUnder(
        min(s.x1, s.x2),
        min(s.y1, s.y2),
        max(s.x1, s.x2),
        max(s.y1, s.y2),
      ),
    );
  }

  static List<List<List<Point>>> _groups(List<List<Point>> contours) {
    final (left, top, right, bottom) = _around(contours.expand((c) => c));
    if (contours.length == 1 || max(right - left, bottom - top) < 40) {
      return [contours];
    }
    final boxes = [for (final contour in contours) _around(contour)];
    final order = [for (var i = 0; i < contours.length; i++) i]
      ..sort((a, b) => boxes[a].$1.compareTo(boxes[b].$1));
    final parent = [for (var i = 0; i < contours.length; i++) i];
    int root(int i) {
      while (parent[i] != i) {
        i = parent[i] = parent[parent[i]];
      }
      return i;
    }

    var open = <int>[];
    for (final i in order) {
      final box = boxes[i];
      open = [
        for (final j in open)
          if (boxes[j].$3 > box.$1) j,
      ];
      for (final j in open) {
        if (boxes[j].$2 < box.$4 && boxes[j].$4 > box.$2) {
          parent[root(j)] = root(i);
        }
      }
      open.add(i);
    }
    final groups = <int, List<List<Point>>>{};
    for (final (i, contour) in contours.indexed) {
      (groups[root(i)] ??= []).add(contour);
    }
    return [...groups.values];
  }

  static bool _isRectangle(List<Point> contour) {
    if (contour.length < 4 || contour.length > 6) return false;
    final (left, top, right, bottom) = _around(contour);
    if (right - left < .01 || bottom - top < .01) return false;
    for (final (x, y) in contour) {
      final isOnSide = (x - left).abs() < .02 || (x - right).abs() < .02;
      if (!isOnSide || (y - top).abs() >= .02 && (y - bottom).abs() >= .02) {
        return false;
      }
    }
    // All four corners, or it would be a triangle.
    return {
          for (final (x, y) in contour)
            ((x - left).abs() < .02, (y - top).abs() < .02),
        }.length ==
        4;
  }

  static (double, double, double, double) _around(Iterable<Point> points) {
    var left = double.infinity, top = double.infinity;
    var right = double.negativeInfinity, bottom = double.negativeInfinity;
    for (final (x, y) in points) {
      left = min(left, x);
      right = max(right, x);
      top = min(top, y);
      bottom = max(bottom, y);
    }
    return (left, top, right, bottom);
  }

  String _dash(FPDF_PAGEOBJECT object, Arena arena) {
    final count = _pdf.FPDFPageObj_GetDashCount(object);
    if (count <= 0 || count > 16) return '';
    final lengths = arena<ffi.Float>(count);
    if (_pdf.FPDFPageObj_GetDashArray(object, lengths, count) == 0) return '';
    return [
      for (final length in lengths.asTypedList(count))
        length.toStringAsFixed(1),
    ].join(' ');
  }
}
