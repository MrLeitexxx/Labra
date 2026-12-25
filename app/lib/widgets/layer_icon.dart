import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../chart/chart_look.dart';
import '../l10n/app_localizations.dart';

/// A cross, a backstitch, or both, as in the view that it stands for.
class LayerIcon extends StatelessWidget {
  const LayerIcon(this.layers, {super.key});

  final LayerView layers;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(24),
    painter: _LayerPainter(
      layers,
      IconTheme.of(context).color ?? Theme.of(context).colorScheme.onSurface,
    ),
  );
}

class _LayerPainter extends CustomPainter {
  _LayerPainter(this.layers, this.color);

  final LayerView layers;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2.2;
    if (layers.hasCrosses) {
      paint.color = layers == LayerView.linesOverCrosses
          ? color.withValues(alpha: 0.35)
          : color;
      canvas
        ..drawLine(const Offset(7.5, 7.5), const Offset(16.5, 16.5), paint)
        ..drawLine(const Offset(16.5, 7.5), const Offset(7.5, 16.5), paint);
    }
    if (layers.hasLines) {
      // Stitches around it: two on each side.
      paint.color = color;
      for (var side = 0; side < 4; side++) {
        canvas
          ..drawLine(const Offset(3.5, 2.5), const Offset(9.5, 2.5), paint)
          ..drawLine(const Offset(14.5, 2.5), const Offset(20.5, 2.5), paint)
          ..translate(24, 0)
          ..rotate(pi / 2);
      }
    }
  }

  @override
  bool shouldRepaint(_LayerPainter old) =>
      old.layers != layers || old.color != color;
}

/// The four views, one tap apart.
class LayerSelector extends StatelessWidget {
  const LayerSelector({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final LayerView selected;
  final ValueChanged<LayerView> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final texts = AppLocalizations.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final layers in LayerView.values)
          Semantics(
            selected: layers == selected,
            inMutuallyExclusiveGroup: true,
            child: IconButton(
              tooltip: switch (layers) {
                LayerView.everything => texts.layerEverything,
                LayerView.crosses => texts.layerCrosses,
                LayerView.lines => texts.layerLines,
                LayerView.linesOverCrosses => texts.layerLinesOver,
              },
              isSelected: layers == selected,
              style: IconButton.styleFrom(
                backgroundColor: layers == selected
                    ? colors.secondaryContainer
                    : null,
                foregroundColor: layers == selected
                    ? colors.onSecondaryContainer
                    : colors.onSurfaceVariant,
              ),
              icon: LayerIcon(layers),
              onPressed: () => onSelected(layers),
            ),
          ),
      ],
    );
  }
}
