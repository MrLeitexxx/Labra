import 'dart:typed_data';

import 'package:chart/chart.dart';

import 'chart_look.dart';

/// Colours as `0xAARRGGBB`. An alpha of 0 means that it isn't drawn.
typedef Argb = int;

Argb opaque(int rgb) => 0xff000000 | rgb;

/// From [a] to [b], where [part] is 0 to 1.
Argb mix(Argb a, Argb b, double part) {
  int channel(int shift) {
    final from = a >> shift & 0xff, to = b >> shift & 0xff;
    return (from + (to - from) * part).round() << shift;
  }

  return channel(24) | channel(16) | channel(8) | channel(0);
}

/// How light a colour looks, from 0 to 255.
int lightness(Argb color) =>
    ((color >> 16 & 0xff) * 299 +
        (color >> 8 & 0xff) * 587 +
        (color & 0xff) * 114) ~/
    1000;

/// Black or white, whichever shows best on [color].
Argb inkOn(Argb color) => lightness(color) < 120 ? 0xffffffff : 0xff000000;

/// The colour of every kind of stitch in a [ChartLook], worked out once so
/// that drawing only has to look it up.
///
/// The place in each list is twice the position of the colour in the palette,
/// plus 1 if the stitch is done.
class StitchColors {
  factory StitchColors(Chart chart, ChartLook look) {
    final size = 2 * (chart.palette.length + 1);
    final result = StitchColors._(
      paper: look.isDark
          ? darkPaper
          : look.squares == SquareStyle.symbols
          ? 0xffffffff
          : opaque(chart.fabric.color),
      fill: Uint32List(size),
      far: Uint32List(size),
      ink: Uint32List(size),
      cross: Uint32List(size),
      line: Uint32List(size),
      knot: Uint32List(size),
      bead: Uint32List(size),
      isHighlighted: Uint8List(size),
    );
    for (var i = 0; i < size; i++) {
      result._workOut(chart, look, i);
    }
    return result;
  }

  StitchColors._({
    required this.paper,
    required this.fill,
    required this.far,
    required this.ink,
    required this.cross,
    required this.line,
    required this.knot,
    required this.bead,
    required this.isHighlighted,
  });

  static const darkPaper = 0xff26262b;

  /// The fabric.
  final Argb paper;

  /// Squares and part stitches.
  final Uint32List fill;

  /// The same from far away, where symbols can't be seen. Without colours, a
  /// square with a symbol is grey there, or the chart would look empty.
  final Uint32List far;

  /// Their symbols.
  final Uint32List ink;

  /// What goes over the symbols of done stitches, to cross them out.
  final Uint32List cross;
  final Uint32List line;

  final Uint32List knot;

  /// Beads, sequins and buttons.
  final Uint32List bead;
  final Uint8List isHighlighted;

  static int placeOf(int color, {required bool done}) =>
      2 * color + (done ? 1 : 0);

