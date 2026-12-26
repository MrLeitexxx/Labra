import 'dart:math';
import 'dart:typed_data';

import 'marks.dart';
import 'palette.dart';
import 'stitches.dart';

/// The most squares a chart can have. A limit keeps damaged files from using
/// up all memory.
const maxChartSquares = 1 << 24;

/// The most stitches of the kinds that take more memory than a full one.
const maxChartDetails = 1 << 20;

enum StitchKind {
  full,
  part,
  line,
  knot,

  /// Beads, sequins and buttons: everything that is sewn on.
  bead,
}

/// Everything there is to stitch. It never changes; see [Marks] for what is
/// done.
///
/// Every stitch has a number, which [Marks] uses. First come the squares, row
/// by row, each with its full stitch if it has one. Then the part stitches,
/// the [pieces] of the lines, and the ornaments, in the order of their lists.
class Chart {
  /// Throws a [FormatException] if the parts don't fit together.
  Chart({
    this.title = '',
    this.author = '',
    this.copyright = '',
    required this.width,
    required this.height,
    this.fabric = const Fabric(),
    required this.palette,
    required this.full,
    Map<int, List<PartStitch>> parts = const {},
    this.lines = const [],
    this.ornaments = const [],
    Set<int> unclear = const {},
  }) : partCells = Uint32List.fromList([
         for (final cell in parts.keys.toList()..sort())
           for (final _ in parts[cell]!) cell,
       ]),
       parts = [
         for (final cell in parts.keys.toList()..sort()) ...parts[cell]!,
       ],
       unclear = {
         for (final cell in unclear)
           if (_isPair(parts[cell])) cell,
       } {
    checkSize(width, height);
    if (full.length != width * height) {
      throw FormatException('${full.length} squares in $width x $height');
    }
    bool known(int color) => color >= 1 && color <= palette.length;
    if (full.any((color) => color > palette.length)) {
      throw const FormatException('A stitch has an unknown colour');
    }
    if (partCells.any((cell) => cell >= full.length) ||
        !this.parts.every((stitch) => known(stitch.color))) {
      throw const FormatException('Bad part stitch');
    }
    for (final line in lines) {
      if (!line.fits(width, height) || !known(line.color)) {
        throw FormatException('Bad line: $line');
      }
    }
    if (!ornaments.every((o) => o.fits(width, height) && known(o.color))) {
      throw const FormatException('Bad ornament');
    }
    // Lines are divided into steps later, so their length counts.
    final steps = lines.fold(0.0, (sum, line) => sum + line.length + 1);
    if (this.parts.length + steps + ornaments.length > maxChartDetails) {
      throw const FormatException('Too many stitches');
    }
  }

  static void checkSize(int width, int height) {
    if (width < 1 ||
        height < 1 ||
        width > maxChartSquares ||
        width * height > maxChartSquares) {
      throw FormatException('Bad chart size: $width x $height');
    }
  }

  final String title, author, copyright;

  /// In squares.
  final int width, height;
  final Fabric fabric;
  final List<ChartColor> palette;

  /// For each square, row by row: 0 for none, otherwise the position of the
  /// colour in [palette], counted from 1.
  final Uint16List full;

  /// The part stitches, ordered by square. The square of each is at the same
  /// place in [partCells].
  final List<PartStitch> parts;
  final Uint32List partCells;

  final List<LineStitch> lines;
  final List<Ornament> ornaments;

  /// Squares with two stitches that fill it together, where the file didn't
  /// say if one of them is only a quarter stitch. See [PairStyle].
  final Set<int> unclear;

  static bool _isPair(List<PartStitch>? stitches) => switch (stitches) {
    [final a, final b] =>
      a.ownCorner != null &&
          a.ownCorner == b.ownCorner?.opposite &&
          (a.kind == PartKind.threeQuarter ||
              b.kind == PartKind.threeQuarter) &&
          a.kind != PartKind.petite &&
          b.kind != PartKind.petite,
    _ => false,
  };

  late final bool hasKnots = ornaments.any((o) => o.kind == OrnamentKind.knot);
  late final bool hasBeads = ornaments.any((o) => o.kind != OrnamentKind.knot);

  /// The same chart with some other stitches or colours. The size stays.
  Chart changed({
    List<ChartColor>? palette,
    Uint16List? full,
    Map<int, List<PartStitch>>? parts,
    List<LineStitch>? lines,
    List<Ornament>? ornaments,
    Set<int>? unclear,
  }) => Chart(
    title: title,
    author: author,
    copyright: copyright,
    width: width,
    height: height,
    fabric: fabric,
    palette: palette ?? this.palette,
    full: full ?? this.full,
    parts: parts ?? partsByCell,
    lines: lines ?? this.lines,
    ornaments: ornaments ?? this.ornaments,
    unclear: unclear ?? this.unclear,
  );

  /// All part stitches, by square.
  Map<int, List<PartStitch>> get partsByCell {
    final result = <int, List<PartStitch>>{};
    for (final (i, stitch) in parts.indexed) {
      (result[partCells[i]] ??= []).add(stitch);
    }
    return result;
  }

  /// The steps of all [lines].
  late final List<LinePiece> pieces = [
    for (final line in lines) ...line.pieces,
  ];

