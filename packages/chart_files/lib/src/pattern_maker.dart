import 'dart:typed_data';

import 'package:chart/chart.dart';

import 'byte_reader.dart';
import 'opened_chart.dart';
import 'pattern_maker_brands.dart';
import 'zip.dart';

/// Reads an `.xsd` file from Pattern Maker 4.
///
/// The layout isn't published. It's known from Embroiderly and its description
/// of the format, both by Nazar Antoniuk.
OpenedChart readPatternMaker(Uint8List bytes) =>
    guard(() => _PatternMakerReader(ByteReader(bytes)).read());

/// The file has room for this many colours in some of its tables.
const _maxColors = 240;

class _PatternMakerReader {
  _PatternMakerReader(this.file);

  final ByteReader file;
  final problems = ProblemCounter();

  late final int width, height;
  late final Uint16List full;
  final colors = <_Color>[];
  final parts = <int, List<PartStitch>>{};
  final lines = <LineStitch>[];
  final ornaments = <Ornament>[];

  OpenedChart read() {
    file.skip(2 + 4);
    final [minor, major, _, build] = [
      for (var i = 0; i < 4; i++) file.uint16(),
    ];
    if (major != 4) throw UnknownVersionException('$major');
    if (minor != 8 || build != 4) {
      problems.add(ProblemKind.untested, 'Pattern Maker $major.$minor');
    }
    file.skip(727);
    width = file.uint16();
    height = file.uint16();
    Chart.checkSize(width, height);
    full = Uint16List(width * height);
    final smallStitches = file.uint32(), joints = file.uint16();
    final countPerInch = file.uint16();
    file.skip(2 + 6);

    _readColors();
    _readFormats();
    // The symbols are letters of Pattern Maker's own fonts. After them come
    // the settings for printing, and the grid.
    file.skip(colors.length * 12 + 380 + 56);
    final fabricColorName = _text(40);
    final fabricColor = file.rgb();
    file.skip(65);
    final title = _text(40), author = _text(40);
    _text(40); // Company
    final copyright = _text(200);
    _text(2048); // Notes
    file.skip(6);
    final fabricKind = _text(40);
    file.skip(206);

    // The strands for each kind of stitch, where a thread doesn't say it.
    final [strands, _, _, lineStrands] = [
      for (var i = 0; i < 4; i++) _strands(file.uint16()),
    ];
    file.skip(44 + 32);
    // Libraries and embroidery machines
    file.skip(16412 + 512);

    _readSquares(smallStitches);
    _skipSpecialStitches();
    _readJoints(joints);

    return OpenedChart(
      Chart(
        title: title,
        author: author,
        copyright: copyright,
        width: width,
        height: height,
        fabric: Fabric(
          name: [
            fabricKind,
            fabricColorName,
          ].where((name) => name.isNotEmpty).join(', '),
          countPerInch: countPerInch > 0 && countPerInch < 1000
              ? countPerInch.toDouble()
              : 14,
          color: fabricColor,
        ),
        palette: [
          for (final color in colors) color.toChartColor(strands, lineStrands),
        ],
        full: full,
        parts: parts,
        lines: lines,
        ornaments: ornaments,
      ),
      problems: problems.problems,
    );
  }

  /// A text of up to [length] bytes, with a zero after it. Without that zero,
  /// Pattern Maker never filled the field in.
  String _text(int length) {
    final field = file.take(length + 1);
    return field.contains(0) ? decodeWindowsText(field).trim() : '';
  }

  static int? _strands(int number) =>
      number > 0 && number <= 100 ? number : null;

  void _readColors() {
    final count = file.uint16();
    if (count > _maxColors) throw FormatException('$count colours');
    for (var i = file.count(count, 124); i > 0; i--) {
      file.skip(2);
      final thread = _readThread(name: true);
      final color = file.rgb();
      file.skip(1);
      final blendCount = file.uint16();
      if (blendCount > 4) throw FormatException('$blendCount threads');
      final blend = [for (var i = 0; i < blendCount; i++) _readThread()];
      file.skip((4 - blendCount) * 12);
      final strands = file.take(4);
      final isBead = file.uint32() == 1;
      final beadLength = file.uint16();
      file.skip(2 + 2);
      colors.add(
        _Color(
          color: color,
          threads: blend.isEmpty
              ? [thread]
              : [
                  for (final (i, Thread(:brand, :code)) in blend.indexed)
                    Thread(
                      brand: brand,
                      code: code,
                      strands: _strands(strands[i]),
                    ),
                ],
          beadSize: isBead && beadLength > 0 ? beadLength / 10 : null,
        ),
      );
    }
    file.skip(count * 2); // Their order in the list
    for (var i = 0; i < count * 9; i++) {
      file.skip(file.uint16()); // Notes for each kind of stitch
    }
    for (final color in colors) {
      color.strands = _strands(file.uint16());
      file.skip(2 * 2);
      color.lineStrands = _strands(file.uint16());
      file.skip(4 * 2);
    }
  }

