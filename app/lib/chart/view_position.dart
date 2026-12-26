import 'dart:math';

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

/// Which part of a chart is on screen, and how large. Positions are in
/// squares, from the top left corner of the chart.
class ViewPosition extends ChangeNotifier {
  ViewPosition({required TickerProvider vsync, required this.chartSize})
    : _motion = AnimationController.unbounded(vsync: vsync) {
    _center = chartSize.center(Offset.zero);
    _motion.addListener(_onMotion);
  }

  final Size chartSize;
  final AnimationController _motion;
  void Function(double value)? _move;

  Size _viewSize = Size.zero;
  late Offset _center;

  /// Null to keep the whole chart on screen, also if the window changes.
  double? _scale;

  /// Set this if the user prefers less movement on screen.
  bool withoutAnimations = false;

  static const maxScale = 90.0;

  /// The scale at which everything fits.
  double get fitted => _viewSize.isEmpty
      ? 1
      : min(
          min(
            _viewSize.width / chartSize.width,
            _viewSize.height / chartSize.height,
          ),
          40,
        );

  double get _minScale => fitted * 0.8;

  /// Logical pixels for each square.
  double get scale => _scale ?? fitted;
  Offset get center => _center;
  Size get viewSize => _viewSize;
  bool get showsAll => scale <= fitted * 1.001;

  Rect get visible => Rect.fromCenter(
    center: _center,
    width: _viewSize.width / scale,
    height: _viewSize.height / scale,
  );

  Offset toChart(Offset local) =>
      _center + (local - _viewSize.center(Offset.zero)) / scale;
  Offset toView(Offset point) =>
      _viewSize.center(Offset.zero) + (point - _center) * scale;

  /// The view tells its size here while it's being laid out, so this doesn't
  /// call the listeners.
  void layOut(Size size) {
    if (size == _viewSize) return;
    _viewSize = size;
    // Another window may have another size since the user was here.
    _scale = _scale?.clamp(_minScale, max(_minScale, maxScale)).toDouble();
    _center = _limited(_center);
  }

  /// Close up, any stitch can be in the middle, away from what floats over the
  /// edges. Further away, less and less of the edge comes in, until everything
  /// fits.
  Offset _limited(Offset center) {
    double limit(double at, double chart, double view) {
      final half = view / scale / 2;
      final room = chart <= 2 * half
          ? half - chart / 2
          : min(chart / 2, 3 * (chart / 2 - half));
      return at.clamp(chart / 2 - room, chart / 2 + room).toDouble();
    }

    return Offset(
      limit(center.dx, chartSize.width, _viewSize.width),
      limit(center.dy, chartSize.height, _viewSize.height),
    );
  }

  /// Null as long as the whole chart is on screen.
  double? get chosenScale => _scale;

  /// Starts where the user was before. [scale] is null for the whole chart.
  void startAt(Offset center, double? scale) {
    _center = center;
    _scale = scale;
  }

  void _set(Offset center, double? scale) {
    _scale = scale?.clamp(_minScale, max(_minScale, maxScale)).toDouble();
    _center = _limited(center);
    notifyListeners();
  }

  /// Stops where it is, for example because a finger came down.
  void stop() {
    _motion.stop();
    _move = null;
  }

  /// Puts [point] of the chart at [local] in the view.
  void hold(Offset point, Offset local, double scale) {
    stop();
    final limited = scale.clamp(_minScale, max(_minScale, maxScale)).toDouble();
    _set(point - (local - _viewSize.center(Offset.zero)) / limited, limited);
  }

  void zoomAt(Offset local, double factor) =>
      hold(toChart(local), local, scale * factor);

  void panBy(Offset pixels) {
    stop();
    _set(_center - pixels / scale, _scale);
  }

  void fit() => animateTo(chartSize.center(Offset.zero), null);

  void zoom(double factor) => animateTo(_center, scale * factor);

  /// Moves on after a finger that left at [velocity], in pixels per second.
  void fling(Offset velocity) {
    if (withoutAnimations || velocity.distance < 80) return;
    final from = _center;
    final direction = velocity / velocity.distance;
    _move = (distance) => _set(from - direction * distance / scale, _scale);
    _motion.animateWith(
      FrictionSimulation(
        0.03,
        0,
        min(velocity.distance, 6000),
        tolerance: const Tolerance(velocity: 15, distance: 0.5),
      ),
    );
  }

  /// Goes to [center], and shows squares [scale] wide, or everything if that
  /// is null.
  void animateTo(Offset center, double? scale) {
    stop();
    if (withoutAnimations || _viewSize.isEmpty) return _set(center, scale);
    final (fromCenter, fromScale) = (_center, this.scale);
    final toScale = (scale ?? fitted).clamp(
      _minScale,
      max(_minScale, maxScale),
    );
    _move = (value) {
      if (value >= 1) return _set(center, scale);
      final now = fromScale * pow(toScale / fromScale, value);
      // The new middle moves over the screen at an even speed, also while the
      // size changes.
      final part = (toScale - fromScale).abs() < 0.001
          ? value
          : (1 / now - 1 / fromScale) / (1 / toScale - 1 / fromScale);
      _set(Offset.lerp(fromCenter, center, part)!, now);
    };
    _motion
      ..value = 0
      ..animateTo(
        1,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
  }

  void _onMotion() => _move?.call(_motion.value);

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }
}