  /// The number of the first stitch of each kind.
  int get firstPart => full.length;
  int get firstPiece => firstPart + parts.length;

  /// Knots, beads and others.
  int get firstOrnament => firstPiece + pieces.length;

  /// How many numbers there are. Bare squares have one too.
  int get numberCount => firstOrnament + ornaments.length;

  StitchKind kindOf(int number) => number < firstPart
      ? StitchKind.full
      : number < firstPiece
      ? StitchKind.part
      : number < firstOrnament
      ? StitchKind.line
      : ornaments[number - firstOrnament].kind == OrnamentKind.knot
      ? StitchKind.knot
      : StitchKind.bead;

  /// The colour of a stitch as its position in [palette], counted from 1, or 0
  /// for a square without a full stitch.
  int colorOf(int number) => switch (kindOf(number)) {
    StitchKind.full => full[number],
    StitchKind.part => parts[number - firstPart].color,
    StitchKind.line => pieces[number - firstPiece].line.color,
    StitchKind.knot ||
    StitchKind.bead => ornaments[number - firstOrnament].color,
  };

  /// The place in [parts] of the first one in [cell] or a later square.
  int firstPartFrom(int cell) {
    var low = 0, high = partCells.length;
    while (low < high) {
      final middle = (low + high) >> 1;
      partCells[middle] < cell ? low = middle + 1 : high = middle;
    }
    return low;
  }

  /// The numbers of the full and part stitches in a square.
  List<int> stitchesIn(int cell) {
    return [
      if (full[cell] != 0) cell,
      for (
        var i = firstPartFrom(cell);
        i < partCells.length && partCells[i] == cell;
        i++
      )
        firstPart + i,
    ];
  }

  /// How much there is of each colour, and how much of that is done. The first
  /// item is for the first colour of [palette].
  List<ColorCount> count([Marks? marks]) {
    final counts = List.generate(palette.length, (_) => ColorCount());
    for (var number = 0; number < numberCount; number++) {
      final color = colorOf(number);
      if (color == 0) continue;
      final count = counts[color - 1];
      count.all.count(this, number);
      if (marks != null && marks.isDone(number)) {
        count.done.count(this, number);
      }
    }
    return counts;
  }

  /// Where to look for the [pieces] near a point, by blocks of squares.
  late final Map<(int, int), List<int>> _pieceBlocks = () {
    final result = <(int, int), List<int>>{};
    for (final (i, piece) in pieces.indexed) {
      final (x1, y1) = piece.from;
      final (x2, y2) = piece.to;
      // A long one is in every block that it goes through.
      final steps = (piece.length / _pieceStep).ceil();
      (int, int)? last;
      for (var step = 0; step <= steps; step++) {
        final x = x1 + (x2 - x1) * step / steps;
        final y = y1 + (y2 - y1) * step / steps;
        final block = (x ~/ _pieceBlock, y ~/ _pieceBlock);
        if (block == last) continue;
        (result[last = block] ??= []).add(i);
      }
    }
    return result;
  }();
  static const _pieceBlock = 8, _pieceStep = 4.0;

  /// The places in [pieces] of all those within [reach] squares of a point,
  /// and some others. The same one can come twice.
  Iterable<int> piecesNear(double x, double y, double reach) sync* {
    final wide = reach + _pieceStep / 2;
    final right = (x + wide) ~/ _pieceBlock, bottom = (y + wide) ~/ _pieceBlock;
    for (var j = max(0, y - wide) ~/ _pieceBlock; j <= bottom; j++) {
      for (var i = max(0, x - wide) ~/ _pieceBlock; i <= right; i++) {
        yield* _pieceBlocks[(i, j)] ?? const [];
      }
    }
  }
}

class ColorCount {
  final Tally all = Tally(), done = Tally();
}

/// A number of stitches of each kind.
class Tally {
  int full = 0, parts = 0, knots = 0, beads = 0;

  /// The steps of lines, and their length in squares.
  int lines = 0;
  double length = 0;

  int get total => full + parts + lines + knots + beads;

  int of(StitchKind kind) => switch (kind) {
    StitchKind.full => full,
    StitchKind.part => parts,
    StitchKind.line => lines,
    StitchKind.knot => knots,
    StitchKind.bead => beads,
  };

  int ofAll(Iterable<StitchKind> kinds) =>
      kinds.fold(0, (sum, kind) => sum + of(kind));

  /// Adds a stitch of [chart], or takes it away if [change] is -1.
  void count(Chart chart, int number, [int change = 1]) {
    switch (chart.kindOf(number)) {
      case StitchKind.full:
        full += change;
      case StitchKind.part:
        parts += change;
      case StitchKind.line:
        lines += change;
        length += change * chart.pieces[number - chart.firstPiece].length;
      case StitchKind.knot:
        knots += change;
      case StitchKind.bead:
        beads += change;
    }
  }

  void add(Tally other) {
    full += other.full;
    parts += other.parts;
    knots += other.knots;
    beads += other.beads;
    lines += other.lines;
    length += other.length;
  }

  @override
  String toString() =>
      '$full full, $parts part, $lines line steps, $knots knots, '
      '$beads beads';
}
