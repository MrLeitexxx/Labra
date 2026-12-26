import 'dart:typed_data';

import 'package:chart/chart.dart';

import 'byte_reader.dart';
import 'opened_chart.dart';
import 'zip.dart';

/// Reads a file from PCStitch 5, 6, 7 or 8.
///
/// The layout isn't published. For versions 5 to 7 it's known from KXStitch by
/// Stephen Allewell, and for the first part of version 8 from stitchcraft by
/// Mindy Preston. The rest comes from comparing files with their own PDFs.
///
/// A file must match the layout to its last byte. If it doesn't, some stitches
/// would be wrong or missing, so it's refused.
OpenedChart readPcStitch(Uint8List bytes) => guard(() {
  final reader = ByteReader(bytes);
  final version = RegExp(
    r'^PCStitch (\d+) Pattern File',
  ).firstMatch(String.fromCharCodes(reader.take(reader.left.clamp(0, 25))))?[1];
  return switch (version) {
    '5' || '6' || '7' => _OldReader(bytes, int.parse(version!)).read(),
    '8' => _readNew(bytes),
    _ => throw UnknownVersionException(version ?? ''),
  };
});

/// Reads version 8. How it stores beads isn't known, only how many there are.
///
/// With the right size for a bead, the rest of the file fits to its last byte.
/// So if exactly one size fits, everything else can be read, and the beads are
/// counted as left out.
OpenedChart _readNew(Uint8List bytes) {
  try {
    return _NewReader(bytes, null).read();
  } on _HasBeads {
    final fitting = <OpenedChart>[];
    for (var size = 8; size <= 48; size += 2) {
      try {
        fitting.add(_NewReader(bytes, size).read());
      } on FormatException {
        // This isn't the size.
      }
    }
    if (fitting.length == 1) return fitting.single;
    throw const UnknownVersionException('8');
  }
}

class _HasBeads implements Exception {
  const _HasBeads();
}

/// What both layouts have in common.
abstract class _Reader {
  _Reader(Uint8List bytes) : file = ByteReader(bytes);

  final ByteReader file;
  final problems = ProblemCounter();
  final palette = <ChartColor>[];
  final parts = <int, List<PartStitch>>{};
  final lines = <LineStitch>[];
  final ornaments = <Ornament>[];

  late int width, height;
  late Uint16List full;
  var title = '', author = '', copyright = '', fabricName = '';
  var countPerInch = 14, fabricColor = 0xffffff;

  /// Used where the thread list doesn't say it.
  int? strands, lineStrands;

  OpenedChart read();

  void setSize(int width, int height) {
    Chart.checkSize(width, height);
    this.width = width;
    this.height = height;
    full = Uint16List(width * height);
  }

  /// Reads the squares, which are stored column by column, from the top down.
  /// [run] reads some equal ones, and returns how many.
  void readSquares(int Function(int column, int row) run) {
    final all = width * height;
    for (var done = 0; done < all;) {
      final length = run(done ~/ height, done % height);
      if (length < 1 || length > all - done) {
        throw FormatException('$length squares', null, file.offset);
      }
      done += length;
    }
  }

  int checkColor(int color) {
    if (color < 1 || color > palette.length) {
      throw FormatException('Colour $color', null, file.offset);
    }
    return color;
  }

  void addFull(int cell, int color) {
    if (full[cell] != 0) problems.add(ProblemKind.twice);
    full[cell] = color;
  }

  void addPart(int cell, PartStitch stitch) => (parts[cell] ??= []).add(stitch);

  /// The point at [position], from 1 to 9, in a square counted from 1.
  (double, double) point(int column, int row, int position) {
    if (position < 1 || position > 9 || column < 1 || row < 1) {
      throw FormatException('Bad point', null, file.offset);
    }
    return (
      column - 1 + (position - 1) % 3 / 2,
      row - 1 + (position - 1) ~/ 3 / 2,
    );
  }

