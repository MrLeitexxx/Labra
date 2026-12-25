import 'dart:async';
import 'dart:ui';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:flutter/foundation.dart';

import 'chart_drawing.dart';
import 'chart_look.dart';

/// An open chart, and what the user is looking at.
class ChartSession extends ChangeNotifier {
  ChartSession(this.opened, {required this.title})
    : _look = _firstLook(opened.chart),
      drawing = ChartDrawing(opened.marks, _firstLook(opened.chart)) {
    _countAll();
  }

  /// Patterns with only lines, such as blackwork, start with those.
  static ChartLook _firstLook(Chart chart) {
    final onlyLines =
        chart.lines.isNotEmpty &&
        chart.parts.isEmpty &&
        chart.full.every((color) => color == 0);
    return onlyLines
        ? const ChartLook(layers: LayerView.lines)
        : const ChartLook();
  }

  final OpenedChart opened;
  final String title;
  final ChartDrawing drawing;

  Chart get chart => opened.chart;
  Marks get marks => opened.marks;

  /// How the user wants to see the chart.
  ChartLook get look => _look;
  ChartLook _look;
  set look(ChartLook look) {
    final changesFinder =
        !setEquals(look.highlighted, _look.highlighted) ||
        !setEquals(look.kinds, _look.kinds) ||
        look.onlyLeft != _look.onlyLeft;
    _look = look;
    // If this view has none of the colour, such as backstitch, fading all the
    // rest would only make it hard to see.
    drawing.look = look.highlighted.any((color) => _isIn(color, look.kinds))
        ? look
        : look.copyWith(highlighted: const {});
    if (changesFinder) _countAll();
    notifyListeners();
  }

  /// How much there is of each colour, and how much is done.
  late final List<ColorCount> counts = chart.count(marks);

  bool _isIn(int color, Set<StitchKind> kinds) {
    final Tally(:full, :parts, :lines, :ornaments) = counts[color - 1].all;
    return kinds.contains(StitchKind.full) && full > 0 ||
        kinds.contains(StitchKind.part) && parts > 0 ||
        kinds.contains(StitchKind.line) && lines > 0 ||
        kinds.contains(StitchKind.ornament) && ornaments > 0;
  }

  /// The square that the user tapped, or null.
  (int x, int y)? get selected => _selected;
  (int x, int y)? _selected;
  set selected((int x, int y)? square) {
    _selected = square;
    notifyListeners();
  }

  /// The stitches in [selected] that can be seen. Only the first step of the
  /// lines of each colour.
  List<int> get selectedStitches {
    final (x, y) = _selected ?? (-1, -1);
    if (x < 0) return const [];
    final cell = y * chart.width + x;
    final lineColors = <int>{};
    final hasCrosses = look.layers.hasCrosses;
    return [
      for (final number in [
        if (hasCrosses) ...chart.stitchesIn(cell),
        ...chart.detailsIn(cell),
      ])
        if (switch (chart.kindOf(number)) {
          StitchKind.full => true,
          StitchKind.part => look.showParts,
          StitchKind.line =>
            look.layers.hasLines && lineColors.add(chart.colorOf(number)),
          StitchKind.ornament => hasCrosses && look.showOrnaments,
        })
          number,
    ];
  }

  // Highlighting -------------------------------------------------------------

  /// Finds the highlighted stitches. Null if nothing is highlighted.
  StitchFinder? get finder => _finder;
  StitchFinder? _finder;

  /// How many highlighted stitches there are, and how many on screen.
  int get highlightedCount => _highlightedCount;
  int _highlightedCount = 0;
  final onScreen = ValueNotifier<int>(0);

  void _countAll() {
    _finder = look.isHighlighting
        ? StitchFinder(
            marks,
            colors: look.highlighted,
            kinds: look.kinds,
            onlyLeft: look.onlyLeft,
          )
        : null;
    _highlightedCount = _finder?.count() ?? 0;
    countOnScreen(_visible);
  }

  Rect? _visible;
  Timer? _waiting;

  /// Counting takes a moment in a large chart, so it waits for the movement
  /// to end.
  void moved(Rect visible) {
    _visible = visible;
    if (_finder == null) return;
    _waiting?.cancel();
    _waiting = Timer(
      const Duration(milliseconds: 150),
      () => countOnScreen(visible),
    );
  }

  void countOnScreen(Rect? visible) {
    onScreen.value = visible == null
        ? 0
        : _finder?.count(area: areaOf(visible)) ?? 0;
  }

  static Area areaOf(Rect rect) =>
      Area(rect.left, rect.top, rect.right, rect.bottom);

  /// Highlights a colour, or stops if it's the only one already.
  void toggleHighlight(int color) => look = look.copyWith(
    highlighted: setEquals(look.highlighted, {color}) ? const {} : {color},
  );

  /// Highlights the colour of the stitch at [point]. [reach] is how far a
  /// finger may be from a line, in squares. Returns whether there was one.
  bool highlightAt(Offset point, {required double reach}) {
    final number = chart.stitchAt(
      point.dx,
      point.dy,
      kinds: look.kinds,
      reach: reach,
    );
    if (number == null) return false;
    look = look.copyWith(highlighted: {chart.colorOf(number)});
    return true;
  }

  void clearHighlight() => look = look.copyWith(highlighted: const {});

  /// The highlighted colour that the user chose, or null.
  int? get highlightedColor => look.highlighted.firstOrNull;

  /// Whether the thread of the highlighted colour has other symbols too, for
  /// another number of strands.
  bool get hasOtherSymbols =>
      highlightedColor != null &&
      chart.sameThreadAs(highlightedColor!).length > 1;
  bool get highlightsWholeThread => look.highlighted.length > 1;

  void highlightWholeThread(bool whole) {
    final color = highlightedColor;
    if (color == null) return;
    look = look.copyWith(
      highlighted: whole ? chart.sameThreadAs(color) : {color},
    );
  }

  @override
  void dispose() {
    _waiting?.cancel();
    onScreen.dispose();
    drawing.dispose();
    super.dispose();
  }
}
