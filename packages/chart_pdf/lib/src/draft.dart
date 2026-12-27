import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';

import 'chart_place.dart';
import 'thread_list.dart' show ListKind;

/// A chart from a PDF. A PDF only says what to draw where, so some of what it
/// means can be wrong or open. The user sees that and can change it before
/// [build] makes the chart.
class PdfDraft {
  PdfDraft({
    required this.title,
    required this.width,
    required this.height,
    required this.fabric,
    required this.places,
    required this.symbols,
    required this.full,
    required this.corners,
    required this.knots,
    required this.lineLooks,
    required this.lines,
    required this.threads,
    required this.problems,
    this.cornerMeaning = CornerMeaning.threeQuarter,
    this.isCornerSure = false,
    this.isInAllCorners = false,
    this.coveredCells = const {},
    this.sureCorners = const {},
    this.isPicture = false,
  });

  String title;
  final int width, height;
  final Fabric fabric;

  /// Where the chart is in the PDF.
  final List<ChartPlace> places;

  final List<DraftSymbol> symbols;

  /// For each square, row by row, the place in [symbols] counted from 1, or 0.
  final Uint16List full;

  /// The symbols in the corners of squares.
  final Map<int, Map<Corner, int>> corners;

  /// The place in [symbols] of everything on the lines, counted from 0.
  final List<(double x, double y, int symbol)> knots;

  final List<DraftLineLook> lineLooks;
  final List<(double x1, double y1, double x2, double y2, int look)> lines;

  /// The thread list of the PDF.
  final List<DraftThread> threads;

  /// What couldn't be read.
  final List<Problem> problems;

  /// What a symbol in only one corner of a square is.
  CornerMeaning cornerMeaning;

  /// Whether the PDF says it.
  final bool isCornerSure;

  /// Whether a symbol is in every corner that its stitch covers. Otherwise two
  /// of the same symbols are two stitches.
  final bool isInAllCorners;

  /// Squares for which that is sure.
  final Set<int> coveredCells;

  /// What the symbol in one corner of a square is, where the chart shows it.
  final Map<(int cell, Corner), CornerMeaning> sureCorners;

  /// Whether the chart was read from how it looks. The same symbol can be here
  /// more than once then, because no two are exactly the same.
  final bool isPicture;

  /// How many symbols are in only one corner, and could be either.
  late final int singleCorners = [
    for (final MapEntry(key: cell, value: corners) in corners.entries)
      for (final all in _byLook(corners).values)
        if (all.length == 1 && !sureCorners.containsKey((cell, all.first))) all,
  ].length;

  /// Squares with two triangles of two colours. A ¾ and a ¼ stitch together
  /// fill the square just like two ¾ stitches, so many programs draw both alike.
  late final Set<int> splitCells = {
    if (!isCornerSure && !_showsSmaller)
      for (final MapEntry(key: cell, value: corners) in corners.entries)
        if (corners.length == 2 &&
            corners.values.toSet().length == 2 &&
            corners.keys.first.opposite == corners.keys.last &&
            corners.keys.every(
              (c) => sureCorners[(cell, c)] == CornerMeaning.threeQuarter,
            ))
          cell,
  };

  /// Whether there is a square with a triangle and a smaller colour, so that two
  /// triangles are two ¾ stitches for sure.
  bool get _showsSmaller => corners.entries.any(
    (e) =>
        e.value.values.toSet().length > 1 &&
        e.value.keys.any(
          (c) => sureCorners[(e.key, c)] == CornerMeaning.quarter,
        ) &&
        e.value.keys.any(
          (c) => sureCorners[(e.key, c)] == CornerMeaning.threeQuarter,
        ),
  );

  /// Whether every symbol and every kind of line has a thread.
  bool get isComplete =>
      symbols.every(
        (s) => s.count == 0 || s.thread != null || s.use == SymbolUse.nothing,
      ) &&
      lineLooks.every((l) => l.thread != null || !l.isStitch);

  /// The threads of the list that aren't used, although they should be: for a
  /// colour that the PDF shows without a symbol, for example.
  List<DraftThread> get unusedThreads {
    final used = {
      for (final s in symbols)
        if (s.count > 0) s.thread?.key,
      for (final l in lineLooks) l.thread?.key,
    };
    return [
      for (final t in threads)
        if (t.isSure && !used.contains(t.key)) t,
    ];
  }