  void readLine(int Function() color) {
    final (x1, y1) = point(file.uint16(), file.uint16(), file.uint16());
    final (x2, y2) = point(file.uint16(), file.uint16(), file.uint16());
    final line = LineStitch(x1, y1, x2, y2, checkColor(color()));
    if (line.length == 0) return;
    line.fits(width, height)
        ? lines.add(line)
        : problems.add(ProblemKind.outside);
  }

  void addKnot(double x, double y, int color) {
    final knot = Ornament(OrnamentKind.knot, x, y, checkColor(color));
    knot.fits(width, height)
        ? ornaments.add(knot)
        : problems.add(ProblemKind.outside);
  }

  Thread thread(String brand, String code, String name, int? strands) => Thread(
    // The usual threads are called `DMC`, `DMCDMC` or `DMC Cotton`.
    brand: brand == 'DMCDMC' || brand == 'DMC Cotton' ? 'DMC' : brand,
    code: code,
    name: name,
    strands: strands,
  );

  OpenedChart get result => OpenedChart(
    Chart(
      title: title.trim(),
      author: author.trim(),
      copyright: copyright.trim(),
      width: width,
      height: height,
      fabric: Fabric(
        name: fabricName.trim(),
        countPerInch: (countPerInch > 0 && countPerInch < 1000)
            ? countPerInch.toDouble()
            : 14,
        color: fabricColor,
      ),
      palette: palette,
      full: full,
      parts: parts,
      lines: lines,
      ornaments: ornaments,
    ),
    problems: problems.problems,
  );
}

/// The part stitches have the same order in both layouts: first those at the
/// top left, then top right, bottom left and bottom right.
PartStitch _threeQuarter(int corner, int color) =>
    PartStitch.threeQuarter(bare: Corner.values[corner].opposite, color: color);

/// Versions 5 to 7.
class _OldReader extends _Reader {
  _OldReader(super.bytes, this.version);

  final int version;

  @override
  OpenedChart read() {
    file.skip(256 + 8 - file.offset);
    setSize(file.uint16(), file.uint16());
    countPerInch = file.uint16();
    file.skip(2);
    if (version == 7) {
      fabricColor = file.rgb();
      file.skip(1);
    }
    author = _text();
    copyright = _text();
    title = _text();
    fabricName = _text();
    _text(); // Instructions
    switch (version) {
      case 5:
        _readPalette5();
      case 6:
        _readPalette6();
      case _:
        _readPalette7();
    }
    readSquares(_readRun);
    _readMore();
    _readKnots();
    for (var i = file.count(file.uint32(), 13); i > 0; i--) {
      readLine(version == 5 ? file.uint8 : file.uint16);
    }
    _checkEnd();
    return result;
  }

  String _text() => file.text(file.uint16());

  void _expect(String heading) {
    if (file.text(heading.length) != heading) {
      throw const FormatException('No thread list');
    }
  }

  void _readPalette5() {
    _expect('PCStitch 5 Floss Palette!');
    final count = file.uint16();
    file.skip(30); // The brands, which are always the same
    _text(); // The font for the symbols
    file.skip(4);
    for (var i = file.count(count, 89); i > 0; i--) {
      final color = file.rgb();
      file.skip(1);
      final code = file.text(10).trim();
      file.skip(20); // The same colour from Anchor and Coats
      final name = file.text(50).trim();
      file.skip(1); // The symbol
      final strands = _strands(file.uint16());
      palette.add(
        ChartColor(
          color: color,
          threads: [thread('DMC', code, name, strands)],
          lineStrands: _strands(file.uint16()),
        ),
      );
    }
  }

  void _readPalette6() {
    _expect('PCStitch 6 Floss Palette!');
    file.skip(2);
    final brand = file.text(30).trim();
    file.skip(10);
    final count = file.uint16();
    _text(); // The font for the symbols
    file.skip(4);
    for (var i = file.count(count, 169); i > 0; i--) {
      final name = file.text(30).trim();
      final color = file.rgb();
      file.skip(1);
      final code = file.text(10).trim();
      file.skip(59);
      final strands = _strands(file.uint16());
      final lineStrands = _strands(file.uint16());
      file.skip(2 + 30 + 5 + 25);
      palette.add(
        ChartColor(
          color: color,
          threads: [thread(brand, code, name, strands)],
          lineStrands: lineStrands,
        ),
      );
    }
  }

