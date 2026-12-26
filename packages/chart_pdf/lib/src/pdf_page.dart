import 'dart:math';

/// What a symbol-like thing on a page is made of.
enum MarkKind { char, fill, stroke, picture }

/// One symbol-like thing on a page: a character, a drawn shape or a picture.
///
/// All positions are in points from the top left corner, as the page is shown.
class Mark {
  Mark({
    required this.kind,
    required this.shape,
    required this.size,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
    required this.color,
    this.text,
    this.font = '',
    this.path = -1,
    this.baseline = 0,
  });

  final MarkKind kind;

  /// The same number for things of the same form, whatever their size.
  final int shape;

  /// The font size of a character, or the longest side of anything else.
  final double size;
  final double left, top, right, bottom;
  final int color;

  /// The character that this is.
  final String? text;
  final String font;

  /// The [Stroke]s that were drawn together with this have the same number.
  final int path;

  /// The line that a character stands on.
  final double baseline;

  double get x => (left + right) / 2;
  double get y => (top + bottom) / 2;
  double get width => right - left;
  double get height => bottom - top;
}

/// A filled rectangle, such as the colour behind a symbol.
class Box {
  Box(this.left, this.top, this.right, this.bottom, this.color);

  final double left, top, right, bottom;
  final int color;

  double get x => (left + right) / 2;
  double get y => (top + bottom) / 2;
  double get width => right - left;
  double get height => bottom - top;
}

/// A straight piece of a drawn line, or a thin filled bar.
class Stroke {
  Stroke(
    this.x1,
    this.y1,
    this.x2,
    this.y2, {
    required this.width,
    required this.color,
    this.dash = '',
    this.path = -1,
  });

  final double x1, y1, x2, y2, width;
  final int color;

  /// Lengths of the dashes and gaps. Empty for a whole line.
  final String dash;

  /// Pieces that were drawn together have the same number.
  final int path;

  double get length => sqrt((x2 - x1) * (x2 - x1) + (y2 - y1) * (y2 - y1));
}

class PdfPage {
  PdfPage(this.index, this.width, this.height);

  /// Counted from 0.
  final int index;
  final double width, height;

  final marks = <Mark>[];
  final boxes = <Box>[];
  final strokes = <Stroke>[];

  Iterable<Mark> get chars => marks.where((m) => m.kind == MarkKind.char);
}

/// Part of a page as pixels, each `0xRRGGBB`.
class Pixels {
  Pixels(this.width, this.height, this.colors);

  final int width, height;
  final List<int> colors;

  int at(int x, int y) => colors[y * width + x];

  /// A piece of it, which has to be inside.
  Pixels cut(int left, int top, int width, int height) =>
      Pixels(width, height, [
        for (var y = top; y < top + height; y++)
          ...colors.getRange(
            y * this.width + left,
            y * this.width + left + width,
          ),
      ]);
}
