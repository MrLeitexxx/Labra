import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'chart_session.dart';
import 'small_chart.dart';
import 'view_position.dart';

/// The whole chart in small, with a frame around what is on screen. Tap or
/// drag to go somewhere else.
class OverviewMap extends StatelessWidget {
  const OverviewMap({
    super.key,
    required this.session,
    required this.position,
    this.largest = 130,
  });

  final ChartSession session;
  final ViewPosition position;
  final double largest;

  @override
  Widget build(BuildContext context) {
    final chart = position.chartSize;
    final scale = largest / max(chart.width, chart.height);
    // Very long charts still need something to touch.
    final size = Size(
      max(32, chart.width * scale),
      max(32, chart.height * scale),
    );
    void goTo(Offset local) {
      final (x, y) = (local.dx / size.width, local.dy / size.height);
      position
        ..stop()
        ..animateTo(Offset(x * chart.width, y * chart.height), position.scale);
    }

    void drag(Offset local) {
      final (x, y) = (local.dx / size.width, local.dy / size.height);
      position.hold(
        Offset(x.clamp(0, 1) * chart.width, y.clamp(0, 1) * chart.height),
        position.viewSize.center(Offset.zero),
        position.scale,
      );
    }

    return Semantics(
      label: AppLocalizations.of(context).overview,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (details) => goTo(details.localPosition),
        onPanStart: (details) => drag(details.localPosition),
        onPanUpdate: (details) => drag(details.localPosition),
        child: SizedBox.fromSize(
          size: size,
          child: Stack(
            fit: StackFit.expand,
            children: [
              SmallChart(session),
              CustomPaint(painter: _FramePainter(position)),
            ],
          ),
        ),
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter(this.position) : super(repaint: position);

  final ViewPosition position;
  static const _color = Color(0xFF4A429E);

  @override
  void paint(Canvas canvas, Size size) {
    final whole = Offset.zero & size;
    final paint = Paint()..style = PaintingStyle.stroke;
    canvas.drawRect(whole, paint..color = Colors.black54);
    final (x, y) = (
      size.width / position.chartSize.width,
      size.height / position.chartSize.height,
    );
    final visible = position.visible;
    final part = Rect.fromLTRB(
      visible.left * x,
      visible.top * y,
      visible.right * x,
      visible.bottom * y,
    ).intersect(whole);
    // At least a few pixels, or it can't be seen in a large chart.
    final frame = Rect.fromCenter(
      center: part.center,
      width: max(8, part.width),
      height: max(8, part.height),
    );
    canvas
      ..drawRect(
        frame,
        paint
          ..color = Colors.white
          ..strokeWidth = 5,
      )
      ..drawRect(
        frame,
        paint
          ..color = _color
          ..strokeWidth = 2.5,
      );
  }

  @override
  bool shouldRepaint(_FramePainter old) => true;
}