  void _readPalette7() {
    _text(); // Keywords
    _text(); // Website
    strands = _strands(file.uint16());
    lineStrands = _strands(file.uint16());
    _expect('PCStitch Floss Palette!!!');
    file.skip(4);
    for (var i = file.count(file.uint16(), 250); i > 0; i--) {
      final threads = <Thread>[];
      int? color;
      // There is room for two, because it can be a blend.
      for (var j = 0; j < 2; j++) {
        final brand = file.text(33).trim();
        final code = file.text(10).trim();
        final name = file.text(30).trim();
        file.skip(4);
        color ??= file.rgb();
        file.skip(j == 0 ? 1 : 4);
        if (j == 0 || code.isNotEmpty) {
          threads.add(thread(brand, code, name, j == 0 ? strands : null));
        }
      }
      file.skip(250 - 162);
      palette.add(
        ChartColor(color: color!, threads: threads, lineStrands: lineStrands),
      );
    }
  }

  static int? _strands(int number) =>
      number > 0 && number <= 100 ? number : null;

  int _readRun(int column, int row) {
    final length = file.uint16();
    final color = file.uint8(), type = file.uint8();
    if (type == 0xff) return length;
    for (var i = 0; i < length; i++) {
      final position = column * height + row + i;
      if (position >= full.length) break;
      _add(position % height * width + position ~/ height, color, type);
    }
    return length;
  }

  /// The other stitches of squares that have more than one.
  void _readMore() {
    for (var i = file.count(file.uint32(), 12); i > 0; i--) {
      final column = file.uint16() - 1, row = file.uint16() - 1;
      if (column < 0 || column >= width || row < 0 || row >= height) {
        throw const FormatException('A square outside the chart');
      }
      for (var j = 0; j < 4; j++) {
        final color = file.uint8(), type = file.uint8();
        if (type != 0xff) _add(row * width + column, color, type);
      }
    }
  }

  void _add(int cell, int color, int type) {
    checkColor(color);
    switch (type) {
      case 1:
        addFull(cell, color);
      case 2 || 3 || 4 || 5:
        addPart(cell, _threeQuarter(type - 2, color));
      case 6 || 7:
        addPart(cell, PartStitch.half(slash: type == 7, color: color));
      case 9 || 10 || 11 || 12:
        addPart(cell, PartStitch.quarter(Corner.values[type - 9], color));
      default:
        problems.add(ProblemKind.unknownStitch, 'PCStitch $type');
    }
  }

  void _readKnots() {
    final size = version == 7 ? 6 : 5;
    for (var i = file.count(file.uint32(), size); i > 0; i--) {
      // In half squares, counted from 1.
      final x = (file.uint16() - 1) / 2, y = (file.uint16() - 1) / 2;
      addKnot(x, y, version == 7 ? file.uint16() : file.uint8());
    }
  }

  void _checkEnd() {
    if (version < 7) {
      if (file.left != 8) {
        throw const FormatException('Unknown data at the end');
      }
      // The layout is known only from another program's source code.
      problems.add(ProblemKind.untested, 'PCStitch $version');
      return;
    }
    if (file.left == 0) return;
    final others = file.uint32();
    // Often there is one that is empty.
    final rest = file.take(file.left);
    if (others > 0 && rest.any((byte) => byte != 0 && byte != 0x20)) {
      problems.add(ProblemKind.other, '', others);
    } else if (others == 0 && rest.isNotEmpty) {
      throw const FormatException('Unknown data at the end');
    }
  }
}

/// Version 8.
class _NewReader extends _Reader {
  _NewReader(super.bytes, this.beadSize);

