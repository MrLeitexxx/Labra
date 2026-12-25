import 'dart:typed_data';

import 'marks.dart';
import 'palette.dart';
import 'stitches.dart';

/// The most squares a chart can have. A limit keeps damaged files from using
/// up all memory.
const maxChartSquares = 1 << 24;

/// The most stitches of the kinds that take more memory than a full one.
const maxChartDetails = 1 << 20;

enum StitchKind { full, part, line, ornament }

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
  }) : partCells = Uint32List.fromList([
         for (final cell in parts.keys.toList()..sort())
           for (final _ in parts[cell]!) cell,
       ]),
       parts = [
         for (final cell in parts.keys.toList()..sort()) ...parts[cell]!,
       ] {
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

  /// The steps of all [lines].
  late final List<LinePiece> pieces = [
    for (final line in lines) ...line.pieces,
  ];

  /// The number of the first stitch of each kind.
  int get firstPart => full.length;
  int get firstPiece => firstPart + parts.length;
  int get firstOrnament => firstPiece + pieces.length;

  /// How many numbers there are. Bare squares have one too.
  int get numberCount => firstOrnament + ornaments.length;

  StitchKind kindOf(int number) => number < firstPart
      ? StitchKind.full
      : number < firstPiece
      ? StitchKind.part
      : number < firstOrnament
      ? StitchKind.line
      : StitchKind.ornament;

  /// The colour of a stitch as its position in [palette], counted from 1, or 0
  /// for a square without a full stitch.
  int colorOf(int number) => switch (kindOf(number)) {
    StitchKind.full => full[number],
    StitchKind.part => parts[number - firstPart].color,
    StitchKind.line => pieces[number - firstPiece].line.color,
    StitchKind.ornament => ornaments[number - firstOrnament].color,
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
    void add(int color, int number, void Function(Tally tally) add) {
      final count = counts[color - 1];
      add(count.all);
      if (marks != null && marks.isDone(number)) add(count.done);
    }

    for (var i = 0; i < full.length; i++) {
      if (full[i] != 0) add(full[i], i, (tally) => tally.full++);
    }
    for (final (i, stitch) in parts.indexed) {
      add(stitch.color, firstPart + i, (tally) => tally.parts++);
    }
    for (final (i, piece) in pieces.indexed) {
      add(piece.line.color, firstPiece + i, (tally) {
        tally.lines++;
        tally.length += piece.length;
      });
    }
    for (final (i, ornament) in ornaments.indexed) {
      add(ornament.color, firstOrnament + i, (tally) => tally.ornaments++);
    }
    return counts;
  }
}

class ColorCount {
  final Tally all = Tally(), done = Tally();
}

/// A number of stitches of each kind.
class Tally {
  int full = 0, parts = 0, ornaments = 0;

  /// The steps of lines, and their length in squares.
  int lines = 0;
  double length = 0;

  int get total => full + parts + lines + ornaments;

  void add(Tally other) {
    full += other.full;
    parts += other.parts;
    ornaments += other.ornaments;
    lines += other.lines;
    length += other.length;
  }

  @override
  String toString() =>
      '$full full, $parts part, $lines line steps, $ornaments ornaments';
}
