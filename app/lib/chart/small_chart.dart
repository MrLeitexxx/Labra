import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'chart_session.dart';

/// A picture of the chart that is only made again if it changes. Drawing every
/// line of a large chart for each frame would make all movement slow.
class SmallChart extends StatefulWidget {
  const SmallChart(this.session, {super.key});

  final ChartSession session;

  @override
  State<SmallChart> createState() => _SmallChartState();
}

class _SmallChartState extends State<SmallChart> {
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
