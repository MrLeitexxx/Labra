import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'chart_session.dart';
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
              _SmallChart(session),
              CustomPaint(painter: _FramePainter(position)),
            ],
          ),
        ),
      ),
    );
  }
}

/// A picture of the chart that is only made again if it changes. Drawing every
/// line of a large chart for each frame would make all movement slow.
class _SmallChart extends StatefulWidget {
  const _SmallChart(this.session);

  final ChartSession session;

  @override
  State<_SmallChart> createState() => _SmallChartState();
}

class _SmallChartState extends State<_SmallChart> {
  ui.Image? _image;
  Timer? _waiting;
  final _changes = ValueNotifier(0);
  late final _source = Listenable.merge([
    widget.session,
    widget.session.drawing,
  ]);

  @override
  void initState() {
    super.initState();
    _source.addListener(_onChange);
  }

  /// Waits for the end of quick changes, such as those of a slider.
  void _onChange() {
    _waiting?.cancel();
    _waiting = Timer(const Duration(milliseconds: 100), () {
      _forget();
      _changes.value++;
    });
  }

  void _forget() {
    _image?.dispose();
    _image = null;
  }

  @override
  void dispose() {
    _source.removeListener(_onChange);
    _waiting?.cancel();
    _changes.dispose();
    _forget();
    super.dispose();
  }

  ui.Image _make(int width, int height, double pixelRatio) {
    final chart = widget.session.chart;
    final recorder = ui.PictureRecorder();
    final (x, y) = (width / chart.width, height / chart.height);
    widget.session.drawing.paint(
      Canvas(recorder)..scale(x, y),
      Rect.largest,
      max(x, y) / pixelRatio,
      pixelRatio: pixelRatio,
      details: false,
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(width, height);
    picture.dispose();
    return image;
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _MapPainter(
      this,
      MediaQuery.devicePixelRatioOf(context),
      repaint: _changes,
    ),
  );
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.map, this.pixelRatio, {super.repaint});

  final _SmallChartState map;
  final double pixelRatio;

  @override
  void paint(Canvas canvas, Size size) {
    final width = (size.width * pixelRatio).ceil();
    final height = (size.height * pixelRatio).ceil();
    if (map._image case final image?
        when image.width != width || image.height != height) {
      map._forget();
    }
    final image = map._image ??= map._make(width, height, pixelRatio);
    final whole = Offset.zero & size;
    canvas
      ..drawShadow(Path()..addRect(whole), Colors.black, 3, false)
      ..drawImageRect(
        image,
        Offset.zero & Size(width.toDouble(), height.toDouble()),
        whole,
        Paint()..filterQuality = FilterQuality.low,
      );
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.map != map || old.pixelRatio != pixelRatio;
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
