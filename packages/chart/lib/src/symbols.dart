import 'chart.dart';
import 'symbol_data.dart';

/// The outline of the symbol for each colour of the palette, as SVG path data
/// in a square of 10 by 10.
///
/// Colours keep the symbol from their file. The others get one that isn't in
/// use yet: those with the most stitches get the plain shapes, and among those
/// the darkest get the first. Bizzilla does the same, so a chart from there
/// looks like its printout, also as an OXS file, which has no symbols.
List<String> symbolsOf(Chart chart) {
  final symbols = [for (final color in chart.palette) color.symbol];
  final used = symbols.toSet();
  final unused = [
    for (final (i, symbol) in symbolData.indexed)
      if (!used.contains(symbol)) (symbol, isPlain: i < plainSymbolCount),
  ];
  final counts = [
    for (final count in chart.count()) count.all.full + count.all.parts,
  ];
  final missing =
      [
        for (final (i, symbol) in symbols.indexed)
          if (symbol == null) i,
      ]..sort((a, b) {
        final byCount = counts[b] - counts[a];
        return byCount != 0 ? byCount : a - b;
      });
  int light(int i) {
    final color = chart.palette[i].color;
    return (color >> 16) + (color >> 8 & 0xff) + (color & 0xff);
  }

  int byDarkness(int a, int b) {
    final difference = light(a) - light(b);
    return difference != 0 ? difference : a - b;
  }

  final plain = unused.where((symbol) => symbol.isPlain).length;
  final order = [
    ...missing.take(plain).toList()..sort(byDarkness),
    ...missing.skip(plain).toList()..sort(byDarkness),
  ];
  for (final (at, i) in order.indexed) {
    // Nobody could tell this many apart anyway, so then they repeat.
    symbols[i] = at < unused.length
        ? unused[at].$1
        : symbolData[at % symbolData.length];
  }
  return symbols.cast();
}
