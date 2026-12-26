import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'chart_session.dart';
import 'tool.dart';
import 'view_position.dart';

/// Shows a chart, with row and column numbers along the edge. The user can
/// move and zoom it with fingers, a mouse or a touchpad. What one finger does
/// depends on the [Tool]. Two fingers, the other buttons of a mouse and a
/// touchpad always move it.
class ChartView extends StatefulWidget {
  const ChartView({
    super.key,
    required this.session,
    required this.position,
    required this.pulse,
    required this.label,
    required this.onTap,
    required this.onHold,
  });

  final ChartSession session;
  final ViewPosition position;

  /// A place that the user should notice, and how far its ring has grown.
  final ValueNotifier<(Offset, double)?> pulse;

  /// Describes the chart to people who can't see it.
  final String label;

  /// Get a point in the chart, in squares. A mouse [isPrecise].
  final void Function(Offset point, {required bool isPrecise}) onTap;
  final void Function(Offset point) onHold;

  /// The room for the numbers.
  static const rulerSize = Size(34, 22);

  @override
  State<ChartView> createState() => _ChartViewState();
}

class _ChartViewState extends State<ChartView> with WidgetsBindingObserver {
  double _startScale = 1;
  Offset _startPoint = Offset.zero;
  final _numbers = _Numbers();

  /// The fingers and buttons that are down, and the most there were since the
  /// first came down. After two fingers moved the chart, one of them always
  /// leaves first, and the other one must not start to mark.
  final _pointers = <int>{};
  int _mostPointers = 0;
  Offset _downAt = Offset.zero;

  /// Whether this is a mouse with another button than the main one, which
  /// always moves the chart.
  bool _isOtherButton = false;

  /// Since when one finger does what the tool is for. Null if it doesn't.
  Stopwatch? _drag;
  Offset _dragAt = Offset.zero;
  Timer? _sliding;

  /// If a second finger comes within this time, the first one was only a part
  /// of moving the chart.
  static const _hesitation = Duration(milliseconds: 400);

