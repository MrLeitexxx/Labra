import 'dart:ffi' as ffi;
import 'dart:io';
import 'dart:math';

import 'package:ffi/ffi.dart';
import 'package:pdfium_dart/pdfium_dart.dart';

/// One symbol-like thing on the page: a character, a filled shape or a picture.
class Item {
  Item(
    this.key,
    this.left,
    this.bottom,
    this.right,
    this.top,
    this.color, {
    this.text,
  });

  /// The same for things that look the same.
  final String key;
  final double left, bottom, right, top;
  final int color;
  final String? text;

  double get x => (left + right) / 2;
  double get y => (bottom + top) / 2;
  double get width => right - left;
  double get height => top - bottom;
}

/// A straight piece of a drawn line, or a thin filled bar.
class Segment {
  Segment(this.x1, this.y1, this.x2, this.y2, this.width, this.color);
  final double x1, y1, x2, y2, width;
  final int color;
}

class PageItems {
  final chars = <Item>[];
  final shapes = <Item>[];
  final pictures = <Item>[];

  /// Filled rectangles, such as the coloured squares behind the symbols.
  final boxes = <Item>[];
  final segments = <Segment>[];
  double width = 0, height = 0;
}

typedef _Matrix = (double, double, double, double, double, double);

(double, double) _apply(_Matrix m, double x, double y) =>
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

class PdfFile {
  PdfFile(String path) {
    if (!_started) pdf.FPDF_InitLibrary();
    _started = true;
    final bytes = File(path).readAsBytesSync();
    _data = malloc<ffi.Uint8>(bytes.length)
      ..asTypedList(bytes.length).setAll(0, bytes);
    _document = pdf.FPDF_LoadMemDocument64(
      _data.cast(),
      bytes.length,
      ffi.nullptr,
    );
    if (_document == ffi.nullptr) {
      throw FormatException('PDFium error ${pdf.FPDF_GetLastError()}');
    }
  }

  static final pdf = getPdfium();
  static var _started = false;
  late final ffi.Pointer<ffi.Uint8> _data;
  late final FPDF_DOCUMENT _document;
  FPDF_DOCUMENT get document => _document;

  int get pageCount => pdf.FPDF_GetPageCount(_document);

  PageItems read(int index) {
    final page = pdf.FPDF_LoadPage(_document, index);
    final result = PageItems()
      ..width = pdf.FPDF_GetPageWidthF(page)
      ..height = pdf.FPDF_GetPageHeightF(page);
    using((arena) {
      _characters(page, result, arena);
      const plain = (1.0, 0.0, 0.0, 1.0, 0.0, 0.0);
      for (var i = 0; i < pdf.FPDFPage_CountObjects(page); i++) {
        _object(pdf.FPDFPage_GetObject(page, i), plain, result, arena, 0);
      }
    });
    pdf.FPDF_ClosePage(page);
    return result;
  }

  void _characters(FPDF_PAGE page, PageItems result, Arena arena) {
    final text = pdf.FPDFText_LoadPage(page);
    final box = arena<ffi.Double>(4);
    final name = arena<ffi.Uint8>(256);
    final flags = arena<ffi.Int>();
    final rgba = arena<ffi.UnsignedInt>(4);
    for (var i = 0; i < pdf.FPDFText_CountChars(text); i++) {
      if (pdf.FPDFText_IsGenerated(text, i) == 1) continue;
      final code = pdf.FPDFText_GetUnicode(text, i);
      if (code == 0 || code == 32 || code == 10 || code == 13) continue;
      if (pdf.FPDFText_GetCharBox(text, i, box, box + 1, box + 2, box + 3) ==
          0) {
        continue;
      }
      final length = pdf.FPDFText_GetFontInfo(text, i, name.cast(), 256, flags);
      final font = String.fromCharCodes(
        name.asTypedList(max(0, min(length, 256) - 1)),
      );
      pdf.FPDFText_GetFillColor(text, i, rgba, rgba + 1, rgba + 2, rgba + 3);
      result.chars.add(
        Item(
          '$font ${code.toRadixString(16)}',
          box[0],
          box[2],
          box[1],
          box[3],
          rgba[0] << 16 | rgba[1] << 8 | rgba[2],
          text: String.fromCharCode(code),
        ),
      );
    }
    pdf.FPDFText_ClosePage(text);
  }

  _Matrix _matrix(FPDF_PAGEOBJECT object, Arena arena) {
    final m = arena<FS_MATRIX>();
    if (pdf.FPDFPageObj_GetMatrix(object, m) == 0) return (1, 0, 0, 1, 0, 0);
    return (m.ref.a, m.ref.b, m.ref.c, m.ref.d, m.ref.e, m.ref.f);
  }

  void _object(
    FPDF_PAGEOBJECT object,
    _Matrix outer,
    PageItems result,
    Arena arena,
    int depth,
  ) {
    switch (pdf.FPDFPageObj_GetType(object)) {
      case 2:
        using(
          (a) => _path(object, _join(_matrix(object, a), outer), result, a),
        );
      case 3:
        using(
          (a) => _picture(object, _join(_matrix(object, a), outer), result, a),
        );
      case 5 when depth < 8:
        final inner = _join(_matrix(object, arena), outer);
        for (var i = 0; i < pdf.FPDFFormObj_CountObjects(object); i++) {
          _object(
            pdf.FPDFFormObj_GetObject(object, i),
            inner,
            result,
            arena,
            depth + 1,
          );
        }
    }
  }

