import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:test/test.dart';

import 'byte_writer.dart';

/// A chart of 3 by 4 squares, as versions 5 to 7 write it.
///
/// The first column is red. The second one has two different three-quarter
/// stitches in its first square, and a quarter stitch at the bottom.
Uint8List oldFile(int version, {int type = 9, List<int>? end}) {
  final file = ByteWriter()
    ..text('PCStitch $version Pattern File', 256, filler: 0x20)
    ..zeros(8)
    ..uint16(3)
    ..uint16(4)
    ..uint16(16)
    ..uint16(16);
  if (version == 7) {
    file
      ..rgb(0xf0e0d0)
      ..uint8(0);
  }
  file
    ..text16('Ann')
    ..text16('')
    ..text16('Caf\xe9')
    ..text16('Aida')
    ..text16(r'{\rtf1 Hello}');
  const threads = [('321', 'red', 0xc72b3b), ('310', 'black', 0x000000)];
  switch (version) {
    case 5:
      file
        ..text('PCStitch 5 Floss Palette!', 25)
        ..uint16(2)
        ..text('DMC       Anchor    Coates    ', 30)
        ..text16('PCStitch Symbols')
        ..zeros(4);
      for (final (code, name, color) in threads) {
        file
          ..rgb(color)
          ..uint8(0)
          ..text(code, 10, filler: 0x20)
          ..text('9046', 20, filler: 0x20)
          ..text(name, 50, filler: 0x20)
          ..uint8(0x41)
          ..uint16(2)
          ..uint16(1);
      }
    case 6:
      file
        ..text('PCStitch 6 Floss Palette!', 25)
        ..uint16(0)
        ..text('DMC', 30, filler: 0x20)
        ..text('DMC', 10, filler: 0x20)
        ..uint16(2)
        ..text16('PCStitch Symbols')
        ..zeros(4);
      for (final (code, name, color) in threads) {
        file
          ..text(name, 30, filler: 0x20)
          ..rgb(color)
          ..uint8(0)
          ..text(code, 10, filler: 0x20)
          ..zeros(59)
          ..uint16(2)
          ..uint16(1)
          ..uint16(0)
          ..text(name, 30, filler: 0x20)
          ..zeros(5)
          ..text('Black', 25, filler: 0x20);
      }
    default:
      file
        ..text16('')
        ..text16('')
        ..uint16(2)
        ..uint16(1)
        ..text('PCStitch Floss Palette!!!', 25)
        ..zeros(4)
        ..uint16(2);
      for (final (code, name, color) in threads) {
        void thread(String brand, String code, String name, int color) => file
          ..text(brand, 33, filler: 0x20)
          ..text(code, 10, filler: 0x20)
          ..text(name, 30, filler: 0x20)
          ..zeros(4)
          ..rgb(color)
          ..uint8(0);
        thread('DMCDMC', code, name, color);
        code == '310'
            ? thread('DMCDMC', '3799', 'pewter gray', 0x424242)
            : thread('', '', '', 0xffffff);
        file.zeros(88);
      }
  }
  void run(int count, int color, int type) => file
    ..uint16(count)
    ..uint8(color)
    ..uint8(type);
  run(4, 1, 1);
  run(1, 1, 2);
  run(2, 0xff, 0xff);
  run(1, 2, type);
  run(3, 0xff, 0xff);
  run(1, 1, 7);
  // The second stitch of a square
  file
    ..int32(1)
    ..uint16(2)
    ..uint16(1);
  for (final (color, type) in [(2, 5), (255, 255), (255, 255), (255, 255)]) {
    file
      ..uint8(color)
      ..uint8(type);
  }
  // A knot in the middle of the third square of the second row
  file
    ..int32(1)
    ..uint16(6)
    ..uint16(4);
  version == 7 ? file.uint16(2) : file.uint8(2);
  // From the top left of the chart to the middle of the last square
  file.int32(1);
  for (final number in [1, 1, 1, 3, 4, 5]) {
    file.uint16(number);
  }
  version == 5 ? file.uint8(2) : file.uint16(2);
  for (final byte in end ?? List.filled(version == 7 ? 4 : 8, 0)) {
    file.uint8(byte);
  }
  return file.bytes;
}

