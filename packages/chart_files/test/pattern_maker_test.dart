import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:test/test.dart';

import 'byte_writer.dart';

/// A chart of 3 by 2 squares, as Pattern Maker writes it.
///
/// [special] adds a special stitch and a curve, which Labra can't show.
Uint8List patternMakerFile({
  int major = 4,
  int minor = 8,
  bool special = false,
  int color = 0,
}) {
  final file = ByteWriter()
    ..uint16(0x0510)
    ..zeros(4)
    ..uint16(minor)
    ..uint16(major)
    ..uint16(12)
    ..uint16(4)
    ..zeros(727)
    ..uint16(3)
    ..uint16(2)
    ..int32(2)
    ..uint16(special ? 6 : 4)
    ..uint16(18)
    ..uint16(18)
    ..zeros(6)
    // The colours: a thread, a blend and a bead
    ..uint16(3);
  for (final (brand, code, name, color, blend, isBead) in [
    (0, '321', 'Red', 0xc72b3b, <String>[], false),
    (252, '1', '', 0x5a9bd4, ['334', '3325'], false),
    (200, '00968', '\xca\xf0\xe0\xf1\xed\xfb\xe9', 0xe04040, <String>[], true),
  ]) {
    file
      ..zeros(2)
      ..uint8(brand)
      ..text(code, 11)
      ..text(name, 41)
      ..rgb(color)
      ..uint8(0)
      ..uint16(blend.length);
    for (var i = 0; i < 4; i++) {
      file
        ..uint8(0)
        ..text(blend.elementAtOrNull(i) ?? '', 11);
    }
    for (var i = 0; i < 4; i++) {
      file.uint8(i < blend.length ? i + 1 : 0);
    }
    file
      ..int32(isBead ? 1 : 0)
      ..uint16(25)
      ..uint16(15)
      ..zeros(2);
  }
  file.zeros(3 * 2);
  for (var i = 0; i < 3 * 9; i++) {
    i == 4 ? file.text16('A note') : file.uint16(0);
  }
  for (final (full, back) in [(3, 1), (0, 0), (0, 0)]) {
    file
      ..uint16(full)
      ..zeros(4)
      ..uint16(back)
      ..zeros(8);
  }
  // The second colour has another one for its lines.
  file
    ..zeros(2400)
    ..zeros(10)
    ..uint16(1)
    ..rgb(0x112233)
    ..zeros(5)
    ..zeros(238 * 10)
    ..zeros(240 * (4 + 40 + 53))
    ..zeros(3 * 12 + 380 + 56)
    ..text('Ecru', 41)
    ..rgb(0xfff8e8)
    ..zeros(65)
    ..text('Pigs', 41)
    ..text('Ann', 41)
    ..text('Company', 41)
    ..text('(c) Ann', 201)
    ..text('', 2049)
    ..zeros(6)
    ..text('Aida', 41)
    ..zeros(206);
  for (final strands in [2, 2, 2, 2, 2, 1, 1]) {
    file.uint16(strands);
  }
  file.zeros(38 + 32 + 16412 + 512);

  // The squares: 2 × red, one bare, and two with small stitches
  const bare = 0x0f000000;
  final squares = [
    0x40000000 | 2 << 16, color << 16, bare, //
    0x80000000, 0x80000000 | 1 << 16, 1 << 16,
  ];
  _scramble(file, squares);
  for (final (kinds, petites, colors) in [
    // A backslash and the quarter at the top right, both red, are a
    // three-quarter stitch. Blue has the rest.
    (1 | 8 | 16, 0, [0, 0, 0, 1, 0, 0]),
    // A slash, and a petite at the bottom right
    (2, 8, [0, 1, 0, 0, 0, 0]),
  ]) {
    file
      ..uint8(kinds)
      ..uint8(petites);
    colors.forEach(file.uint8);
    file.zeros(2);
  }

  // The shapes of special stitches: one that isn't there, and one with a line
  file
    ..zeros(2)
    ..uint16(2)
    ..uint16(0)
    ..uint16(4)
    ..zeros(2)
    ..text('sps1', 4)
    ..zeros(514);
  for (var i = 0; i < 3; i++) {
    file
      ..zeros(10)
      ..uint16(0x0510)
      ..uint16(i == 0 ? 1 : 0);
    if (i == 0) {
      file
        ..uint16(2)
        ..zeros(12);
    }
  }

  // In half squares
  file
    ..uint16(2)
    ..uint16(0)
    ..uint16(0)
    ..uint16(1)
    ..uint16(6)
    ..uint16(4)
    ..uint8(1)
    ..uint8(0)
    ..uint16(5)
    ..uint16(0)
    ..uint16(0)
    ..uint16(0)
    ..uint16(2)
    ..uint16(4)
    ..uint8(0)
    ..uint8(0)
    ..uint16(1)
    ..uint16(0)
    ..uint16(3)
    ..uint16(2)
    ..zeros(4)
    ..uint8(1)
    ..uint8(0)
    ..uint16(6)
    ..uint16(0)
    ..uint16(4)
    ..uint16(1)
    ..uint8(2)
    ..uint8(0)
    ..uint16(90);
  if (special) {
    file
      ..uint16(4)
      ..zeros(23)
      ..uint16(3)
      ..zeros(3)
      ..uint16(2)
      ..zeros(8);
  }
  file
    ..int32(1)
    ..zeros(100);
  return file.bytes;
}

