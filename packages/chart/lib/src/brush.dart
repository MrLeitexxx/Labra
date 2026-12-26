import 'dart:math';
import 'dart:typed_data';

import 'chart.dart';
import 'finder.dart';

/// Follows a finger over the chart, and finds the stitches under it.
///
/// It keeps to what it starts on: crosses, lines, knots, or beads. So a drag over
/// crosses doesn't mark the backstitch around them.
class Brush {
  /// Starts at a point, in squares. Only finds [kinds] and [colors], where null
  /// is for all. Lines, knots and beads may be up to [reach] squares away. With
  /// [withBare], it also finds squares without a stitch.
  Brush(
    this.chart, {
    required double x,
    required double y,
    required Set<StitchKind> kinds,
    this.colors,
    this.reach = 0.2,
    this.withBare = false,
  }) : _x = x,
       _y = y {
    final first = chart
        .stitchesAt(x, y, kinds: kinds, colors: colors, reach: min(reach, 0.2))
        .firstOrNull;
    const crosses = {StitchKind.full, StitchKind.part};
    _kinds = switch (first == null ? null : chart.kindOf(first)) {
      StitchKind.line => const {StitchKind.line},
      StitchKind.knot => const {StitchKind.knot},
      StitchKind.bead => const {StitchKind.bead},
      _ when kinds.any(crosses.contains) => kinds.intersection(crosses),
      _ when kinds.contains(StitchKind.line) => const {StitchKind.line},
      _ => kinds,
    };
  }

  final Chart chart;
  final Set<int>? colors;
  final double reach;
  final bool withBare;
  late final Set<StitchKind> _kinds;

  bool get findsLines => _kinds.contains(StitchKind.line);

  /// Up to where it has looked.
  double _x, _y;
  bool _hasStarted = false;

  /// The squares, or the steps of lines, that it found before.
  final _seen = <int>{};

  /// A finger rarely goes straight along a line, so its direction is only
  /// clear after some distance.
  static const _shortest = 0.35;

  /// Goes on in a straight line, and returns the stitches that are new.
  List<int> moveTo(double x, double y) {
    final found = <int>[];
    final distance = sqrt(pow(x - _x, 2) + pow(y - _y, 2));
    if (findsLines && distance < _shortest) return found;
    final steps = max(1, (distance / 0.1).ceil());
    for (var i = _hasStarted ? 1 : 0; i <= steps; i++) {
      final part = i / steps;
      final (atX, atY) = (_x + (x - _x) * part, _y + (y - _y) * part);
      if (findsLines) {
        _findLine(atX, atY, (x - _x) / distance, (y - _y) / distance, found);
      } else if (_kinds.contains(StitchKind.knot) ||
          _kinds.contains(StitchKind.bead)) {
        _findOrnament(atX, atY, found);
      } else {
        _findCrosses(atX, atY, found);
      }
    }
    _x = x;
    _y = y;
    _hasStarted = true;
    return found;
  }

  bool _isWanted(int number) =>
      _kinds.contains(chart.kindOf(number)) &&
      (colors?.contains(chart.colorOf(number)) ?? true);

  void _findCrosses(double x, double y, List<int> found) {
    if (x < 0 || y < 0 || x >= chart.width || y >= chart.height) return;
    // Someone who goes from corner to corner doesn't mean the squares on both
    // sides, even if the line isn't exact.
    final fromMiddle = (x % 1 - 0.5).abs() + (y % 1 - 0.5).abs();
    if (fromMiddle > 0.7 && _seen.isNotEmpty) return;
    final cell = y.floor() * chart.width + x.floor();
    if (!_seen.add(cell)) return;
    final stitches = chart.stitchesIn(cell);
    if (withBare && stitches.isEmpty) found.add(cell);
    found.addAll(stitches.where(_isWanted));
  }

  void _findOrnament(double x, double y, List<int> found) {
    final number = chart
        .stitchesAt(x, y, kinds: _kinds, colors: colors, reach: reach)
        .firstOrNull;
    if (number != null && _seen.add(number)) found.add(number);
  }

  /// Finds the nearest line that goes in the direction of [dirX], [dirY].
  /// Others only cross the way of the finger.
  void _findLine(
    double x,
    double y,
    double dirX,
    double dirY,
    List<int> found,
  ) {
    int? nearest;
    var least = reach;
    for (final i in chart.piecesNear(x, y, reach)) {
      if (!_isWanted(chart.firstPiece + i)) continue;
      final piece = chart.pieces[i];
      final (:distance, :at) = piece.nearestTo(x, y);
      if (distance > least) continue;
      final along =
          (piece.to.$1 - piece.from.$1) * dirX +
          (piece.to.$2 - piece.from.$2) * dirY;
      if (along.abs() < 0.75 * piece.length) continue;
      // Near its end, the finger could be on the way to the next one.
      if (at < 0.25 || at > 0.75) continue;
      (nearest, least) = (chart.firstPiece + i, distance);
    }
    if (nearest != null && _seen.add(nearest)) found.add(nearest);
  }
}

extension StitchGroups on Chart {
  /// All steps of the line that [number] is a step of.
  List<int> wholeLine(int number) {
    final at = number - firstPiece;
    final line = pieces[at].line;
    var first = at, last = at;
    while (first > 0 && identical(pieces[first - 1].line, line)) {
      first--;
    }
    while (last + 1 < pieces.length && identical(pieces[last + 1].line, line)) {
      last++;
    }
    return [for (var i = first; i <= last; i++) firstPiece + i];
  }

  /// The stitches that [isWanted] accepts and that are connected to [number],
  /// also by a corner. Crosses connect with crosses, and lines with lines.
  List<int> connectedTo(int number, bool Function(int number) isWanted) =>
      switch (kindOf(number)) {
        StitchKind.full || StitchKind.part => _connectedCrosses(
          number < firstPart ? number : partCells[number - firstPart],
          isWanted,
        ),
        StitchKind.line => _connectedLines(number - firstPiece, isWanted),
        StitchKind.knot || StitchKind.bead => [number],
      };

  List<int> _connectedCrosses(int start, bool Function(int number) isWanted) {
    final result = <int>[];
    final seen = Uint8List(full.length)..[start] = 1;
    final open = [start];
    while (open.isNotEmpty) {
      final cell = open.removeLast();
      final stitches = stitchesIn(cell).where(isWanted);
      if (stitches.isEmpty) continue;
      result.addAll(stitches);
      final x = cell % width, y = cell ~/ width;
      for (var j = max(0, y - 1); j <= min(height - 1, y + 1); j++) {
        for (var i = max(0, x - 1); i <= min(width - 1, x + 1); i++) {
          final next = j * width + i;
          if (seen[next] != 0) continue;
          seen[next] = 1;
          open.add(next);
        }
      }
    }
    return result;
  }

  List<int> _connectedLines(int start, bool Function(int number) isWanted) {
    // Files round their numbers, so the ends may not be exactly the same.
    (int, int) key((double, double) end) =>
        ((end.$1 * 100).round(), (end.$2 * 100).round());
    final byEnd = <(int, int), List<int>>{};
    for (final (i, piece) in pieces.indexed) {
      if (!isWanted(firstPiece + i)) continue;
      (byEnd[key(piece.from)] ??= []).add(i);
      (byEnd[key(piece.to)] ??= []).add(i);
    }
    final seen = {start};
    final open = [start];
    while (open.isNotEmpty) {
      final piece = pieces[open.removeLast()];
      for (final end in [piece.from, piece.to]) {
        open.addAll((byEnd[key(end)] ?? const []).where(seen.add));
      }
    }
    return [for (final i in seen) firstPiece + i];
  }
}