/// The same chart as version 8 writes it, with a letter `/` made of
/// backstitch and a special stitch.
Uint8List newFile({
  int type = 41,
  int beads = 0,
  int beadSize = 22,
  String palette = '8a',
}) {
  final file = ByteWriter()
    ..text('PCStitch 8 Pattern File', 23)
    ..int32(12345)
    ..text32('')
    ..zeros(10)
    ..int32(1)
    ..zeros(12)
    ..text32('id')
    ..int32(80308)
    ..int32(2)
    ..int32(4)
    ..int32(3)
    ..int32(16)
    ..int32(16)
    ..text32('Aida')
    ..text32(r'{\rtf1 Hello}')
    ..text32('')
    ..text32('')
    ..text32('')
    ..text32('Ann')
    ..text32('Caf\xe9')
    ..text32('')
    // How it looks
    ..text32('Arial')
    ..zeros(8)
    ..text32('')
    ..zeros(2)
    ..text32('')
    ..uint8(0xff)
    ..rgb(0xf0e0d0)
    ..zeros(34)
    ..text32('')
    ..text32('')
    ..uint16(0xffff)
    ..text32('a picture to trace')
    ..zeros(24)
    ..text('PCStitch $palette Floss Palette', 25)
    ..int32(80308)
    ..int32(2)
    ..zeros(16);
  for (final strands in [2, 2, 2, 2, 2, 2, 1]) {
    file.int32(strands);
  }
  file.int32(2);
  for (final isBlend in [false, true]) {
    void thread(String code, String name, int color) => file
      ..text32('DMC')
      ..text32(code)
      ..text32('DMC                           ')
      ..int32(0)
      ..text32(name)
      ..uint16((color >> 16) * 0x101)
      ..uint16((color >> 8 & 0xff) * 0x101)
      ..uint16((color & 0xff) * 0x101)
      ..zeros(10)
      ..text32('');
    file
      ..int32(0)
      ..text32('')
      ..text32('')
      ..zeros(4)
      ..uint16(isBlend ? 0xffff : 0);
    if (isBlend) {
      thread('310', 'black', 0x000000);
      thread('3799', 'pewter gray', 0x424242);
    } else {
      thread('321', 'red', 0xc72b3b);
    }
    file
      ..zeros(20)
      ..uint16(1);
    for (var i = 0; i < 2; i++) {
      file
        ..text32('PCStitch Symbols 2')
        ..zeros(46);
    }
    file.int32(0);
    for (final strands in [-1, isBlend ? -1 : 3, -1, -1, -1, -1, -1, -1, -1]) {
      file.int32(strands);
    }
  }
  file
    ..uint16(0)
    ..int32(0)
    ..int32(0);

  /// A rectangle with stitches.
  void block(
    (int, int, int, int) place,
    List<(int, List<(int color, int type)>)> runs, {
    List<List<int>> lines = const [],
    List<List<int>> knots = const [],
    int beads = 0,
  }) {
    final (left, top, width, height) = place;
    for (final number in [left, top, width, height, 16, 16, 0]) {
      file.int32(number);
    }
    for (final (count, stitches) in runs) {
      file
        ..int32(count)
        ..int32(stitches.isEmpty ? -1 : stitches.length);
      for (final (color, type) in stitches) {
        file
          ..zeros(6)
          ..int32(color)
          ..int32(type);
      }
    }
    file.int32(lines.length);
    for (final line in lines) {
      line.take(6).forEach(file.uint16);
      file
        ..int32(line[6])
        ..int32(0)
        ..int32(20);
    }
    file.int32(knots.length);
    for (final knot in knots) {
      knot.take(3).forEach(file.uint16);
      file
        ..int32(-1)
        ..int32(knot[3])
        ..int32(0);
    }
    file
      ..int32(beads)
      ..zeros(beads * beadSize);
  }

  block(
    (0, 0, 3, 4),
    [
      (4, [(0, 1)]),
      (1, [(0, 31), (1, 34)]),
      (2, []),
      (1, [(1, type)]),
      (4, []),
    ],
    lines: [
      [0, 0, 1, 2, 3, 5, 1],
    ],
    knots: [
      [2, 1, 5, 1],
    ],
    beads: beads,
  );
  file
    ..int32(2)
    ..int32(4)
    ..text32('')
    ..text32('');
  for (final number in [1, 1, 1, 2, 1]) {
    file.int32(number);
  }
  block(
    (1, 1, 1, 2),
    [(2, [])],
    lines: [
      [0, 2, 1, 1, 0, 1, 1],
    ],
  );
  file
    ..int32(1)
    ..text32('CST')
    ..text32('Long Cross');
  for (final number in [0, 0, 0, 0, 1]) {
    file.int32(number);
  }
  block(
    (0, 0, 0, 0),
    [(0, [])],
    lines: [
      [2, 3, 1, 2, 3, 9, 0],
    ],
  );
  file.uint16(0);
  return file.bytes;
}