  /// How many bytes each bead has, or null to stop at the first one.
  final int? beadSize;

  @override
  OpenedChart read() {
    file.skip(23 + 4 - file.offset);
    _text(); // The owner
    file.skip(4 + 3 * 2);
    for (var i = file.count(file.int32(), 16); i > 0; i--) {
      file.skip(3 * 4);
      _text();
    }
    _readFormat();
    file.skip(2 * 4); // The size, which comes again later
    countPerInch = file.int32();
    file.skip(4);
    fabricName = _text();
    _text(); // Instructions
    _text(); // Keywords
    _text(); // Website
    copyright = _text();
    author = _text();
    title = _text();
    _text(); // Company
    _readAppearance();
    _readPalette();
    _readNotes();
    _readBlock();
    for (var i = file.count(file.int32(), 32); i > 0; i--) {
      _readObject();
    }
    if (file.uint16() != 0 || file.left > 0) {
      throw const FormatException('Unknown data at the end');
    }
    return result;
  }

  String _text() => file.text(file.int32());

  /// The format has a number of its own from this version of PCStitch on.
  int _readFormat() => file.int32() >= 80200 ? file.int32() : 0;

  void _readAppearance() {
    _text(); // The font for notes
    file.skip(4 + 4);
    _text();
    file.skip(2);
    _text(); // A picture behind the chart
    file.skip(1);
    fabricColor = file.rgb();
    file.skip(4 + 4 + 2 + 4 + 4 + 4 + 4 + 4 + 4);
    _text();
    _text();
    // A picture to trace
    if (file.uint16() != 0) {
      file.skip(file.int32());
      file.skip(6 * 4);
    }
  }

  void _readPalette() {
    final heading = file.text(25);
    if (heading != 'PCStitch 8a Floss Palette') {
      throw heading.startsWith('PCStitch ')
          ? const UnknownVersionException('8')
          : const FormatException('No thread list');
    }
    final format = _readFormat();
    file.skip(4 * 4);
    final [strands, _, _, _, _, _, lineStrands] = [
      for (var i = 0; i < 7; i++) file.int32(),
    ];
    for (var i = file.count(file.int32(), 100); i > 0; i--) {
      _readColor(format, strands, lineStrands);
    }
    // Fonts for the symbols
    if (file.uint16() != 0) {
      for (var i = file.count(file.int32(), 8); i > 0; i--) {
        _text();
        file.skip(file.int32());
      }
    }
  }

  void _readColor(int format, int usual, int usualForLines) {
    file.skip(4);
    _text(); // The code and the name again
    _text();
    file.skip(4);
    final isBlend = file.uint16() != 0;
    final threads = [_readThread(format), if (isBlend) _readThread(format)];
    file.skip(5 * 4);
    // The symbol for each kind of stitch. They're in PCStitch's own font.
    for (var i = file.count(file.uint16() + 1, 50); i > 0; i--) {
      _text();
      file.skip(10 * 4 + 2 + 4);
    }
    file.skip(4);
    int? strands, lineStrands;
    if (format >= 1) {
      final own = [for (var i = 0; i < 9; i++) file.int32()];
      strands = own[1] > 0 ? own[1] : usual;
      lineStrands = own[8] > 0 ? own[8] : usualForLines;
    }
    if (format >= 3) file.skip(4);
    palette.add(
      ChartColor(
        color: threads.first.$2,
        threads: [
          for (final (Thread(:brand, :code, :name), _) in threads)
            thread(brand, code, name, isBlend ? null : strands),
        ],
        lineStrands: lineStrands,
      ),
    );
  }

  (Thread, int color) _readThread(int format) {
    final key = _text().trim(), code = _text().trim();
    final brand = _text().trim();
    file.skip(4);
    final name = _text().trim();
    // Each part of the colour has two bytes.
    final [red, green, blue] = [for (var i = 0; i < 3; i++) file.uint16()];
    file.skip(4 + 3 * 2);
    _text(); // The usual symbol
    if (format >= 4) file.skip(4 + 4);
    return (
      Thread(brand: brand.isEmpty ? key : brand, code: code, name: name),
      (red & 0xff) << 16 | (green & 0xff) << 8 | blue & 0xff,
    );
  }