/// Writes numbers as Pattern Maker does, in two blocks.
void _scramble(ByteWriter file, List<int> numbers) {
  const mask = 0xffffffff;
  final start = [0x9e3779b9, 0x7f4a7c15, 0xf39cc060, 0x5cedc834];
  start.forEach(file.int32);
  var key =
      (start[0] << 24 |
          (start[1] >> 8 & 0xff) << 16 |
          (start[2] >> 16 & 0xff) << 8 |
          start[3] & 0xff) &
      mask;
  var sum = start[0], turn = 0;
  for (final block in [numbers.take(3), numbers.skip(3)]) {
    file.int32(block.length);
    for (final number in block) {
      file.int32(number ^ key ^ sum);
      final by = (start[turn ~/ 4] >> turn % 4) % 32;
      key = (key << by | key >> 32 - by) & mask;
      sum = (sum + start[1]) & mask;
      turn = (turn + 1) % 16;
    }
  }
}

void main() {
  test('reads a file from Pattern Maker', () {
    final opened = openCharts(patternMakerFile()).single;
    final chart = opened.chart;
    expect(opened.problems, isEmpty);
    expect((chart.width, chart.height), (3, 2));
    expect(
      (chart.title, chart.author, chart.copyright),
      ('Pigs', 'Ann', '(c) Ann'),
    );
    expect(
      (chart.fabric.name, chart.fabric.countPerInch, chart.fabric.color),
      ('Aida, Ecru', 18, 0xfff8e8),
    );
    expect(chart.full, [1, 1, 0, 0, 0, 2]);
    expect(chart.partCells, [3, 3, 4, 4]);
    expect(
      chart.parts,
      unorderedEquals(const [
        PartStitch.threeQuarter(bare: Corner.bottomLeft, color: 1),
        PartStitch.quarter(Corner.bottomLeft, 2),
        PartStitch.half(slash: true, color: 2),
        PartStitch.petite(Corner.bottomRight, 1),
      ]),
    );
  });

  test('reads its threads', () {
    final chart = openCharts(patternMakerFile()).single.chart;
    final [red, blue, bead] = chart.palette;
    expect((red.code, red.threads.single.name), ('DMC 321', 'Red'));
    expect((red.threads.single.strands, red.lineStrands), (3, 1));
    expect(red.lineColor, isNull);
    expect(blue.code, 'DMC 334 + DMC 3325');
    expect([for (final thread in blue.threads) thread.strands], [1, 2]);
    expect((blue.lineColor, blue.lineStrands), (0x112233, 2));
    expect(bead.code, 'Mill Hill Glass Seed Bead 00968');
    // The name was written on a Russian PC.
    expect(bead.threads.single.name, 'Красный');
  });

  test('reads its lines, knots and beads', () {
    final chart = openCharts(patternMakerFile()).single.chart;
    final [back, straight] = chart.lines;
    expect((back.x1, back.y1, back.x2, back.y2), (0, 0.5, 3, 2));
    expect((back.color, back.kind), (2, LineKind.backstitch));
    expect((straight.color, straight.kind), (1, LineKind.straight));
    final [knot, bead] = chart.ornaments;
    expect(
      (knot.kind, knot.x, knot.y, knot.color),
      (OrnamentKind.knot, 1.5, 1, 2),
    );
    expect(
      (bead.kind, bead.x, bead.y, bead.color, bead.millimetres),
      (OrnamentKind.bead, 2, 0.5, 3, 2.5),
    );
  });

  test('says which stitches it leaves out', () {
    final opened = openCharts(patternMakerFile(special: true)).single;
    expect('${opened.problems}', contains('1 × unknownStitch (special)'));
    expect('${opened.problems}', contains('1 × unknownStitch (curve)'));
    expect(opened.chart.lines, hasLength(2));
  });

  test('is careful with other versions', () {
    expect(
      openCharts(patternMakerFile(minor: 6)).single.problems.single.kind,
      ProblemKind.untested,
    );
    expect(
      () => openCharts(patternMakerFile(major: 3)),
      throwsA(isA<UnknownVersionException>()),
    );
    expect(() => openCharts(patternMakerFile(color: 9)), throwsFormatException);
  });
}
