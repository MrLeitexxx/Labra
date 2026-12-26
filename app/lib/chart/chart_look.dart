import 'package:chart/chart.dart';
import 'package:flutter/foundation.dart';

/// What a square shows.
enum SquareStyle { colorsAndSymbols, symbols, colors }

/// Crosses and backstitches, apart or together.
enum LayerView {
  everything,
  crosses,
  lines,

  /// Backstitch over faded crosses.
  linesOverCrosses;

  /// The stitches that this view is for. Only these can be highlighted, and
  /// later marked, so that nobody marks a cross by accident here.
  Set<StitchKind> get kinds => switch (this) {
    everything => const {...StitchKind.values},
    crosses => const {StitchKind.full, StitchKind.part, StitchKind.ornament},
    lines || linesOverCrosses => const {StitchKind.line},
  };

  bool get hasCrosses => this != lines;
  bool get hasOnlyLines => this == lines || this == linesOverCrosses;
  bool get hasLines => this != crosses;
}

/// What happens to stitches that aren't highlighted.
enum RestStyle { faded, gray, hidden }

/// How stitches look that are done.
enum DoneStyle {
  /// A pale colour without a symbol.
  faded,

  /// The colour of the thread without a symbol, as on the fabric.
  filled,

  /// A pale colour, and a cross over the symbol.
  crossed,
  hidden,
}

enum LineColors {
  /// As the thread.
  thread,

  /// As the designer drew them.
  file,

  /// A bright colour for each thread, to stand out on dark crosses.
  bright,
}

/// How the user wants to see a chart.
@immutable
class ChartLook {
  const ChartLook({
    this.squares = SquareStyle.colorsAndSymbols,
    this.layers = LayerView.everything,
    this.highlighted = const {},
    this.highlightColor = 0xffe600,
    this.rest = RestStyle.faded,
    this.fading = 0.75,
    this.onlyLeft = true,
    this.done = DoneStyle.faded,
    this.lineColors = LineColors.thread,
    this.showParts = true,
    this.showOrnaments = true,
    this.showCenter = true,
    this.showMap = true,
  });

  final SquareStyle squares;
  final LayerView layers;

  /// Positions in the palette, counted from 1. Empty if nothing is.
  final Set<int> highlighted;

  /// Written as `0xRRGGBB`.
  final int highlightColor;
  final RestStyle rest;

  /// How much the rest fades, from 0 to 1.
  final double fading;

  /// Doesn't highlight what is done.
  final bool onlyLeft;
  final DoneStyle done;
  final LineColors lineColors;
  final bool showParts, showOrnaments, showCenter, showMap;

  bool get isHighlighting => highlighted.isNotEmpty;

  /// The kinds of stitches that can be seen, and aren't only faded.
  Set<StitchKind> get kinds => {
    for (final kind in layers.kinds)
      if (switch (kind) {
        StitchKind.part => showParts,
        StitchKind.ornament => showOrnaments,
        _ => true,
      })
        kind,
  };

  ChartLook copyWith({
    SquareStyle? squares,
    LayerView? layers,
    Set<int>? highlighted,
    int? highlightColor,
    RestStyle? rest,
    double? fading,
    bool? onlyLeft,
    DoneStyle? done,
    LineColors? lineColors,
    bool? showParts,
    bool? showOrnaments,
    bool? showCenter,
    bool? showMap,
  }) => ChartLook(
    squares: squares ?? this.squares,
    layers: layers ?? this.layers,
    highlighted: highlighted ?? this.highlighted,
    highlightColor: highlightColor ?? this.highlightColor,
    rest: rest ?? this.rest,
    fading: fading ?? this.fading,
    onlyLeft: onlyLeft ?? this.onlyLeft,
    done: done ?? this.done,
    lineColors: lineColors ?? this.lineColors,
    showParts: showParts ?? this.showParts,
    showOrnaments: showOrnaments ?? this.showOrnaments,
    showCenter: showCenter ?? this.showCenter,
    showMap: showMap ?? this.showMap,
  );

  /// What someone likes for every chart. What is highlighted, and the view,
  /// belong to one chart.
  Map<String, Object?> get taste => {
    'squares': squares.name,
    'highlightColor': highlightColor,
    'rest': rest.name,
    'fading': fading,
    'onlyLeft': onlyLeft,
    'done': done.name,
    'lineColors': lineColors.name,
    'showCenter': showCenter,
    'showMap': showMap,
  };

  /// This look with another [taste]. Leaves out what makes no sense, since a
  /// newer version of the app may have written it.
  ChartLook withTaste(Object? json) {
    if (json is! Map<String, Object?>) return this;
    T? named<T extends Enum>(List<T> values, String key) =>
        values.asNameMap()[json[key]];
    T? get<T>(String key) => json[key] is T ? json[key] as T : null;
    return copyWith(
      squares: named(SquareStyle.values, 'squares'),
      highlightColor: switch (get<int>('highlightColor')) {
        final color? => color & 0xffffff,
        null => null,
      },
      rest: named(RestStyle.values, 'rest'),
      fading: get<num>('fading')?.toDouble().clamp(0.2, 0.95),
      onlyLeft: get<bool>('onlyLeft'),
      done: named(DoneStyle.values, 'done'),
      lineColors: named(LineColors.values, 'lineColors'),
      showCenter: get<bool>('showCenter'),
      showMap: get<bool>('showMap'),
    );
  }
}
