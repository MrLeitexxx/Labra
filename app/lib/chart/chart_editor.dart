import 'dart:math';
import 'dart:ui';

import 'package:chart/chart.dart';
import 'package:flutter/foundation.dart';

import 'chart_session.dart';

/// What a tap does to a chart that wasn't read right.
enum EditTool {
  cross,
  threeQuarter,
  half,
  quarter,
  line,
  knot,
  bead,
  erase;

  /// Whether it matters where in the square the tap is, so that the square has
  /// to be larger on screen.
  bool get isExact => this != cross;
}

/// Corrects the chart of a [session], one stitch after the other. The marks of
/// all other stitches stay.
class ChartEditor extends ChangeNotifier {
  ChartEditor(this.session);

  final ChartSession session;
  Chart get chart => session.chart;

  EditTool get tool => _tool;
  EditTool _tool = EditTool.cross;
  set tool(EditTool tool) {
    _tool = tool;
    lineStart = null;
  }

  /// Where the next line begins, on a corner of the grid.
  Offset? get lineStart => session.anchor;
  set lineStart(Offset? point) {
    session.anchor = point;
    notifyListeners();
  }

  // Colours ------------------------------------------------------------------

  /// The place in the palette of the colour to use, counted from 1. Null if
  /// it's a new one, or if there is none yet.
  int? get color => _color;
  late int? _color = chart.palette.isEmpty ? null : 1;
  ChartColor? _newColor;

  /// The colour to use.
  ChartColor? get currentColor =>
      _color == null ? _newColor : chart.palette[_color! - 1];

  void chooseColor(int number) {
    _color = number;
    _newColor = null;
    // A line of another colour begins somewhere else.
    lineStart = null;
  }

  /// A thread that the chart may not have yet. It comes into the thread list
  /// with its first stitch.
  void chooseThread(Thread thread, int color) {
    final known = chart.palette.indexWhere(
      (item) =>
          item.threads.length == 1 && item.threads.single.isSameAs(thread),
    );
    if (known >= 0) return chooseColor(known + 1);
    _color = null;
    _newColor = ChartColor(color: color, threads: [thread]);
    lineStart = null;
  }

  // Changes ------------------------------------------------------------------

  /// The charts before and after the present one. Each has its own marks.
  final _before = <MarkHistory>[], _after = <MarkHistory>[];

  bool get canUndo => _before.isNotEmpty;
  bool get canRedo => _after.isNotEmpty;

  /// Each step has the whole chart, so there are fewer for a large one.
  int get _mostSteps => max(5, min(100, 20000000 ~/ chart.numberCount));

  void undo() => _go(_before, _after);
  void redo() => _go(_after, _before);

  void _go(List<MarkHistory> from, List<MarkHistory> to) {
    if (from.isEmpty) return;
    to.add(session.history);
    // The colour may only exist in the chart that goes.
    if (currentColor case final color?) _newColor = color;
    session.replaceChart(from.removeLast());
    if (_color case final number? when number > chart.palette.length) {
      _color = null;
    }
    if (_color == null) {
      // Or it's there again.
      final number = chart.palette.indexWhere(
        (item) =>
            item.color == _newColor?.color && item.code == _newColor?.code,
      );
      if (number >= 0) _color = number + 1;
    }
    lineStart = null;
  }

  bool _apply(Correction change) {
    final next = change.applyTo(session.history);
    if (next == null) return false;
    _before.add(session.history);
    if (_before.length > _mostSteps) _before.removeAt(0);
    _after.clear();
    session.replaceChart(next);
    if (change.newColors.isNotEmpty) {
      _color = chart.palette.length;
      _newColor = null;
    }
    notifyListeners();
    return true;
  }

  /// Puts a stitch at [point], or a corner of a line. Returns whether the chart
  /// changed.
  bool place(Offset point) {
    final current = currentColor;
    if (current == null || tool == EditTool.erase) return false;
    final color = _color ?? chart.palette.length + 1;
    final x = point.dx.floor(), y = point.dy.floor();
    final cell = y * chart.width + x;
    final corner = Corner.at(left: point.dx - x < 0.5, top: point.dy - y < 0.5);
    Correction? part(PartStitch stitch) {
      // It keeps its mark if it's there already.
      for (final number in chart.stitchesIn(cell)) {
        if (number >= chart.firstPart &&
            chart.parts[number - chart.firstPart] == stitch) {
          return null;
        }
      }
      return Correction.part(chart, cell, stitch);
    }

    Correction? ornament(OrnamentKind kind) {
      // Usually they are in the middle of a square, or on the grid.
      final item = Ornament(
        kind,
        (2 * point.dx).round() / 2,
        (2 * point.dy).round() / 2,
        color,
      );
      final isThere = chart.ornaments.any(
        (other) =>
            other.kind == kind &&
            other.x == item.x &&
            other.y == item.y &&
            other.color == color,
      );
      return isThere ? null : Correction.ornament(chart, item);
    }

    final change = switch (tool) {
      EditTool.cross => Correction.cross(chart, cell, color),
      EditTool.threeQuarter => part(
        PartStitch.threeQuarter(bare: corner.opposite, color: color),
      ),
      EditTool.quarter => part(PartStitch.quarter(corner, color)),
      EditTool.half => part(
        PartStitch.half(slash: corner.isLeft != corner.isTop, color: color),
      ),
      EditTool.line => _lineTo(point, color),
      EditTool.knot => ornament(OrnamentKind.knot),
      EditTool.bead => ornament(OrnamentKind.bead),
      EditTool.erase => null,
    };
    if (change == null) return false;
    if (_color != null) return _apply(change);
    return _apply(
      Correction(
        removed: change.removed,
        full: change.full,
        parts: change.parts,
        lines: change.lines,
        ornaments: change.ornaments,
        newColors: [current],
      ),
    );
  }

  /// The first tap is the start. Each one after that makes a line, and goes on
  /// from its end. The same corner again ends that.
  Correction? _lineTo(Offset point, int color) {
    final end = Offset(point.dx.roundToDouble(), point.dy.roundToDouble());
    final start = lineStart;
    lineStart = end == start ? null : end;
    if (start == null || end == start) return null;
    final line = LineStitch(start.dx, start.dy, end.dx, end.dy, color);
    (double, double, double, double) keyOf(LinePiece piece) {
      final (x1, y1) = piece.from;
      final (x2, y2) = piece.to;
      return x1 < x2 || x1 == x2 && y1 <= y2
          ? (x1, y1, x2, y2)
          : (x2, y2, x1, y1);
    }

    // Two stitches at the same place would count twice.
    final steps = {for (final piece in line.pieces) keyOf(piece)};
    final there = [
      for (final (i, piece) in chart.pieces.indexed)
        if (steps.contains(keyOf(piece))) chart.firstPiece + i,
    ];
    if (there.length >= steps.length &&
        there.every((number) => chart.colorOf(number) == color)) {
      return null;
    }
    return Correction(removed: there.toSet(), lines: [line]);
  }

  /// Takes a stitch away, or one step of a line.
  void erase(int number) => _apply(Correction(removed: {number}));
}
