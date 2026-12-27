import 'dart:convert';
import 'dart:typed_data';

/// Writes small PDFs with charts, in a few of the ways that programs do it.
/// All positions are in points from the top left corner.
class PdfMaker {
  final _pages = <StringBuffer>[];
  final _pictures = <(int width, int height, Uint8List rgb)>[];

  static const width = 595, height = 842;

  void page() => _pages.add(StringBuffer());

  void _add(String line) => _pages.last.writeln(line);

  static String _color(int color) =>
      '${(color >> 16) / 255} ${(color >> 8 & 0xff) / 255} '
      '${(color & 0xff) / 255}';

  /// Text that starts at [x] and stands on [y].
  void text(double x, double y, String text, {double size = 9}) => _add(
    'BT /F1 $size Tf 0 0 0 rg $x ${height - y} Td '
    '(${text.replaceAllMapped(RegExp(r'[()\\]'), (m) => '\\${m[0]}')}) Tj ET',
  );

  /// A symbol of the font Zapf Dingbats around [x], [y].
  void symbol(double x, double y, String letter, {double size = 7}) => _add(
    'BT /F2 $size Tf 0 0 0 rg ${x - size * .4} ${height - y - size * .35} Td '
    '($letter) Tj ET',
  );

  void box(double x, double y, double w, double h, int color) =>
      _add('${_color(color)} rg $x ${height - y - h} $w $h re f');

  void line(
    double x1,
    double y1,
    double x2,
    double y2, {
    double width = .3,
    int color = 0x808080,
  }) => _add(
    '${_color(color)} RG $width w $x1 ${height - y1} m '
    '$x2 ${height - y2} l S',
  );

  /// The edges of many squares, drawn at once.
  void frames(List<(double x, double y, double size)> all, int color) {
    final squares = [
      for (final (x, y, size) in all) '$x ${height - y - size} $size $size re',
    ];
    _add('${_color(color)} RG .5 w ${squares.join(' ')} S');
  }

  /// A picture of [w] by [h] pixels, in the given place.
  void picture(
    double x,
    double y,
    double width,
    double height,
    int w,
    int h,
    int Function(int x, int y) colorAt,
  ) {
    final rgb = BytesBuilder();
    for (var v = 0; v < h; v++) {
      for (var u = 0; u < w; u++) {
        final color = colorAt(u, v);
        rgb.add([color >> 16, color >> 8 & 0xff, color & 0xff]);
      }
    }
    _pictures.add((w, h, rgb.takeBytes()));
    _add(
      'q $width 0 0 $height $x ${PdfMaker.height - y - height} cm '
      '/P${_pictures.length - 1} Do Q',
    );
  }

  Uint8List build() {
    final out = BytesBuilder();
    final places = <int>[];
    void write(String text) => out.add(latin1.encode(text));
    void object(String about, [List<int>? stream]) {
      places.add(out.length);
      write('${places.length} 0 obj\n$about\n');
      if (stream != null) {
        write('stream\n');
        out.add(stream);
        write('\nendstream\n');
      }
      write('endobj\n');
    }

    final firstPage = 5 + _pictures.length;
    write('%PDF-1.4\n');
    object('<< /Type /Catalog /Pages 2 0 R >>');
    object(
      '<< /Type /Pages /Count ${_pages.length} /Kids '
      '[${[for (var i = 0; i < _pages.length; i++) '${firstPage + i * 2} 0 R'].join(' ')}] >>',
    );
    for (final font in ['Helvetica', 'ZapfDingbats']) {
      object('<< /Type /Font /Subtype /Type1 /BaseFont /$font >>');
    }
    for (final (w, h, rgb) in _pictures) {
      object(
        '<< /Type /XObject /Subtype /Image /Width $w /Height $h '
        '/ColorSpace /DeviceRGB /BitsPerComponent 8 /Length ${rgb.length} >>',
        rgb,
      );
    }
    for (final (i, page) in _pages.indexed) {
      object(
        '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 $width $height] '
        '/Contents ${firstPage + i * 2 + 1} 0 R /Resources << '
        '/Font << /F1 3 0 R /F2 4 0 R >> /XObject << '
        '${[for (var p = 0; p < _pictures.length; p++) '/P$p ${5 + p} 0 R'].join(' ')}'
        ' >> >> >>',
      );
      final content = latin1.encode('$page');
      object('<< /Length ${content.length} >>', content);
    }
    final table = out.length;
    write('xref\n0 ${places.length + 1}\n0000000000 65535 f \n');
    for (final place in places) {
      write('${'$place'.padLeft(10, '0')} 00000 n \n');
    }
    write(
      'trailer\n<< /Size ${places.length + 1} /Root 1 0 R >>\n'
      'startxref\n$table\n%%EOF\n',
    );
    return out.takeBytes();
  }
}

