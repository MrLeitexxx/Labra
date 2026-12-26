import 'dart:typed_data';

import 'chart.dart';
import 'history.dart';
import 'palette.dart';
import 'stitches.dart';
import 'symbols.dart';

/// Changes to the stitches of a chart, for one that wasn't read right.
///
/// A [Chart] never changes, so [applyTo] makes a new one. The marks of all
/// stitches that stay go with them.
class Correction {
  const Correction({
    this.removed = const {},
    this.full = const {},
    this.parts = const [],
    this.lines = const [],
    this.ornaments = const [],
    this.newColors = const [],
  });

  /// A cross in [cell]. It replaces everything else there.
  factory Correction.cross(Chart chart, int cell, int color) => Correction(
    removed: {
      for (final number in chart.stitchesIn(cell))
        if (number >= chart.firstPart) number,
    },
    full: {cell: color},
  );

  /// A part stitch in [cell]. Others stay if they are on another side, so that
  /// two can share the square.
  factory Correction.part(Chart chart, int cell, PartStitch stitch) {
    bool isInTheWay(PartStitch other) => switch ((stitch.kind, other.kind)) {
      (PartKind.half, PartKind.half) => other.corners.containsAll(
        stitch.corners,
      ),
      // A quarter stitch often fills up a half one.
      (PartKind.half, _) || (PartKind.quarter, PartKind.half) => false,
      (_, PartKind.half) => true,
      _ => other.ownCorner == stitch.ownCorner,
    };
    return Correction(
      removed: {
        for (final number in chart.stitchesIn(cell))
          if (number < chart.firstPart ||
              isInTheWay(chart.parts[number - chart.firstPart]))
            number,
      },
      parts: [(cell, stitch)],
    );
  }

  /// A knot or a bead. It replaces one at the same place.
  factory Correction.ornament(Chart chart, Ornament ornament) => Correction(
    removed: {
      for (final (i, other) in chart.ornaments.indexed)
        if (other.x == ornament.x && other.y == ornament.y)
          chart.firstOrnament + i,
    },
    ornaments: [ornament],
  );

  /// The numbers of stitches to take away. Of a line, that is only one step.
  final Set<int> removed;

  /// The new colour of full stitches, by square.
  final Map<int, int> full;
  final List<(int cell, PartStitch stitch)> parts;
  final List<LineStitch> lines;
  final List<Ornament> ornaments;

  /// Goes at the end of the palette, so that no other colour gets a new
  /// position. Their symbols can be missing.
  final List<ChartColor> newColors;

  /// The chart of [history] with these changes, and everything that is marked
  /// in it. Null if nothing changes.
  MarkHistory? applyTo(MarkHistory history) {
    final old = history.marks.chart;
    final cells = Uint16List.fromList(old.full);
    for (final number in removed) {
      if (number < old.firstPart) cells[number] = 0;
    }
    full.forEach((cell, color) => cells[cell] = color);
    var isSame =
        parts.isEmpty &&
        lines.isEmpty &&
        ornaments.isEmpty &&
        newColors.isEmpty &&
        removed.every((number) => number < old.firstPart);
    for (var i = 0; isSame && i < cells.length; i++) {
      isSame = cells[i] == old.full[i];
    }
    if (isSame) return null;

    // Where each stitch goes, apart from the squares, which stay.
    final moved = Int32List(old.numberCount - old.firstPart)
      ..fillRange(0, old.numberCount - old.firstPart, -1);
    void move(int from, int to) => moved[from - old.firstPart] = to;

    final byCell = <int, List<(int? from, PartStitch stitch)>>{};
    for (final (i, stitch) in old.parts.indexed) {
      final number = old.firstPart + i;
      if (removed.contains(number)) continue;
      (byCell[old.partCells[i]] ??= []).add((number, stitch));
    }
    for (final (cell, stitch) in parts) {
      (byCell[cell] ??= []).add((null, stitch));
    }
    var next = old.firstPart;
    for (final cell in byCell.keys.toList()..sort()) {
      for (final (from, _) in byCell[cell]!) {
        if (from != null) move(from, next);
        next++;
      }
    }

    final kept = <LineStitch>[];
    var piece = old.firstPiece;
    for (final line in old.lines) {
      final pieces = line.pieces;
      final numbers = [for (final _ in pieces) piece++];
      if (!numbers.any(removed.contains)) {
        kept.add(line);
        for (final number in numbers) {
          move(number, next++);
        }
        continue;
      }
      // What is left of it, in one or more lines.
      for (var start = 0; start < pieces.length; start++) {
        if (removed.contains(numbers[start])) continue;
        var end = start + 1;
        while (end < pieces.length && !removed.contains(numbers[end])) {
          end++;
        }
        final rest = _between(line, pieces[start].from, pieces[end - 1].to);
        // The rules for dividing lines give the same steps again. If not, each
        // step is a line of its own, and no mark goes to a wrong place.
        if (rest.pieces.length == end - start) {
          kept.add(rest);
        } else {
          for (var i = start; i < end; i++) {
            kept.add(_between(line, pieces[i].from, pieces[i].to));
          }
        }
        for (var i = start; i < end; i++) {
          move(numbers[i], next++);
        }
        start = end;
      }
    }
    for (final line in lines) {
      next += line.pieces.length;
    }

    final ornamentsKept = <Ornament>[];
    for (final (i, ornament) in old.ornaments.indexed) {
      final number = old.firstOrnament + i;
      if (removed.contains(number)) continue;
      ornamentsKept.add(ornament);
      move(number, next++);
    }

    final chart = old.changed(
      // Otherwise other colours could get another symbol, because Labra
      // chooses those by how many stitches there are.
      palette: _withSymbols(old, newColors),
      full: cells,
      parts: {
        for (final MapEntry(key: cell, value: stitches) in byCell.entries)
          cell: [for (final (_, stitch) in stitches) stitch],
      },
      lines: [...kept, ...lines],
      ornaments: [...ornamentsKept, ...ornaments],
      // The user knows what is in those that change.
      unclear: old.unclear.difference({
        for (final (cell, _) in parts) cell,
        for (final number in removed)
          if (number >= old.firstPart && number < old.firstPiece)
            old.partCells[number - old.firstPart],
      }),
    );
    return history.movedTo(chart, (number) {
      if (number < old.firstPart) return number;
      final to = moved[number - old.firstPart];
      return to < 0 ? null : to;
    });
  }