  static Map<int, Set<Corner>> _byLook(Map<Corner, int> corners) {
    final result = <int, Set<Corner>>{};
    for (final MapEntry(key: corner, value: look) in corners.entries) {
      (result[look] ??= {}).add(corner);
    }
    return result;
  }

  /// Makes the chart from what is known now.
  OpenedChart build() => buildAll().opened;

  /// Makes the chart, and tells which of its colours everything got.
  BuiltDraft buildAll() {
    final palette = <ChartColor>[];
    final places = <String, int>{};

    /// The place in the palette, counted from 1.
    int colorOf(DraftSymbol symbol) {
      final thread = symbol.thread;
      final key = thread?.key;
      // Knots and beads rarely have a symbol of their own.
      if ((symbol.isOnLines || isPicture) && places.containsKey(key)) {
        return places[key]!;
      }
      palette.add(
        ChartColor(
          color: thread?.color ?? symbol.color,
          threads: thread?.threads ?? const [],
          symbol: symbol.path,
        ),
      );
      if (key != null) places.putIfAbsent(key, () => palette.length);
      return palette.length;
    }

    final colors = List.filled(symbols.length, 0);
    for (final isOnLines in [false, true]) {
      for (final (i, symbol) in symbols.indexed) {
        if (symbol.use == SymbolUse.nothing) continue;
        if (symbol.count > 0 && symbol.isOnLines == isOnLines) {
          colors[i] = colorOf(symbol);
        }
      }
    }
    final lineColors = [
      for (final look in lineLooks)
        () {
          if (!look.isStitch) return 0;
          final thread = look.thread;
          final key = thread?.key;
          final place = places[key];
          if (place != null) {
            final old = palette[place - 1];
            palette[place - 1] = ChartColor(
              color: old.color,
              threads: old.threads,
              symbol: old.symbol,
              lineColor: old.lineColor ?? look.color,
              lineStrands: old.lineStrands ?? thread!.lineStrands,
            );
            return place;
          }
          palette.add(
            ChartColor(
              color: thread?.color ?? look.color,
              threads: thread?.threads ?? const [],
              lineColor: look.color,
              lineStrands: thread?.lineStrands,
            ),
          );
          if (key != null) places[key] = palette.length;
          return palette.length;
        }(),
    ];

    final squares = Uint16List(full.length);
    final ornaments = <Ornament>[];
    final halves = <int, List<PartStitch>>{};
    for (final (cell, symbol) in full.indexed) {
      if (symbol == 0) continue;
      final DraftSymbol(:use) = symbols[symbol - 1];
      if (use == SymbolUse.nothing) continue;
      if (use == SymbolUse.stitch) {
        squares[cell] = colors[symbol - 1];
      } else if (use == SymbolUse.half) {
        // Nearly every pattern has them in this direction. The chart doesn't
        // say it.
        (halves[cell] ??= []).add(
          PartStitch.half(slash: true, color: colors[symbol - 1]),
        );
      } else {
        ornaments.add(
          Ornament(
            use.ornament!,
            cell % width + .5,
            cell ~/ width + .5,
            colors[symbol - 1],
          ),
        );
      }
    }
    for (final (x, y, symbol) in knots) {
      final DraftSymbol(:use, :millimetres) = symbols[symbol];
      if (use == SymbolUse.nothing) continue;
      ornaments.add(
        Ornament(
          use.ornament ?? OrnamentKind.knot,
          x,
          y,
          colors[symbol],
          millimetres: use == SymbolUse.bead ? millimetres : null,
        ),
      );
    }
    final unclear = isCornerSure ? 0 : singleCorners + splitCells.length;
    final opened = OpenedChart(
      Chart(
        title: title,
        width: width,
        height: height,
        fabric: fabric,
        palette: palette,
        full: squares,
        parts: {
          ...halves,
          for (final MapEntry(key: cell, value: corners) in corners.entries)
            cell: [
              for (final MapEntry(key: symbol, value: at) in _byLook(
                corners,
              ).entries)
                if (symbols[symbol].use != SymbolUse.nothing)
                  ..._partsAt(cell, at, colors[symbol]),
            ],
        },
        lines: [
          for (final (x1, y1, x2, y2, look) in lines)
            if (lineLooks[look].isStitch)
              LineStitch(x1, y1, x2, y2, lineColors[look]),
        ],
        ornaments: ornaments,
        unclear: {
          if (!isCornerSure)
            for (final MapEntry(key: cell, value: at) in corners.entries)
              if (at.keys.any((c) => !sureCorners.containsKey((cell, c)))) cell,
          ...splitCells,
        },
      ),
      problems: [
        ...problems,
        if (unclear > 0) Problem(ProblemKind.unclearPart, unclear),
      ],
    );
    return BuiltDraft(opened, colors, lineColors);
  }

