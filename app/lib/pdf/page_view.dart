import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:chart_pdf/chart_pdf.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// A page of a PDF that can be moved and made larger.
class PdfPageView extends StatefulWidget {
  const PdfPageView({
    super.key,
    required this.reader,
    required this.page,
    this.area,
    this.columns,
    this.rows,
    this.onChange,
    this.onChangeEnd,
  });

  final PdfReader reader;

  /// Counted from 0.
  final int page;

  /// The place of the chart in points, with handles to change it.
  final Rect? area;

  /// How many squares the area has, to show the lines between them.
  final int? columns, rows;
  final ValueChanged<Rect>? onChange;
  final VoidCallback? onChangeEnd;

  @override
  State<PdfPageView> createState() => _PdfPageViewState();
}

class _PdfPageViewState extends State<PdfPageView> {
  final _view = TransformationController();
  ui.Image? _picture;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(PdfPageView old) {
    super.didUpdateWidget(old);
    if (old.page == widget.page && old.reader == widget.reader) return;
    _view.value = Matrix4.identity();
    _picture?.dispose();
    _picture = null;
    unawaited(_load());
  }

  @override
  void dispose() {
    _picture?.dispose();
    _view.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final page = widget.page;
    final (width, height) = widget.reader.pages[page];
    // Enough to read a small symbol, and not too much for a phone.
    final scale = min(4.0, 2400 / max(width, height));
    final w = max(1, (width * scale).floor());
    final h = max(1, (height * scale).floor());
    final ui.Image picture;
    try {
      final pixels = await widget.reader.draw(page, 0, 0, w, h, scale);
      final buffer = await ui.ImmutableBuffer.fromUint8List(pixels);
      final about = ui.ImageDescriptor.raw(
        buffer,
        width: w,
        height: h,
        pixelFormat: ui.PixelFormat.rgba8888,
      );
      final codec = await about.instantiateCodec();
      picture = (await codec.getNextFrame()).image;
      codec.dispose();
      about.dispose();
      buffer.dispose();
    } on Exception {
      // The PDF was closed, or this page is damaged.
      return;
    }
    if (!mounted || page != widget.page) return picture.dispose();
    setState(() => _picture = picture);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, room) {
      final (width, height) = widget.reader.pages[widget.page];
      // Some room around it, so that the handles can be reached.
      const margin = 28.0;
      final fit = max(
        .01,
        min(
          (room.maxWidth - 2 * margin) / width,
          (room.maxHeight - 2 * margin) / height,
        ),
      );
      final left = (room.maxWidth - width * fit) / 2;
      final top = (room.maxHeight - height * fit) / 2;
      final area = widget.area;
      return ClipRect(
        child: InteractiveViewer(
          transformationController: _view,
          maxScale: 20,
          child: SizedBox(
            width: room.maxWidth,
            height: room.maxHeight,
            child: Stack(
              children: [
                Positioned(
                  left: left,
                  top: top,
                  width: width * fit,
                  height: height * fit,
                  child: ColoredBox(
                    color: Colors.white,
                    child: _picture == null
                        ? const Center(child: CircularProgressIndicator())
                        : RawImage(
                            image: _picture,
                            fit: BoxFit.fill,
                            filterQuality: FilterQuality.medium,
                          ),
                  ),
                ),
                if (area != null)
                  AnimatedBuilder(
                    animation: _view,
                    builder: (context, _) => _overlay(
                      context,
                      Rect.fromLTRB(
                        left + area.left * fit,
                        top + area.top * fit,
                        left + area.right * fit,
                        top + area.bottom * fit,
                      ),
                      fit,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _overlay(BuildContext context, Rect shown, double fit) {
    final zoom = _view.value.getMaxScaleOnAxis();
    final color = Theme.of(context).colorScheme.primary;
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _AreaPainter(
                shown,
                color,
                zoom,
                widget.columns,
                widget.rows,
              ),
            ),
          ),
        ),
        if (widget.onChange != null)
          for (final isLeft in [true, false])
            for (final isTop in [true, false])
              _handle(shown, isLeft, isTop, zoom, fit, color),
      ],
    );
  }

  /// A round handle a little outside of a corner, so that the finger isn't on
  /// what it points at. It stays the same size on the screen.
  Widget _handle(
    Rect shown,
    bool isLeft,
    bool isTop,
    double zoom,
    double fit,
    Color color,
  ) {
    final size = 48 / zoom;
    final x = isLeft ? shown.left : shown.right;
    final y = isTop ? shown.top : shown.bottom;
    return Positioned(
      left: isLeft ? x - size * .85 : x - size * .15,
      top: isTop ? y - size * .85 : y - size * .15,
      width: size,
      height: size,
      child: RawGestureDetector(
        key: ValueKey((isLeft, isTop)),
        behavior: HitTestBehavior.opaque,
        gestures: {
          _HandleGesture: GestureRecognizerFactoryWithHandlers<_HandleGesture>(
            _HandleGesture.new,
            (gesture) => gesture
              ..onUpdate = ((details) =>
                  _move(isLeft, isTop, details.delta / fit))
              ..onEnd = ((_) {
                _area = null;
                widget.onChangeEnd?.call();
              })
              ..onCancel = (() => _area = null),
          ),
        },
        child: Center(
          child: Container(
            width: size * .5,
            height: size * .5,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2 / zoom),
            ),
          ),
        ),
      ),
    );
  }

  /// Where the handles are now. There can be several movements before the
  /// widget gets the new place.
  Rect? _area;

  void _move(bool isLeft, bool isTop, Offset by) {
    final area = _area ?? widget.area!;
    final (width, height) = widget.reader.pages[widget.page];
    // The corners can't go past each other.
    const least = 10.0;
    double x(double value) => value.clamp(0, width);
    double y(double value) => value.clamp(0, height);
    widget.onChange!(
      _area = Rect.fromLTRB(
        isLeft ? min(x(area.left + by.dx), area.right - least) : area.left,
        isTop ? min(y(area.top + by.dy), area.bottom - least) : area.top,
        isLeft ? area.right : max(x(area.right + by.dx), area.left + least),
        isTop ? area.bottom : max(y(area.bottom + by.dy), area.top + least),
      ),
    );
  }
}

/// Starts right away. The view around it would take the movement otherwise.
class _HandleGesture extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class _AreaPainter extends CustomPainter {
  _AreaPainter(this.area, this.color, this.zoom, this.columns, this.rows);