  Thread _readThread({bool name = false}) {
    final brand = patternMakerBrands[file.uint8()] ?? '';
    return Thread(brand: brand, code: _text(10), name: name ? _text(40) : '');
  }

  /// How the stitches look on screen. Only the colours of the lines matter.
  void _readFormats() {
    file.skip(_maxColors * 10);
    for (final color in colors) {
      final hasOwn = file.uint16() == 1;
      final own = file.rgb();
      if (hasOwn) color.lineColor = own;
      file.skip(1 + 2 * 2);
    }
    file
      ..skip((_maxColors - colors.length) * 10)
      ..skip(_maxColors * (4 + 4 * 10 + 53));
  }

  /// The number of a colour in the chart. The file counts from 0.
  int _colorAt(int index) {
    if (index >= colors.length) {
      throw FormatException('Colour $index', null, file.offset);
    }
    return index + 1;
  }

  void _readSquares(int smallStitches) {
    final squares = _decodeSquares();
    final small = [
      for (var i = file.count(smallStitches, 10); i > 0; i--) file.take(10),
    ];
    for (final (cell, square) in squares.indexed) {
      final kind = square >> 24;
      if (kind == 0x0f) continue; // Bare fabric
      if (kind == 0) {
        full[cell] = _colorAt(square >> 16 & 0xff);
      } else if (kind & 0x80 != 0) {
        final index = square >> 16 & 0x7fff;
        if (index >= small.length) throw const FormatException('Bad stitch');
        final stitches = _smallStitches(small[index]);
        if (stitches.isNotEmpty) parts[cell] = stitches;
      } else {
        throw FormatException('Bad square: $square');
      }
    }
  }

  /// The squares are stored row by row, but scrambled with a series of numbers
  /// that starts from four in the file.
  Uint32List _decodeSquares() {
    final start = [for (var i = 0; i < 4; i++) file.uint32()];
    var key =
        (start[0] & 0xff) << 24 |
        (start[1] >> 8 & 0xff) << 16 |
        (start[2] >> 16 & 0xff) << 8 |
        start[3] & 0xff;
    var sum = start[0];
    final turns = [for (var i = 0; i < 16; i++) (start[i ~/ 4] >> i % 4) % 32];
    var turn = 0;

    final squares = Uint32List(width * height);
    var done = 0;
    while (done < squares.length) {
      final block = Uint32List(file.count(file.uint32(), 4));
      for (var i = 0; i < block.length; i++) {
        block[i] = file.uint32() ^ key ^ sum;
        key = (key << turns[turn] | key >> 32 - turns[turn]) & 0xffffffff;
        sum = (sum + start[1]) & 0xffffffff;
        turn = (turn + 1) % 16;
      }
      for (var i = 0; i < block.length; i++) {
        var count = 1;
        if (block[i] & 0x40000000 != 0) {
          count = (block[i] & 0x3fffffff) >> 16;
          i++;
          if (i == block.length) throw const FormatException('Bad square');
        }
        if (count > squares.length - done) {
          throw const FormatException('Too many squares');
        }
        squares.fillRange(done, done += count, block[i]);
      }
    }
    return squares;
  }