  void _readNotes() {
    final notes = file.count(file.int32(), 30);
    for (var i = 0; i < notes; i++) {
      _text();
      _text();
      _text();
      file.skip(3 * 2 + 4);
      _text();
      _text();
    }
    if (notes > 0) problems.add(ProblemKind.other, '', notes);
    if (file.int32() != 0) throw const FormatException('Unknown notes');
  }

  /// A lettering or a specialty stitch, put on top of the rest. It has a
  /// little chart for each letter.
  void _readObject() {
    file.skip(4);
    _text(); // Its number
    final isSpecialty = _text().isNotEmpty;
    file.skip(4 * 4);
    for (var i = file.count(file.int32(), 40); i > 0; i--) {
      _readBlock(
        isObject: true,
        lineKind: isSpecialty ? LineKind.straight : LineKind.backstitch,
      );
    }
  }

  /// Reads the stitches of a rectangle. The first one is the chart itself.
  void _readBlock({
    bool isObject = false,
    LineKind lineKind = LineKind.backstitch,
  }) {
    final left = file.int32(), top = file.int32();
    final width = file.int32(), height = file.int32();
    file.skip(3 * 4);
    if (isObject) {
      if (width < 0 || height < 0 || width * height > maxChartSquares) {
        throw const FormatException('Bad size');
      }
    } else {
      setSize(width, height);
    }
    final all = width * height;
    var done = 0;
    do {
      final length = file.int32(), stitches = file.int32();
      if (length < 0 || length > all - done || length == 0 && all > 0) {
        throw FormatException('$length squares', null, file.offset);
      }
      for (
        var i = file.count(stitches.clamp(0, stitches.abs()), 14);
        i > 0;
        i--
      ) {
        file.skip(3 * 2);
        final color = checkColor(file.int32() + 1), type = file.int32();
        for (var at = done; at < done + length; at++) {
          _add(left + at ~/ height, top + at % height, color, type);
        }
      }
      done += length;
    } while (done < all);

    for (var i = file.count(file.int32(), 24); i > 0; i--) {
      final (x1, y1) = _point(left, top);
      final (x2, y2) = _point(left, top);
      final color = checkColor(file.int32() + 1);
      file.skip(2 * 4);
      final line = LineStitch(x1, y1, x2, y2, color, kind: lineKind);
      if (line.length == 0) continue;
      line.fits(this.width, this.height)
          ? lines.add(line)
          : problems.add(ProblemKind.outside);
    }
    for (var i = file.count(file.int32(), 18); i > 0; i--) {
      final (x, y) = _point(left, top);
      file.skip(4);
      addKnot(x, y, file.int32() + 1);
      file.skip(4);
    }
    final beads = file.int32();
    if (beads == 0) return;
    final size = beadSize ?? (throw const _HasBeads());
    file.skip(file.count(beads, size) * size);
    problems.add(ProblemKind.unknownStitch, 'bead', beads);
  }

  /// A place on the grid. The squares are counted from 0 here.
  (double, double) _point(int left, int top) =>
      point(left + file.uint16() + 1, top + file.uint16() + 1, file.uint16());

  void _add(int column, int row, int color, int type) {
    if (column < 0 || column >= width || row < 0 || row >= height) {
      return problems.add(ProblemKind.outside);
    }
    final cell = row * width + column;
    switch (type) {
      case 1:
        addFull(cell, color);
      case 31 || 32 || 33 || 34:
        addPart(cell, _threeQuarter(type - 31, color));
      case 41 || 42 || 43 || 44:
        addPart(cell, PartStitch.quarter(Corner.values[type - 41], color));
      default:
        problems.add(ProblemKind.unknownStitch, 'PCStitch $type');
    }
  }
}
