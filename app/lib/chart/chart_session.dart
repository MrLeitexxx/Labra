import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:flutter/foundation.dart';

import 'chart_drawing.dart';
import 'chart_look.dart';
import 'tool.dart';

/// An open chart: what the user is looking at, and marks on it.
class ChartSession extends ChangeNotifier {
  /// Every change of a mark goes to [record], as a line of a [Journal].
  ChartSession(
    this._history, {
    required this.title,
    ChartLook? look,
    this._tool = Tool.move,
    this._isLocked = false,
    this.record,
  }) : _look = look ?? firstLook(_history.marks.chart) {
    drawing = ChartDrawing(marks, _effective(_look));
    _countAll();
  }

  /// Patterns with only lines, such as blackwork, start with those.
  static ChartLook firstLook(Chart chart) {
    final onlyLines =
        chart.lines.isNotEmpty &&
        chart.parts.isEmpty &&
        chart.full.every((color) => color == 0);
    return onlyLines
        ? const ChartLook(layers: LayerView.lines)
        : const ChartLook();
  }

  MarkHistory get history => _history;
  MarkHistory _history;
  final String title;
  final void Function(Uint8List line)? record;
  late final ChartDrawing drawing;

  Marks get marks => history.marks;
  Chart get chart => marks.chart;

  /// Shows a corrected chart, with the marks for it. The user stays where they
  /// are, since it has the same size.
  void replaceChart(MarkHistory history) {
    if (identical(history, _history)) return;
    endDrag();
    _history = history;
    _selection = null;
    _look = _look.copyWith(
      layers: LayerView.of(chart).contains(_look.layers)
          ? null
          : LayerView.everything,
      highlighted: {
        for (final color in _look.highlighted)
          if (color <= chart.palette.length) color,
      },
    );
    drawing.replace(marks, _effective(_look));
    _countAll();
    notifyListeners();
  }

  /// Stitches that were marked as done from [from] up to before [to] were
  /// stitched earlier, so they don't count for that time.
  void forgetTimes(DateTime from, DateTime to) {
    endDrag();
    int seconds(DateTime time) => time.millisecondsSinceEpoch ~/ 1000;
    if (marks.forgetTimes(seconds(from), seconds(to)) == 0) return;
    record?.call(Journal.earlier(seconds(from), seconds(to)));
    notifyListeners();
  }

  /// How the user wants to see the chart.
  ChartLook get look => _look;
  ChartLook _look;
  set look(ChartLook look) {
    final changesFinder =
        !setEquals(look.highlighted, _look.highlighted) ||
        !setEquals(look.kinds, _look.kinds) ||
        look.onlyLeft != _look.onlyLeft;
    _look = look;
    drawing.look = _effective(look);
    if (changesFinder) {
      // It was chosen from what could be marked before.
      _selection = null;
      _countAll();
    }
    notifyListeners();
  }

  /// If this view has none of the colour, such as backstitch, fading all the
  /// rest would only make it hard to see.
  ChartLook _effective(ChartLook look) =>
      look.highlighted.any((color) => _isIn(color, look.kinds))
      ? look
      : look.copyWith(highlighted: const {});

  /// How much there is of each colour, and how much is done.
  List<ColorCount> get counts => marks.counts;

  bool _isIn(int color, Set<StitchKind> kinds) =>
      color <= counts.length && counts[color - 1].all.ofAll(kinds) > 0;

  /// How many stitches of all colours there are, and how many are done.
  (int done, int all) get progress {
    var done = 0, all = 0;
    for (final count in counts) {
      done += count.done.total;
      all += count.all.total;
    }
    return (done, all);
  }

  /// The square that the user tapped, or null.
  (int x, int y)? get selected => _selected;
  (int x, int y)? _selected;
  set selected((int x, int y)? square) {
    _selected = square;
    notifyListeners();
  }