  void _picture(
    FPDF_PAGEOBJECT object,
    _Matrix m,
    PageItems result,
    Arena arena,
  ) {
    final corners = [
      for (final (x, y) in const [
        (0.0, 0.0),
        (1.0, 0.0),
        (0.0, 1.0),
        (1.0, 1.0),
      ])
        _apply(m, x, y),
    ];
    final size = pdf.FPDFImageObj_GetImageDataRaw(object, ffi.nullptr, 0);
    final bytes = arena<ffi.Uint8>(max(1, size));
    pdf.FPDFImageObj_GetImageDataRaw(object, bytes.cast(), size);
    var hash = 17;
    for (final b in bytes.asTypedList(size)) {
      hash = (hash * 31 + b) & 0xffffffffffff;
    }
    result.pictures.add(
      Item(
        'picture $size $hash',
        corners.map((c) => c.$1).reduce(min),
        corners.map((c) => c.$2).reduce(min),
        corners.map((c) => c.$1).reduce(max),
        corners.map((c) => c.$2).reduce(max),
        0,
      ),
    );
  }

  void _path(FPDF_PAGEOBJECT object, _Matrix m, PageItems result, Arena arena) {
    final fill = arena<ffi.Int>(), stroke = arena<ffi.Int>();
    pdf.FPDFPath_GetDrawMode(object, fill, stroke);
    if (fill.value == 0 && stroke.value == 0) return;
    final rgba = arena<ffi.UnsignedInt>(4);
    final number = arena<ffi.Float>(2);
    int color(bool line) {
      (line ? pdf.FPDFPageObj_GetStrokeColor : pdf.FPDFPageObj_GetFillColor)(
        object,
        rgba,
        rgba + 1,
        rgba + 2,
        rgba + 3,
      );
      return rgba[0] << 16 | rgba[1] << 8 | rgba[2];
    }

    final contours = <List<(double, double)>>[];
    var curves = 0;
    for (var i = 0; i < pdf.FPDFPath_CountSegments(object); i++) {
      final segment = pdf.FPDFPath_GetPathSegment(object, i);
      pdf.FPDFPathSegment_GetPoint(segment, number, number + 1);
      final point = _apply(m, number[0], number[1]);
      switch (pdf.FPDFPathSegment_GetType(segment)) {
        case 2:
          contours.add([point]);
        case 0:
          contours.last.add(point);
        default:
          curves++;
          contours.last.add(point);
      }
      if (pdf.FPDFPathSegment_GetClose(segment) != 0 &&
          contours.last.first != contours.last.last) {
        contours.last.add(contours.last.first);
      }
    }
    contours.removeWhere((c) => c.length < 2);
    if (contours.isEmpty) return;
    final scale = sqrt((m.$1 * m.$4 - m.$2 * m.$3).abs());

    if (stroke.value != 0) {
      pdf.FPDFPageObj_GetStrokeWidth(object, number);
      final width = number[0] * scale;
      if (curves == 0) {
        final c = color(true);
        for (final contour in contours) {
          for (var i = 1; i < contour.length; i++) {
            final (x1, y1) = contour[i - 1];
            final (x2, y2) = contour[i];
            if (x1 != x2 || y1 != y2) {
              result.segments.add(Segment(x1, y1, x2, y2, width, c));
            }
          }
        }
      }
    }

    final points = contours.expand((c) => c);
    final left = points.map((p) => p.$1).reduce(min);
    final right = points.map((p) => p.$1).reduce(max);
    final bottom = points.map((p) => p.$2).reduce(min);
    final top = points.map((p) => p.$2).reduce(max);
    final w = right - left, h = top - bottom;
    if (fill.value != 0 && contours.length == 1 && curves == 0) {
      // A thin bar is a line; any other rectangle is a box.
      final straight = contours.single.every(
        (p) =>
            ((p.$1 - left).abs() < .01 || (p.$1 - right).abs() < .01) &&
            ((p.$2 - bottom).abs() < .01 || (p.$2 - top).abs() < .01),
      );
      if (straight) {
        if (min(w, h) < 2 && max(w, h) > 8 * min(w, h)) {
          final (x, y) = ((left + right) / 2, (bottom + top) / 2);
          result.segments.add(
            w > h
                ? Segment(left, y, right, y, h, color(false))
                : Segment(x, bottom, x, top, w, color(false)),
          );
        } else {
          result.boxes.add(Item('box', left, bottom, right, top, color(false)));
        }
        return;
      }
    }
    // What it looks like: its points in tenths of its own size, and how it is
    // drawn. Rounded, because each copy of a symbol is a little different.
    final size = max(max(w, h), .001);
    final shape = [
      for (final contour in contours)
        [
          for (final (x, y) in contour)
            '${((x - left) / size * 10).round()},${((y - bottom) / size * 10).round()}',
        ].join(' '),
    ].join('/');
    result.shapes.add(
      Item(
        '${fill.value != 0 ? 'fill' : 'line'} ${size.toStringAsFixed(0)} $shape',
        left,
        bottom,
        right,
        top,
        color(fill.value == 0),
      ),
    );
  }
}
