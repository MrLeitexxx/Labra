import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../chart/chart_look.dart';
import '../l10n/app_localizations.dart';

/// A cross, a backstitch, a bead, or several, as in the view that it stands for.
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
      paint.color = layers.isOverCrosses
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
    if (layers.isForBeads) {
      // Around the cross, as the backstitches are.
      paint
        ..color = color
        ..strokeWidth = 2;
      for (final at in const [
        Offset(4.5, 4.5),
        Offset(19.5, 4.5),
        Offset(4.5, 19.5),
        Offset(19.5, 19.5),
      ]) {
        canvas.drawCircle(at, 3, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_LayerPainter old) =>
      old.layers != layers || old.color != color;
}

/// The views, one tap apart.
class LayerSelector extends StatelessWidget {
  const LayerSelector({
    super.key,
    required this.views,
    required this.selected,
    required this.onSelected,
    this.buttonWidth = 48,
  });

  final List<LayerView> views;
  final LayerView selected;
  final ValueChanged<LayerView> onSelected;

  /// Less than 48 if there isn't enough room.
  final double buttonWidth;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final texts = AppLocalizations.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final layers in views)
          Semantics(
            selected: layers == selected,
            inMutuallyExclusiveGroup: true,
            child: IconButton(
              tooltip: switch (layers) {
                LayerView.everything => texts.layerEverything,
                LayerView.crosses => texts.layerCrosses,
                LayerView.lines => texts.layerLines,
                LayerView.linesOverCrosses => texts.layerLinesOver,
                LayerView.beads => texts.layerBeads,
                LayerView.beadsOverCrosses => texts.layerBeadsOver,
              },
              isSelected: layers == selected,
              style: IconButton.styleFrom(
                // Narrow ones are at least high enough for a finger.
                minimumSize: Size(
                  min(40, buttonWidth),
                  buttonWidth < 48 ? 48 : 40,
                ),
                padding: EdgeInsets.zero,
                tapTargetSize: buttonWidth < 48
                    ? MaterialTapTargetSize.shrinkWrap
                    : null,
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