  void _workOut(Chart chart, ChartLook look, int place) {
    final number = place >> 1;
    final done = place.isOdd;
    fill[place] = far[place] = paper;
    if (number == 0) return;
    final color = chart.palette[number - 1];
    final thread = opaque(color.color);
    final matches =
        look.highlighted.contains(number) && !(look.onlyLeft && done);

    // What it looks like when nothing is highlighted.
    var square = look.squares == SquareStyle.symbols ? paper : thread;
    var symbol = look.squares == SquareStyle.colors ? 0 : inkOn(square);
    var stroke = switch (look.lineColors) {
      LineColors.thread => thread,
      LineColors.file => opaque(color.lineColor ?? color.color),
      LineColors.bright => _bright[(number - 1) % _bright.length],
    };
    // Dark lines and knots have no symbol that tells where they are.
    Argb visible(Argb color) =>
        look.isDark && lightness(color) < lightness(paper) + 50
        ? mix(color, 0xffffffff, 0.4)
        : color;
    stroke = visible(stroke);
    var tied = visible(thread), sewn = tied;
    var crossing = 0;
    if (done) {
      final pale = mix(
        thread,
        paper,
        look.squares == SquareStyle.symbols ? 0.45 : 0.7,
      );
      (square, symbol, crossing) = switch (look.done) {
        DoneStyle.faded => (pale, 0, 0),
        DoneStyle.filled => (thread, 0, 0),
        DoneStyle.crossed => (
          pale,
          _fade(symbol == 0 ? 0 : inkOn(pale), 0.6),
          _fade(inkOn(pale), 0.25),
        ),
        DoneStyle.hidden => (0, 0, 0),
      };
      // These have no symbol, so only a pale colour can tell what is done.
      final isHidden = look.done == DoneStyle.hidden;
      stroke = isHidden ? 0 : mix(stroke, paper, 0.7);
      tied = sewn = isHidden ? 0 : mix(thread, paper, 0.7);
    }

    final kinds = look.layers.kinds;
    final crossesCount = kinds.contains(StitchKind.full);
    final beadsCount = kinds.contains(StitchKind.bead);
    if (matches) {
      isHighlighted[place] = 1;
      final bright = opaque(look.highlightColor);
      // Someone who highlights everything still wants to see what is left.
      final light = done ? mix(bright, paper, 0.6) : bright;
      stroke = light;
      if (beadsCount) sewn = light;
      if (crossesCount) {
        square = tied = light;
        symbol = look.squares == SquareStyle.colors || done ? 0 : inkOn(square);
        crossing = done ? _fade(inkOn(light), 0.25) : 0;
      }
    } else if (look.isHighlighting) {
      stroke = _rest(stroke, look);
      if (beadsCount) sewn = _rest(sewn, look);
      if (crossesCount) {
        square = _rest(square, look);
        symbol = _rest(symbol, look);
        crossing = _rest(crossing, look);
        tied = _rest(tied, look);
      }
    }
    if (look.layers.isOverCrosses) {
      if (square >> 24 != 0) square = mix(square, paper, look.fading);
      symbol = _fade(symbol, look.fading);
      crossing = _fade(crossing, look.fading);
      if (tied >> 24 != 0) tied = mix(tied, paper, look.fading);
      if (!beadsCount && sewn >> 24 != 0) sewn = mix(sewn, paper, look.fading);
    }
    fill[place] = square;
    far[place] = square == paper && symbol >> 24 != 0
        ? mix(paper, opaque(symbol & 0xffffff), 0.4 * (symbol >> 24) / 255)
        : square;
    ink[place] = symbol;
    cross[place] = crossing;
    line[place] = stroke;
    knot[place] = tied;
    bead[place] = sewn;
  }

  Argb _rest(Argb color, ChartLook look) {
    if (color >> 24 == 0) return 0;
    switch (look.rest) {
      case RestStyle.faded:
        // What can be seen through stays that way.
        return mix(color, paper & 0xffffff | color & 0xff000000, look.fading);
      case RestStyle.gray:
        final gray = lightness(color);
        return mix(
          color & 0xff000000 | gray << 16 | gray << 8 | gray,
          paper & 0xffffff | color & 0xff000000,
          look.fading,
        );
      case RestStyle.hidden:
        return 0;
    }
  }

  /// Symbols are drawn on top of colours that fade too, so they get thinner
  /// instead of closer to the paper.
  static Argb _fade(Argb color, double part) =>
      ((color >> 24) * (1 - part)).round() << 24 | color & 0xffffff;

  /// Easy to tell apart, and all of them bright enough to see on black.
  static const List<Argb> _bright = [
    0xffff3b30, 0xff00c8ff, 0xffffd400, 0xff34e05a, 0xffff5ce1, 0xffff9500, //
    0xff7d8bff, 0xff00e5c0, 0xffc6ff3d, 0xffff8fa3, 0xffb47dff, 0xffffc08a,
  ];
}