void main() {
  void checkChart(Chart chart) {
    expect((chart.width, chart.height), (3, 4));
    expect((chart.title, chart.author), ('Café', 'Ann'));
    expect((chart.fabric.name, chart.fabric.countPerInch), ('Aida', 16));
    expect(chart.full, [1, 0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0]);
    expect(chart.partCells.toList().sublist(0, 2), [1, 1]);
    expect(chart.parts.take(3), const [
      PartStitch.threeQuarter(bare: Corner.bottomRight, color: 1),
      PartStitch.threeQuarter(bare: Corner.topLeft, color: 2),
      PartStitch.quarter(Corner.topLeft, 2),
    ]);
    expect(chart.partCells[2], 10);
    final line = chart.lines.first;
    expect(
      (line.x1, line.y1, line.x2, line.y2, line.color),
      (0, 0, 2.5, 3.5, 2),
    );
    final knot = chart.ornaments.single;
    expect(
      (knot.kind, knot.x, knot.y, knot.color),
      (OrnamentKind.knot, 2.5, 1.5, 2),
    );
    expect(chart.palette.first.color, 0xc72b3b);
  }

  for (final version in [5, 6, 7]) {
    test('reads version $version', () {
      final opened = openCharts(oldFile(version)).single;
      final chart = opened.chart;
      checkChart(chart);
      expect(chart.parts[3], const PartStitch.half(slash: true, color: 1));
      expect(chart.partCells[3], 11);
      expect(chart.fabric.color, version == 7 ? 0xf0e0d0 : 0xffffff);
      final [red, black] = chart.palette;
      expect((red.code, red.threads.single.name), ('DMC 321', 'red'));
      expect((red.threads.single.strands, red.lineStrands), (2, 1));
      expect(black.code, version == 7 ? 'DMC 310 + DMC 3799' : 'DMC 310');
      expect(
        [for (final problem in opened.problems) problem.kind],
        [if (version < 7) ProblemKind.untested],
      );
    });
  }

  test('reads version 8', () {
    final opened = openCharts(newFile()).single;
    final chart = opened.chart;
    checkChart(chart);
    expect(chart.fabric.color, 0xf0e0d0);
    final [red, black] = chart.palette;
    expect((red.code, red.threads.single.strands), ('DMC 321', 3));
    expect((black.code, black.lineStrands), ('DMC 310 + DMC 3799', 1));
    expect(opened.problems, isEmpty);
    // The letter and the special stitch are in their own places.
    final [_, letter, special] = chart.lines;
    expect((letter.x1, letter.y1, letter.x2, letter.y2), (1, 3, 2, 1));
    expect(letter.kind, LineKind.backstitch);
    expect((special.x1, special.y1, special.x2, special.y2), (2, 3, 3, 4));
    expect(special.kind, LineKind.straight);
  });

  test('says which stitches it leaves out', () {
    for (final bytes in [oldFile(7, type: 8), newFile(type: 77)]) {
      final opened = openCharts(bytes).single;
      expect(opened.problems.single.kind, ProblemKind.unknownStitch);
      expect(opened.problems.single.count, 1);
      expect(
        opened.chart.parts,
        isNot(contains(const PartStitch.quarter(Corner.topLeft, 2))),
      );
    }
    final more = openCharts(oldFile(7, end: [2, 0, 0, 0, 1, 2, 3])).single;
    expect(more.problems.single.kind, ProblemKind.other);
    expect(more.problems.single.count, 2);
    // Often there is an empty one.
    final empty = [1, 0, 0, 0, 0x20, 0x20, 0x20, 0x20, 0, 0];
    expect(openCharts(oldFile(7, end: empty)).single.problems, isEmpty);
  });

  test('counts the beads of version 8, and reads all the rest', () {
    final plain = openCharts(newFile()).single.chart;
    for (final (beads, size) in [(1, 18), (5, 22), (300, 30)]) {
      final opened = openCharts(newFile(beads: beads, beadSize: size)).single;
      expect('${opened.problems}', '[$beads × unknownStitch (bead)]');
      expect(opened.chart.full, plain.full);
      expect(opened.chart.parts, plain.parts);
      expect(opened.chart.ornaments.length, plain.ornaments.length);
    }
  });

  test('refuses what it does not know', () {
    final unknown = throwsA(isA<UnknownVersionException>());
    for (final version in ['4', '9', '10']) {
      final bytes = oldFile(7);
      bytes.setAll(9, '$version Pattern File '.codeUnits);
      expect(() => openCharts(bytes), unknown, reason: version);
    }
    expect(() => openCharts(newFile(palette: '9b')), unknown);
    // No bead can be this small.
    expect(() => openCharts(newFile(beads: 1, beadSize: 3)), unknown);
    // Something is left, so something before it may have been read wrongly.
    expect(
      () => openCharts(oldFile(6, end: List.filled(20, 0))),
      throwsFormatException,
    );
  });
}