  ViewPosition get _position => widget.position;
  ChartSession get _session => widget.session;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _position.addListener(_onMove);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _position.removeListener(_onMove);
    _sliding?.cancel();
    _numbers.dispose();
    super.dispose();
  }

  void _onMove() => widget.session.moved(_position.visible);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.session.drawing.refresh();
    }
  }

  void _onSignal(PointerSignalEvent event) {
    if (event is PointerScaleEvent) {
      return _position.zoomAt(event.localPosition, event.scale);
    }
    if (event is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      _position.zoomAt(
        event.localPosition,
        exp(-event.scrollDelta.dy.clamp(-400, 400) / 400),
      );
    });
  }

  // Fingers ------------------------------------------------------------------

  void _onDown(PointerDownEvent event) {
    _position.stop();
    if (_pointers.isEmpty) {
      _mostPointers = 0;
      _downAt = event.localPosition;
      _isOtherButton =
          event.kind == PointerDeviceKind.mouse &&
          event.buttons != kPrimaryButton;
    }
    _pointers.add(event.pointer);
    _mostPointers = max(_mostPointers, _pointers.length);
  }

  void _onStart(ScaleStartDetails details) {
    // From where the finger came down, because the start is only recognised
    // after a few pixels.
    if (_pointers.length == 1 &&
        _mostPointers == 1 &&
        !_isOtherButton &&
        _session.startDrag(
          _position.toChart(_downAt),
          scale: _position.scale,
        )) {
      _drag = Stopwatch()..start();
      return _dragTo(details.localFocalPoint);
    }
    _startScale = _position.scale;
    _startPoint = _position.toChart(details.localFocalPoint);
  }

  void _onUpdate(ScaleUpdateDetails details) {
    if (_drag != null) return _dragTo(details.localFocalPoint);
    _position.hold(
      _startPoint,
      details.localFocalPoint,
      _startScale * details.scale,
    );
  }

  void _onEnd(ScaleEndDetails details) {
    if (_drag case final drag?) {
      _drag = null;
      _sliding?.cancel();
      _sliding = null;
      final hasMore = details.pointerCount > 0;
      final metAny = _session.endDrag(
        cancel: hasMore && drag.elapsed < _hesitation,
      );
      // Too short to follow a line, so it was meant as a tap.
      if (!metAny &&
          !hasMore &&
          (_dragAt - _downAt).distance < 0.6 * _position.scale) {
        _ifInside(_downAt, (point) => widget.onTap(point, isPrecise: false));
      }
    } else if (details.pointerCount == 0) {
      _position.fling(details.velocity.pixelsPerSecond);
    }
  }

  void _dragTo(Offset local) {
    _dragAt = local;
    _session.dragTo(_position.toChart(local));
    // A rectangle can be larger than the screen. Marks stay under the finger,
    // or it would mark more than the user sees.
    if (_session.tool == Tool.area && _slide != Offset.zero) {
      _sliding ??= Timer.periodic(const Duration(milliseconds: 16), (_) {
        final slide = _slide;
        if (slide == Offset.zero) return;
        _position.panBy(slide);
        _session.dragTo(_position.toChart(_dragAt));
      });
    }
  }

  /// How far to move the chart for each frame, because the finger is at the
  /// edge.
  Offset get _slide {
    double along(double at, double length) => at < 24
        ? min(24 - at, 24) / 2
        : at > length - 24
        ? -min(at - length + 24, 24) / 2
        : 0;
    final size = _position.viewSize;
    return Offset(
      along(_dragAt.dx, size.width),
      along(_dragAt.dy, size.height),
    );
  }

  void _ifInside(Offset local, void Function(Offset point) action) {
    final point = _position.toChart(local);
    if ((Offset.zero & _position.chartSize).contains(point)) action(point);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ruler = ChartView.rulerSize;
    _numbers.setStyle(
      theme.textTheme.labelSmall!.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
      theme.colorScheme.onPrimary,
    );
    return ColoredBox(
      color: theme.colorScheme.surfaceContainer,
      child: Stack(
        children: [
          Positioned.fill(
            left: ruler.width,
            top: ruler.height,
            child: LayoutBuilder(
              builder: (context, constraints) {
                _position.layOut(constraints.biggest);
                // After this frame, because others listen to the number.
                scheduleMicrotask(_onMove);
                return _gestures(
                  ClipRect(
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: _ChartPainter(
                        widget.session,
                        _position,
                        widget.pulse,
                        pixelRatio: MediaQuery.devicePixelRatioOf(context),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          for (final isTop in const [true, false])
            Positioned(
              left: isTop ? ruler.width : 0,
              top: isTop ? 0 : ruler.height,
              right: isTop ? 0 : null,
              bottom: isTop ? null : 0,
              width: isTop ? null : ruler.width,
              height: isTop ? ruler.height : null,
              child: ExcludeSemantics(
                child: ClipRect(
                  child: CustomPaint(
                    painter: _RulerPainter(
                      _position,
                      widget.session,
                      _numbers,
                      isTop: isTop,
                      accent: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _gestures(Widget child) => Semantics(
    image: true,
    label: widget.label,
    child: Listener(
      onPointerSignal: _onSignal,
      onPointerDown: _onDown,
      onPointerUp: (event) => _pointers.remove(event.pointer),
      onPointerCancel: (event) => _pointers.remove(event.pointer),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onScaleStart: _onStart,
        onScaleUpdate: _onUpdate,
        onScaleEnd: _onEnd,
        onTapUp: (details) => _ifInside(
          details.localPosition,
          (point) => widget.onTap(
            point,
            isPrecise: details.kind == PointerDeviceKind.mouse,
          ),
        ),
        onLongPressStart: (details) =>
            _ifInside(details.localPosition, widget.onHold),
        onSecondaryTapUp: (details) =>
            _ifInside(details.localPosition, widget.onHold),
        child: child,
      ),
    ),
  );
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(
    this.session,
    this.position,
    this.pulse, {
    required this.pixelRatio,
  }) : super(
         repaint: Listenable.merge([session, session.drawing, position, pulse]),
       );

  final ChartSession session;
  final ViewPosition position;
  final ValueNotifier<(Offset, double)?> pulse;
  final double pixelRatio;

  /// This depends on the fabric in the chart, not on the theme.
  Color get accent =>
      session.look.isDark ? const Color(0xFFA79FFF) : const Color(0xFF4A429E);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = position.scale;
    final origin = position.toView(Offset.zero);
    canvas
      ..save()
      ..translate(origin.dx, origin.dy)
      ..scale(scale);
    session.drawing.paint(
      canvas,
      position.visible,
      scale,
      pixelRatio: pixelRatio,
    );
    _paintSelection(canvas, scale);
    canvas.restore();

    if ((session.draft ?? session.selection?.area) case final area?) {
      final frame = Rect.fromPoints(
        position.toView(area.topLeft),
        position.toView(area.bottomRight),
      );
      final paint = Paint()..color = accent.withValues(alpha: 0.14);
      canvas.drawRect(frame, paint);
      paint.style = PaintingStyle.stroke;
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
            ..color = accent
            ..strokeWidth = 2.5,
        );
    }

    if (session.selected case (final x, final y)) {
      final square = Rect.fromPoints(
        position.toView(Offset(x.toDouble(), y.toDouble())),
        position.toView(Offset(x + 1, y + 1)),
      );
      final chart = position.toView(Offset.zero) & position.chartSize * scale;
      final band = Paint()..color = accent.withValues(alpha: 0.16);
      canvas
        ..drawRect(
          Rect.fromLTRB(chart.left, square.top, chart.right, square.bottom),
          band,
        )
        ..drawRect(
          Rect.fromLTRB(square.left, chart.top, square.right, chart.bottom),
          band,
        );
      final frame = Paint()..style = PaintingStyle.stroke;
      final around = square.inflate(max(0, 5 - square.width / 2));
      canvas
        ..drawRect(
          around,
          frame
            ..color = Colors.white
            ..strokeWidth = 4,
        )
        ..drawRect(
          around,
          frame
            ..color = accent
            ..strokeWidth = 2,
        );
    }

    if (session.anchor case final anchor?) {
      final at = position.toView(anchor);
      canvas
        ..drawCircle(at, 9, Paint()..color = Colors.white)
        ..drawCircle(at, 6.5, Paint()..color = accent);
    }

    if (pulse.value case (final point, final progress)) {
      final at = position.toView(point);
      final radius = scale / 2 + 6 + 34 * progress;
      final ring = Paint()..style = PaintingStyle.stroke;
      final opacity = 1 - progress;
      canvas
        ..drawCircle(
          at,
          radius,
          ring
            ..color = Colors.white.withValues(alpha: opacity)
            ..strokeWidth = 7,
        )
        ..drawCircle(
          at,
          radius,
          ring
            ..color = const Color(0xFFD5006D).withValues(alpha: opacity)
            ..strokeWidth = 4,
        );
    }
  }

  /// Connected stitches, in squares.
  void _paintSelection(Canvas canvas, double scale) {
    final selection = session.selection;
    if (selection?.path case final path?) {
      canvas.drawPath(path, Paint()..color = accent.withValues(alpha: 0.55));
    }
    if (selection?.linePath case final linePath?) {
      canvas.drawPath(
        linePath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = max(0.4, 8 / scale)
          ..color = accent.withValues(alpha: 0.55),
      );
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) => true;
}

/// Numbers that are ready to draw.
class _Numbers {
  final _painters = <(int, bool), TextPainter>{};
  TextStyle? _style;

  Color? _selectedColor;

  void setStyle(TextStyle style, Color selectedColor) {
    if (style == _style && selectedColor == _selectedColor) return;
    dispose();
    _style = style;
    _selectedColor = selectedColor;
  }

  TextPainter of(int number, {bool isSelected = false}) =>
      _painters[(number, isSelected)] ??= TextPainter(
        text: TextSpan(
          text: '$number',
          style: isSelected
              ? _style!.copyWith(
                  color: _selectedColor,
                  fontWeight: FontWeight.bold,
                )
              : _style,
        ),
        textDirection: TextDirection.ltr,
      )..layout();

  void dispose() {
    for (final painter in _painters.values) {
      painter.dispose();
    }
    _painters.clear();
  }
}

class _RulerPainter extends CustomPainter {
  _RulerPainter(
    this.position,
    this.session,
    this.numbers, {
    required this.isTop,
    required this.accent,
  }) : super(repaint: Listenable.merge([position, session]));

  final ViewPosition position;
  final ChartSession session;
  final _Numbers numbers;
  final bool isTop;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = position.scale;
    final length =
        (isTop ? position.chartSize.width : position.chartSize.height).toInt();
    final start = isTop
        ? position.toView(Offset.zero).dx
        : position.toView(Offset.zero).dy;
    final end = isTop ? size.width : size.height;
    final step = const [
      10, 20, 50, 100, 200, 500, 1000, 5000, 10000, //
    ].firstWhere((step) => step * scale >= 34, orElse: () => 100000);

    Offset place(double along, TextPainter text) => isTop
        ? Offset(along - text.width / 2, (size.height - text.height) / 2)
        : Offset(size.width - text.width - 5, along - text.height / 2);

    final chosen = switch (session.selected) {
      (final x, final y) => start + ((isTop ? x : y) + 0.5) * scale,
      null => null,
    };
    // The number is at the line after that square, as on printed charts.
    final first = max(1, (-start / scale / step).floor());
    for (var i = first; i * step <= length; i++) {
      final along = start + i * step * scale;
      if (along > end + 20) break;
      final text = numbers.of(i * step);
      // The number of the chosen square needs the room.
      if (chosen != null &&
          (along - chosen).abs() < (isTop ? text.width : text.height) + 6) {
        continue;
      }
      text.paint(canvas, place(along, text));
    }

    if (session.look.showCenter) {
      final middle = start + length * scale / 2;
      final path = Path();
      if (isTop) {
        path.addPolygon([
          Offset(middle - 5, size.height - 7),
          Offset(middle + 5, size.height - 7),
          Offset(middle, size.height),
        ], true);
      } else {
        path.addPolygon([
          Offset(size.width - 7, middle - 5),
          Offset(size.width - 7, middle + 5),
          Offset(size.width, middle),
        ], true);
      }
      canvas.drawPath(path, Paint()..color = const Color(0xffe02020));
    }

    if (session.selected case (final x, final y)) {
      final number = isTop ? x : y;
      final text = numbers.of(number + 1, isSelected: true);
      final at = place(chosen!, text);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          (at & text.size).inflate(3),
          const Radius.circular(4),
        ),
        Paint()..color = accent,
      );
      text.paint(canvas, at);
    }
  }

  @override
  bool shouldRepaint(_RulerPainter old) => true;
}