  static LineStitch _between(
    LineStitch line,
    (double, double) from,
    (double, double) to,
  ) => LineStitch(from.$1, from.$2, to.$1, to.$2, line.color, kind: line.kind);
}

List<ChartColor> _withSymbols(Chart chart, [List<ChartColor> more = const []]) {
  final now = symbolsOf(chart);
  final palette = [
    for (final (i, color) in chart.palette.indexed) color.withSymbol(now[i]),
    ...more,
  ];
  if (more.isEmpty) return palette;
  final all = symbolsOf(chart.changed(palette: palette));
  return [for (final (i, color) in palette.indexed) color.withSymbol(all[i])];
}

/// The chart of [history] with [thread] in place of [old] everywhere, also in
/// blends. The lines of the thread list keep their symbols, and remember what
/// the pattern said. [color] is how the new one looks.
MarkHistory replaceThread(
  MarkHistory history,
  Thread old,
  Thread thread,
  int color, {
  int? Function(Thread thread)? colorOf,
}) => _withPalette(history, (_, item) {
  if (!item.threads.any(old.isSameAs)) return item;
  final threads = [
    for (final other in item.threads)
      old.isSameAs(other)
          ? Thread(
              brand: thread.brand,
              code: thread.code,
              name: thread.name,
              strands: other.strands,
            )
          : other,
  ];
  if (threads.length == 1) return item.replacedBy(threads, color);
  // How a blend looks is only known if all its threads are.
  final colors = [
    for (final other in threads)
      other.isSameAs(thread) ? color : colorOf?.call(other),
  ];
  return item.replacedBy(
    threads,
    colors.contains(null) ? item.color : _mix(colors.cast()),
  );
});

/// Gives a colour without a thread one, or changes only that line.
MarkHistory setThread(
  MarkHistory history,
  int number,
  Thread thread,
  int color,
) => _withPalette(
  history,
  (at, item) => at == number ? item.replacedBy([thread], color) : item,
);

/// The chart of [history] with the threads of the pattern again, in every line
/// that has [thread] now.
MarkHistory restoreThread(MarkHistory history, Thread thread) => _withPalette(
  history,
  (_, item) => item.threads.any(thread.isSameAs) ? item.restored : item,
);

MarkHistory _withPalette(
  MarkHistory history,
  ChartColor Function(int number, ChartColor item) change,
) {
  final chart = history.marks.chart;
  final symbols = symbolsOf(chart);
  return history.movedTo(
    chart.changed(
      palette: [
        for (final (i, item) in chart.palette.indexed)
          change(i + 1, item).withSymbol(symbols[i]),
      ],
    ),
    (number) => number,
  );
}

int _mix(List<int> colors) {
  int part(int shift) =>
      colors.fold(0, (sum, color) => sum + (color >> shift & 0xff)) ~/
      colors.length;
  return part(16) << 16 | part(8) << 8 | part(0);
}