/// One of the threads in a [ChartPdf].
class PdfThread {
  const PdfThread(this.code, this.name, this.letter, this.color);

  final String code, name;

  /// Its symbol in Zapf Dingbats.
  final String letter;
  final int color;
}

const threads = [
  PdfThread('310', 'Black', 'l', 0x000000),
  PdfThread('321', 'Red', 's', 0xc72b3b),
  PdfThread('702', 'Kelly Green', 'u', 0x47a72f),
];

/// 0 for an empty square, or the number of the thread. Every row and column has
/// something, and no part looks like another one.
int threadAt(int x, int y) => switch ((x * x + 3 * y * y + x * y) % 7) {
  0 || 1 => 1,
  2 || 3 => 2,
  4 => 3,
  _ => x % 11 == 0 || y % 13 == 0 ? 3 : 0,
};

enum PdfLook { symbols, colors }

extension ChartPdf on PdfMaker {
  /// The squares from [column], [row] on, with the grid and its numbers.
  /// Gives the place of the first one.
  (double, double) chart({
    int column = 0,
    int row = 0,
    required int columns,
    required int rows,
    double pitch = 9,
    PdfLook look = PdfLook.symbols,
    int Function(int x, int y) at = threadAt,
  }) {
    const left = 60.0, top = 80.0;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < columns; c++) {
        final thread = at(column + c, row + r);
        if (thread == 0) continue;
        final x = left + c * pitch, y = top + r * pitch;
        if (look == PdfLook.colors) {
          box(x, y, pitch, pitch, threads[thread - 1].color);
        } else {
          symbol(x + pitch / 2, y + pitch / 2, threads[thread - 1].letter);
        }
      }
    }
    for (var c = 0; c <= columns; c++) {
      final isTenth = (column + c) % 10 == 0;
      line(
        left + c * pitch,
        top,
        left + c * pitch,
        top + rows * pitch,
        width: isTenth ? 1 : .3,
      );
      if (isTenth && column + c > 0) {
        text(left + c * pitch - 4, top - 4, '${column + c}', size: 7);
      }
    }
    for (var r = 0; r <= rows; r++) {
      final isTenth = (row + r) % 10 == 0;
      line(
        left,
        top + r * pitch,
        left + columns * pitch,
        top + r * pitch,
        width: isTenth ? 1 : .3,
      );
      if (isTenth && row + r > 0) {
        text(left - 14, top + r * pitch + 3, '${row + r}', size: 7);
      }
    }
    return (left, top);
  }

  /// The list of [own] threads, from [y] on.
  void list({
    double y = 100,
    PdfLook look = PdfLook.symbols,
    List<PdfThread> own = threads,
    Map<String, int> counts = const {},
  }) {
    text(60, y, 'Symbol');
    text(110, y, 'DMC');
    text(160, y, 'Name');
    if (counts.isNotEmpty) text(300, y, 'Stitches');
    for (final (i, thread) in own.indexed) {
      final line = y + 20 + i * 16;
      if (look == PdfLook.colors) {
        box(65, line - 9, 12, 12, thread.color);
      } else {
        symbol(70, line - 3, thread.letter);
      }
      text(110, line, thread.code);
      text(160, line, thread.name);
      if (counts[thread.code] case final count?) text(300, line, '$count');
    }
  }
}