  List<PartStitch> _partsAt(int cell, Set<Corner> corners, int color) {
    final corner = corners.first;
    PartStitch single(Corner corner) =>
        (sureCorners[(cell, corner)] ?? cornerMeaning) ==
            CornerMeaning.threeQuarter
        ? PartStitch.threeQuarter(bare: corner.opposite, color: color)
        : PartStitch.quarter(corner, color);
    return switch (corners.length) {
      1 => [single(corner)],
      _
          when !(isInAllCorners || coveredCells.contains(cell)) ||
              corners.every((c) => sureCorners.containsKey((cell, c))) =>
        [for (final c in corners) single(c)],
      2 when corners.contains(corner.opposite) => [
        PartStitch.half(slash: corner.isLeft != corner.isTop, color: color),
      ],
      3 => [
        PartStitch.threeQuarter(
          bare: Corner.values.firstWhere((c) => !corners.contains(c)),
          color: color,
        ),
      ],
      4 => [for (final c in corners) PartStitch.petite(c, color)],
      _ => [for (final c in corners) PartStitch.quarter(c, color)],
    };
  }
}

/// A chart, and what each symbol of the PDF became.
class BuiltDraft {
  const BuiltDraft(this.opened, this.symbolColors, this.lineColors);

  final OpenedChart opened;

  /// For each of the [PdfDraft.symbols] and [PdfDraft.lineLooks], its place in
  /// the palette counted from 1, or 0 if it isn't on the chart.
  final List<int> symbolColors, lineColors;
}

/// Some charts draw a ¾ stitch as a small symbol in its own corner, just like
/// others do for a ¼ stitch.
enum CornerMeaning { threeQuarter, quarter }

enum SymbolUse {
  stitch(null),

  /// A ½ stitch.
  half(null),
  knot(OrnamentKind.knot),
  bead(OrnamentKind.bead),

  /// It isn't a stitch, for example a mark for the middle.
  nothing(null);

  const SymbolUse(this.ornament);

  final OrnamentKind? ornament;
}

/// A symbol or colour of the chart, and what it means.
class DraftSymbol {
  DraftSymbol({
    required this.color,
    required this.ink,
    required this.path,
    required this.count,
    this.use = SymbolUse.stitch,
    this.thread,
    this.isGuess = false,
    this.millimetres,
  });

  /// What is behind it, or its own colour if that is white.
  final int color;
  final int ink;

  /// The outline in a square of 10 by 10. Null if it is only a colour.
  final String? path;

  /// How many stitches it is on.
  final int count;

  SymbolUse use;
  bool get isOnLines => use.ornament != null;

  /// Null if it isn't known.
  DraftThread? thread;

  /// Whether [thread] is only likely.
  bool isGuess;

  /// The size of the beads, if the list says it.
  final double? millimetres;
}

/// A way to draw lines, and what it means.
class DraftLineLook {
  DraftLineLook({
    required this.color,
    required this.isDashed,
    required this.count,
    this.thread,
    this.isGuess = false,
  });

  final int color;
  final bool isDashed;
  final int count;

  /// Not if it is a frame, or an arrow.
  bool isStitch = true;
  DraftThread? thread;
  bool isGuess;
}

/// A line of the thread list.
class DraftThread {
  DraftThread({
    required this.threads,
    required this.color,
    this.kind = ListKind.stitches,
    this.printed,
    this.lineStrands,
    this.isSure = true,
  });

  /// More than one for a blend.
  final List<Thread> threads;

  /// About how it looks. Null if this thread isn't in a list that Labra has.
  final int? color;
  final ListKind kind;

  /// How many stitches the PDF says there are.
  final int? printed;
  final int? lineStrands;

  /// Whether it belongs to the list, and isn't only a number in a text.
  final bool isSure;

  /// The same for the same threads.
  late final String key = (threads.map((t) => t.fullCode).toList()..sort())
      .join('+');
}