  final Rect area;
  final Color color;
  final double zoom;
  final int? columns, rows;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 / zoom;
    canvas
      ..drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(Offset.zero & size)
          ..addRect(area),
        Paint()..color = const Color(0x33000000),
      )
      ..drawRect(area, line);
    final columns = this.columns, rows = this.rows;
    if (columns == null || rows == null) return;
    line
      ..strokeWidth = .7 / zoom
      ..color = color.withValues(alpha: .7);
    // Only each tenth if they would be too close to see the chart.
    int stepOf(double pitch) => pitch * zoom < 9 ? 10 : 1;
    final w = area.width / columns, h = area.height / rows;
    for (var c = 0; c < columns; c += stepOf(w)) {
      final x = area.left + c * w;
      canvas.drawLine(Offset(x, area.top), Offset(x, area.bottom), line);
    }
    for (var r = 0; r < rows; r += stepOf(h)) {
      final y = area.top + r * h;
      canvas.drawLine(Offset(area.left, y), Offset(area.right, y), line);
    }
  }

  @override
  bool shouldRepaint(_AreaPainter old) =>
      old.area != area ||
      old.color != color ||
      old.zoom != zoom ||
      old.columns != columns ||
      old.rows != rows;
}

/// Goes from page to page.
class PageBar extends StatelessWidget {
  const PageBar({
    super.key,
    required this.page,
    required this.count,
    required this.onChanged,
  });

  final int page, count;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: texts.previousPage,
          onPressed: page > 0 ? () => onChanged(page - 1) : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Flexible(child: Text(texts.pageNumber(page + 1, count))),
        IconButton(
          tooltip: texts.nextPage,
          onPressed: page < count - 1 ? () => onChanged(page + 1) : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}

/// Shows the PDF as it is, to compare it.
class PdfScreen extends StatefulWidget {
  const PdfScreen({super.key, required this.reader, this.page = 0});

  final PdfReader reader;

  /// The first one to show.
  final int page;

  @override
  State<PdfScreen> createState() => _PdfScreenState();
}

class _PdfScreenState extends State<PdfScreen> {
  late var _page = widget.page;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('PDF')),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: PdfPageView(reader: widget.reader, page: _page),
          ),
          if (widget.reader.pages.length > 1)
            PageBar(
              page: _page,
              count: widget.reader.pages.length,
              onChanged: (page) => setState(() => _page = page),
            ),
        ],
      ),
    ),
  );
}