  /// The corner of the grid where a new line begins, while the user corrects
  /// the chart.
  Offset? get anchor => _anchor;
  Offset? _anchor;
  set anchor(Offset? point) {
    if (point == _anchor) return;
    _anchor = point;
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
          StitchKind.knot => look.showsKnots,
          StitchKind.bead => look.showsBeads,
        })
          number,
    ];
  }

  // Marking ------------------------------------------------------------------

  Tool get tool => _tool;
  Tool _tool;
  set tool(Tool tool) {
    if (tool == _tool) return;
    endDrag();
    _tool = tool;
    _selection = null;
    if (tool != Tool.move) _selected = null;
    notifyListeners();
  }

  /// Whether a tap or a drag can only add to what is done.
  bool get isLocked => _isLocked;
  bool _isLocked;
  set isLocked(bool isLocked) {
    _isLocked = isLocked;
    notifyListeners();
  }

  /// If a colour is highlighted, only that one can be marked. Null for all. A
  /// mistake can be anywhere.
  Set<int>? get _colors => drawing.look.isHighlighting && tool != Tool.mistake
      ? look.highlighted
      : null;

  /// The kinds that can be marked now: those that this view is for, and that
  /// the highlighted colour has.
  Set<StitchKind> get _kinds {
    final kinds = look.kinds;
    final colors = _colors;
    if (colors == null) return kinds;
    return {
      for (final kind in kinds)
        if (colors.any((color) => _isIn(color, {kind}))) kind,
    };
  }

  /// How far a finger may be beside a line, in squares. Among crosses that's
  /// less, because someone who taps there usually means the cross.
  double _reachAt(double scale) =>
      look.layers.isForDetails ? max(0.2, 12 / scale) : 0.2;

  /// The stitches that a tap can mean, with [scale] pixels for each square. If
  /// there are several, ask the user. A mouse [isPrecise].
  List<int> meantBy(
    Offset point, {
    required double scale,
    bool isPrecise = false,
  }) {
    final found = chart.stitchesAt(
      point.dx,
      point.dy,
      kinds: tool == Tool.park
          ? _kinds.intersection(StitchGroup.crosses.kinds)
          : _kinds,
      colors: _colors,
      reach: _reachAt(scale),
      doubt: (isPrecise ? 6 : 16) / scale,
    );
    if (found.isEmpty && tool == Tool.mistake && look.layers.hasCrosses) {
      // Something was stitched where nothing should be.
      final cell = point.dy.floor() * chart.width + point.dx.floor();
      if (chart.stitchesIn(cell).isEmpty) return [cell];
    }
    return found;
  }

  /// Does what the tool is for with one stitch. [point] is where the finger
  /// was.
  TapResult tap(int number, Offset point) {
    switch (tool) {
      case Tool.move || Tool.area:
        return TapResult.nothing;
      case Tool.mark:
        return toggleDone(number);
      case Tool.mistake:
        markAll([
          number,
        ], marks[number] == Mark.mistake ? Mark.left : Mark.mistake);
      case Tool.park:
        if (marks.isDone(number)) return TapResult.alreadyDone;
        if (number >= chart.firstPiece) return TapResult.onlyCrosses;
        final corner = _cornerAt(number, point);
        markAll([
          number,
        ], marks[number].corner == corner ? Mark.left : Mark.parkedAt(corner));
      case Tool.connected:
        final isDone = marks.isDone(number);
        final color = chart.colorOf(number);
        final colors = _colors ?? {color};
        final kinds = _kinds;
        selection = Selection.connected(
          chart,
          chart.connectedTo(
            number,
            (other) =>
                colors.contains(chart.colorOf(other)) &&
                kinds.contains(chart.kindOf(other)) &&
                marks.isDone(other) == isDone,
          ),
        );
    }
    return TapResult.changed;
  }

  /// Marks a stitch as done, or takes that away. Of a line, that is all of it,
  /// as the designer drew it.
  TapResult toggleDone(int number) {
    final numbers = chart.kindOf(number) == StitchKind.line
        ? chart.wholeLine(number)
        : [number];
    final isDone = numbers.every(marks.isDone);
    if (isDone && isLocked) return TapResult.locked;
    markAll(numbers, isDone ? Mark.left : Mark.done);
    return TapResult.changed;
  }

  /// The corner that is nearest to [point], of those that a stitch covers.
  Corner _cornerAt(int number, Offset point) {
    final corners = number < chart.firstPart
        ? Corner.values
        : chart.parts[number - chart.firstPart].corners;
    final x = point.dx % 1, y = point.dy % 1;
    // In the middle of the square it's the bottom left, where most people
    // start a cross.
    double distance(Corner corner) =>
        (x - (corner.isLeft ? 0.01 : 1)).abs() +
        (y - (corner.isTop ? 0 : 0.99)).abs();
    return corners.reduce((a, b) => distance(a) <= distance(b) ? a : b);
  }

  /// Marks all of [numbers] as one step. Returns how many that changed.
  int markAll(Iterable<int> numbers, Mark mark) {
    endDrag();
    history.begin(mark, DateTime.now());
    final change = history.add(numbers);
    if (history.end() case final step?) {
      _changed(change);
      record?.call(Journal.step(step));
    }
    return change.numbers.length;
  }

  bool get canUndo => history.canUndo;
  bool get canRedo => history.canRedo;

  /// Returns what changed, or null if there is nothing to undo.
  MarkChange? undo() => _repeat(history.undo, Journal.undo);
  MarkChange? redo() => _repeat(history.redo, Journal.redo);

  MarkChange? _repeat(MarkChange? Function() go, Uint8List Function() line) {
    endDrag();
    final change = go();
    if (change != null) {
      _changed(change);
      record?.call(line());
    }
    return change;
  }

  void _changed(MarkChange change) {
    drawing.marksChanged(change);
    _updateCount();
    if (_visible case final visible?) moved(visible);
    notifyListeners();
  }

  // Drags --------------------------------------------------------------------

  Brush? _brush;

  /// Where a rectangle starts, as a square.
  (int, int)? _areaStart;

  /// Whether the drag has found its first stitch, which tells what it does.
  bool _isMarking = false;

  /// Starts a drag with one finger. Returns false if this tool has no drags, so
  /// that it can move the chart.
  bool startDrag(Offset point, {required double scale}) {
    endDrag();
    switch (tool) {
      case Tool.move || Tool.connected || Tool.park:
        return false;
      case Tool.area:
        _areaStart = _squareAt(point);
      case Tool.mark || Tool.mistake:
        _brush = Brush(
          chart,
          x: point.dx,
          y: point.dy,
          kinds: _kinds,
          colors: _colors,
          reach: _reachAt(scale),
          withBare: tool == Tool.mistake,
        );
    }
    dragTo(point);
    return true;
  }

  (int, int) _squareAt(Offset point) => (
    point.dx.floor().clamp(0, chart.width - 1),
    point.dy.floor().clamp(0, chart.height - 1),
  );

  void dragTo(Offset point) {
    if (_areaStart case (final x1, final y1)) {
      final (x2, y2) = _squareAt(point);
      _draft = Rect.fromLTRB(
        min(x1, x2).toDouble(),
        min(y1, y2).toDouble(),
        max(x1, x2) + 1,
        max(y1, y2) + 1,
      );
      _selection = null;
      return notifyListeners();
    }
    final found = _brush?.moveTo(point.dx, point.dy);
    if (found == null || found.isEmpty) return;
    if (!_isMarking) {
      _isMarking = true;
      final wanted = tool == Tool.mistake ? Mark.mistake : Mark.done;
      // A drag that starts on something done takes the marks away.
      final hasAll = found.every((number) => marks[number] == wanted);
      final takesAway = hasAll && !(tool == Tool.mark && isLocked);
      history.begin(takesAway ? Mark.left : wanted, DateTime.now());
    }
    final change = history.add(found);
    if (change.numbers.isNotEmpty) _changed(change);
  }

  /// Ends a drag, and saves it. With [cancel], it never happened, because a
  /// second finger came down to move the chart. Returns whether the drag met
  /// any stitch.
  bool endDrag({bool cancel = false}) {
    final wasMarking = _isMarking;
    _brush = null;
    _isMarking = false;
    if (_areaStart != null) {
      _areaStart = null;
      final area = _draft;
      _draft = null;
      if (area != null && !cancel) {
        selectArea(area);
      } else {
        notifyListeners();
      }
      return true;
    }
    if (!wasMarking) return false;
    if (cancel) {
      final change = history.cancel();
      if (change.numbers.isNotEmpty) _changed(change);
    } else if (history.end() case final step?) {
      record?.call(Journal.step(step));
      notifyListeners();
    }
    return true;
  }

  // Choosing several ---------------------------------------------------------

  /// The rectangle that the finger is drawing, in squares.
  Rect? get draft => _draft;
  Rect? _draft;

  Selection? get selection => _selection;
  Selection? _selection;
  set selection(Selection? selection) {
    _selection = selection;
    notifyListeners();
  }

  /// Chooses everything in [area] that can be marked now.
  void selectArea(Rect area) {
    final numbers = <int>[];
    // Lines along the edge belong to it, on every side.
    StitchFinder(marks, colors: _colors, kinds: _kinds).forEach(
      (number, _, _) => numbers.add(number),
      area: areaOf(area.inflate(0.01)),
    );
    selection = Selection.area(chart, numbers, area);
  }

  /// Chooses the block of 10 by 10 squares around [point], as the thick lines
  /// of the grid show it.
  void selectBlock(Offset point) {
    final (x, y) = _squareAt(point);
    final left = x ~/ 10 * 10, top = y ~/ 10 * 10;
    selectArea(
      Rect.fromLTRB(
        left.toDouble(),
        top.toDouble(),
        min(left + 10, chart.width).toDouble(),
        min(top + 10, chart.height).toDouble(),
      ),
    );
  }

  /// Marks what is chosen, and lets go of it.
  int markSelection(Mark mark) {
    final numbers = _selection?.numbers.toList() ?? const <int>[];
    _selection = null;
    final changed = markAll(numbers, mark);
    notifyListeners();
    return changed;
  }

  /// All highlighted stitches in this view, done or not.
  List<int> get highlightedStitches {
    final numbers = <int>[];
    StitchFinder(
      marks,
      colors: look.highlighted,
      kinds: look.kinds,
    ).forEach((number, _, _) => numbers.add(number));
    return numbers;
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
    _updateCount();
    countOnScreen(_visible);
  }

  void _updateCount() {
    _highlightedCount = 0;
    for (final color in look.highlighted) {
      final ColorCount(:all, :done) = counts[color - 1];
      _highlightedCount +=
          all.ofAll(look.kinds) - (look.onlyLeft ? done.ofAll(look.kinds) : 0);
    }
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

  /// Highlights the colour of the stitch at [point], with [scale] pixels for
  /// each square. Returns whether there was one.
  bool highlightAt(Offset point, {required double scale}) {
    final number = chart.stitchAt(
      point.dx,
      point.dy,
      kinds: look.kinds,
      reach: _reachAt(scale),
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
    endDrag();
    _waiting?.cancel();
    onScreen.dispose();
    drawing.dispose();
    super.dispose();
  }
}
