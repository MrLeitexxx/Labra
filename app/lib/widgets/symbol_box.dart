import 'package:material_ui/material_ui.dart';

import '../chart/stitch_colors.dart';

/// The symbol of a thread, on its colour.
class SymbolBox extends StatelessWidget {
  const SymbolBox({
    super.key,
    required this.symbol,
    required this.color,
    this.size = 32,
  });

  /// In a square of 10 by 10.
  final Path symbol;

  /// Written as `0xRRGGBB`.
  final int color;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(4),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: CustomPaint(painter: _SymbolPainter(symbol, opaque(color))),
      ),
    ),
  );
}

class _SymbolPainter extends CustomPainter {
  _SymbolPainter(this.symbol, this.color);

  final Path symbol;
  final int color;

  @override
  void paint(Canvas canvas, Size size) => canvas
    ..drawRect(Offset.zero & size, Paint()..color = Color(color))
    // Smaller than on the chart. Some symbols are nearly a whole square, and
    // would hide the colour.
    ..translate(size.width * 0.14, size.height * 0.14)
    ..scale(size.width * 0.72 / 10)
    ..drawPath(symbol, Paint()..color = Color(inkOn(color)));

  @override
  bool shouldRepaint(_SymbolPainter old) =>
      old.symbol != symbol || old.color != color;
}