  List<PartStitch> _smallStitches(Uint8List data) {
    final kinds = data[0], petites = data[1];
    int? backslash, slash;
    if (kinds & 1 != 0) backslash = _colorAt(data[2]);
    if (kinds & 2 != 0) slash = _colorAt(data[3]);
    final quarters = <Corner, int>{}, stitches = <PartStitch>[];
    for (final (i, corner) in const [
      Corner.topLeft,
      Corner.bottomLeft,
      Corner.topRight,
      Corner.bottomRight,
    ].indexed) {
      if (petites & 1 << i != 0) {
        stitches.add(PartStitch.petite(corner, _colorAt(data[4 + i])));
      }
      if (kinds & 4 << i != 0) quarters[corner] = _colorAt(data[4 + i]);
    }
    // Pattern Maker has no three-quarter stitches. They're a half and a
    // quarter stitch with the same colour.
    for (final (half, isSlash) in [(backslash, false), (slash, true)]) {
      if (half == null) continue;
      final sides = isSlash
          ? const [Corner.topLeft, Corner.bottomRight]
          : const [Corner.topRight, Corner.bottomLeft];
      final same = [
        for (final side in sides)
          if (quarters[side] == half) side,
      ];
      if (same.length == 1) {
        quarters.remove(same.single);
        stitches.add(
          PartStitch.threeQuarter(bare: same.single.opposite, color: half),
        );
      } else {
        stitches.add(PartStitch.half(slash: isSlash, color: half));
      }
    }
    return [
      ...stitches,
      for (final MapEntry(key: corner, value: color) in quarters.entries)
        PartStitch.quarter(corner, color),
    ];
  }

  /// The shapes of special stitches, which can have lines and knots of their
  /// own. Labra doesn't draw these.
  void _skipSpecialStitches() {
    file.skip(2);
    for (var i = file.uint16(); i > 0; i--) {
      if (file.uint16() != 4) continue;
      file.skip(2);
      if (file.text(4) != 'sps1') continue;
      file.skip(2 * 256 + 2);
      for (var j = 0; j < 3; j++) {
        file.skip(10);
        if (file.uint16() != 0x0510) break;
        _readJoints(file.uint16(), isShown: false);
      }
    }
  }

  void _readJoints(int count, {bool isShown = true}) {
    for (var i = 0; i < count; i++) {
      final kind = file.uint16();
      switch (kind) {
        case 1: // French knot
          file.skip(2);
          final x = file.uint16() / 2, y = file.uint16() / 2;
          file.skip(4);
          final color = file.uint8();
          file.skip(1);
          if (isShown) _addOrnament(OrnamentKind.knot, x, y, color);
        case 2 || 5: // Backstitch and straight stitch
          file.skip(2);
          final [x1, y1, x2, y2] = [
            for (var i = 0; i < 4; i++) file.uint16() / 2,
          ];
          final color = file.uint8();
          file.skip(1);
          if (!isShown) continue;
          final line = LineStitch(
            x1,
            y1,
            x2,
            y2,
            _colorAt(color),
            kind: kind == 2 ? LineKind.backstitch : LineKind.straight,
          );
          if (line.length == 0) continue;
          line.fits(width, height)
              ? lines.add(line)
              : problems.add(ProblemKind.outside);
        case 3:
          file.skip(3);
          file.skip(file.uint16() * 4);
          if (isShown) problems.add(ProblemKind.unknownStitch, 'curve');
        case 4:
          file.skip(23);
          if (isShown) problems.add(ProblemKind.unknownStitch, 'special');
        case 6: // Bead
          file.skip(2);
          final x = file.uint16() / 2, y = file.uint16() / 2;
          final color = file.uint8();
          file.skip(1 + 2);
          if (isShown) _addOrnament(OrnamentKind.bead, x, y, color);
        default:
          throw FormatException('Line of kind $kind', null, file.offset);
      }
    }
  }

  void _addOrnament(OrnamentKind kind, double x, double y, int color) {
    final ornament = Ornament(
      kind,
      x,
      y,
      _colorAt(color),
      millimetres: kind == OrnamentKind.bead ? colors[color].beadSize : null,
    );
    ornament.fits(width, height)
        ? ornaments.add(ornament)
        : problems.add(ProblemKind.outside);
  }
}

/// One line of the thread list. Its parts are in different places of the file.
class _Color {
  _Color({required this.color, required this.threads, this.beadSize});

  final int color;
  final List<Thread> threads;

  /// The length of a bead in millimetres.
  final double? beadSize;
  int? strands, lineStrands, lineColor;

  ChartColor toChartColor(int? usualStrands, int? usualLineStrands) =>
      ChartColor(
        color: color,
        threads: threads.length > 1
            ? threads
            : [
                for (final Thread(:brand, :code, :name) in threads)
                  Thread(
                    brand: brand,
                    code: code,
                    name: name,
                    strands: beadSize == null ? strands ?? usualStrands : null,
                  ),
              ],
        lineColor: lineColor == color ? null : lineColor,
        lineStrands: lineStrands ?? usualLineStrands,
      );
}
