import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:test/test.dart';

/// Everything in [chart], in an order that doesn't depend on the file.
List<String> _contentsOf(Chart chart, [Marks? marks]) {
  String done(int number) => marks?.isDone(number) ?? false ? ' done' : '';
  final result = [
    '${chart.width} x ${chart.height}, ${chart.fabric.countPerInch}, '
        '${chart.fabric.color}, ${chart.fabric.name}',
    '${chart.title} | ${chart.author} | ${chart.copyright}',
    for (final color in chart.palette)
      '${color.color} ${color.lineColor} ${[for (final t in color.threads) '${t.brand}/${t.code}/${t.name}/${t.strands}']}',
  ];
  final stitches = [
    for (final (cell, color) in chart.full.indexed)
      if (color > 0) '$cell: $color${done(cell)}',
    for (final (i, stitch) in chart.parts.indexed)
      '${chart.partCells[i]}: $stitch${done(chart.firstPart + i)}',
    for (final (i, piece) in chart.pieces.indexed)
      '$piece ${piece.line.kind.name} ${piece.line.color}'
          '${done(chart.firstPiece + i)}',
    for (final (i, item) in chart.ornaments.indexed)
      '${item.x} ${item.y} ${item.kind.name} ${item.color} '
          // The format has only whole sizes.
          '${item.millimetres?.remainder(1) == 0 ? item.millimetres : ''}'
          '${done(chart.firstOrnament + i)}',
  ]..sort();
  return result + stitches;
}

/// One of everything that Labra can show.
Chart _full() => Chart(
  title: 'Fish & "chips" <1>',
  author: 'Ann\nB',
  copyright: '© 2026',
  width: 6,
  height: 3,
  fabric: const Fabric(name: 'Linen', countPerInch: 12.5, color: 0xfff8e7),
  palette: const [
    ChartColor(
      color: 0x23725c,
      lineColor: 0x00ffff,
      threads: [
        Thread(brand: 'DMC', code: '943', name: 'Turquoise', strands: 2),
      ],
    ),
    ChartColor(
      color: 0x223344,
      threads: [
        Thread(brand: 'DMC', code: '823', name: 'Navy', strands: 1),
        Thread(brand: 'DMC', code: '3799', name: 'Gray', strands: 2),
      ],
    ),
    ChartColor(color: 0x010203),
  ],
  full: Uint16List.fromList([1, 2, 3, ...List.filled(15, 0)]),
  parts: {
    for (final (i, corner) in Corner.values.indexed) ...{
      // Two of the same size, and one large with one small.
      6 + i: [
        PartStitch.threeQuarter(bare: corner, color: 1),
        PartStitch.threeQuarter(bare: corner.opposite, color: 2),
      ],
      12 + i: [
        PartStitch.quarter(corner, 3),
        PartStitch.threeQuarter(bare: corner, color: 1),
      ],
    },
    3: const [
      PartStitch.half(slash: true, color: 1),
      PartStitch.half(slash: false, color: 2),
    ],
    4: const [
      PartStitch.quarter(Corner.topLeft, 1),
      PartStitch.quarter(Corner.bottomRight, 2),
      PartStitch.petite(Corner.topRight, 3),
    ],
    5: const [
      PartStitch.half(slash: false, color: 1),
      PartStitch.quarter(Corner.topRight, 1),
    ],
    10: const [PartStitch.threeQuarter(bare: Corner.topLeft, color: 3)],
  },
  lines: const [
    LineStitch(0, 0, 4, 0, 1),
    LineStitch(0.5, 1, 2.25, 3, 2),
    LineStitch(5, 3, 1, 1, 3, kind: LineKind.straight),
  ],
  ornaments: const [
    Ornament(OrnamentKind.knot, 1.5, 1.5, 1),
    Ornament(OrnamentKind.bead, 2, 2, 2, millimetres: 3),
    Ornament(OrnamentKind.button, 3, 1.5, 3),
    Ornament(OrnamentKind.sequin, 4, 1, 1),
  ],
);

void main() {
  test('every kind of stitch comes back', () {
    final chart = _full();
    final opened = openCharts(writeOxs(chart)).single;
    expect(_contentsOf(opened.chart), _contentsOf(chart));
    expect(opened.problems, isEmpty);
    expect(opened.marks.counts.fold(0, (sum, c) => sum + c.done.total), 0);
  });

  test('done stitches come back, one by one', () {
    final chart = _full();
    // Each stitch alone, so that none takes another one with it.
    for (var number = 0; number < chart.numberCount; number++) {
      if (chart.colorOf(number) == 0) continue;
      final marks = Marks(chart)..put([number], Mark.done);
      final opened = openCharts(writeOxs(chart, marks: marks)).single;
      expect(
        _contentsOf(opened.chart, opened.marks),
        _contentsOf(chart, marks),
      );
    }
  });

  test('a mistake or a parked thread isn’t done', () {
    final chart = _full();
    final marks = Marks(chart)
      ..put([0], Mark.mistake)
      ..put([1], Mark.parkedTopLeft);
    expect(utf8.decode(writeOxs(chart, marks: marks)), isNot(contains('mark')));
  });

  test('two colours in one item, as other programs do it', () {
    final text = utf8.decode(writeOxs(_full()));
    final squares = [
      for (final match in RegExp(
        r'<partstitch x="(\d)" y="[12]"',
      ).allMatches(text))
        match[1],
    ];
    expect(squares.length, 9);
    expect(text, contains('direction="1" objecttype="qf1"'));
  });

  final folder = Directory('../../test_files');
  test('real charts come back', () {
    var count = 0;
    for (final file in folder.listSync(recursive: true).whereType<File>()) {
      if (!RegExp(r'\.(oxs|xsd|pat|fcjson)$').hasMatch(file.path)) continue;
      final List<OpenedChart> charts;
      try {
        charts = openCharts(file.readAsBytesSync());
      } on Exception {
        continue;
      }
      for (final opened in charts) {
        final again = openCharts(writeOxs(opened.chart, marks: opened.marks))
            .single;
        String stitches(OpenedChart opened) => _contentsOf(
          opened.chart,
          opened.marks,
        ).skip(2 + opened.chart.palette.length).join('\n');
        expect(
          stitches(again) == stitches(opened),
          isTrue,
          reason: 'File ${count + 1}',
        );
        expect(again.chart.palette.length, opened.chart.palette.length);
        for (final (i, color) in opened.chart.palette.indexed) {
          expect(again.chart.palette[i].code, color.code);
        }
        count++;
      }
    }
    expect(count, greaterThan(15));
  }, skip: folder.existsSync() ? false : 'Needs the test files');
}
