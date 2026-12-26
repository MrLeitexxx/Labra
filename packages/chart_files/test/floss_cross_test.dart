import 'dart:convert';
import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:test/test.dart';

Uint8List flossCrossFile({
  List<Object?> cross = const [0, 1, null, -1, 1, 0],
  List<Object?> backstitch = const [],
  Object? kind = 'cr',
  int floss = 0,
  int layers = 1,
  List<Object?>? corners,
  List<num> black = const [0, 0, 0],
}) => utf8.encode(
  jsonEncode({
    'sv': 1,
    'v': 129,
    'software': 'FlossCross',
    'model': {
      'images': [
        {
          'name': 'dragon',
          'width': 3,
          'height': 2,
          'flossIndexes': [
            {'id': '310', 'name': 'Black', 'rgb': black, 'sys': 'DMC'},
            {
              'id': '321',
              'name': 'Red',
              'rgb': [199, 43, 59],
              'sys': 'DMC',
            },
          ],
          'crossIndexes': [
            {'tp': 'cr', 'fi': 1},
            {'tp': kind, 'fi': floss, 'fis': ?corners},
          ],
          'layers': [
            for (var i = 0; i < layers; i++)
              {
                'width': 3,
                'height': 2,
                'position': {'top': 0, 'left': 0},
                'cross': cross,
                'backstitch': backstitch,
              },
          ],
          'defaults': {'crossStrands': 2, 'bsStrands': 1},
          'cloth': {
            'color': [241, 234, 237],
            'type': 'aida',
          },
        },
      ],
    },
    'info': {'title': 'Dragon'},
  }),
);

void main() {
  test('reads full stitches', () {
    final opened = openCharts(flossCrossFile()).single;
    final chart = opened.chart;
    expect((chart.title, chart.width, chart.height), ('Dragon', 3, 2));
    expect(chart.full, [2, 1, 0, 0, 1, 2]);
    final red = chart.palette.last;
    expect((red.code, red.color), ('DMC 321', 0xc72b3b));
    expect((red.threads.single.strands, red.lineStrands), (2, 1));
    expect((chart.fabric.name, chart.fabric.color), ('aida', 0xf1eaed));
    expect(opened.problems, isEmpty);
  });

  test('counts what it can’t read', () {
    String problems(Uint8List bytes) => '${openCharts(bytes).single.problems}';
    expect(
      problems(flossCrossFile(backstitch: [{}, {}, {}])),
      '[3 × unknownStitch (backstitch)]',
    );
    // Probably a half stitch the other way, but no file has shown it yet.
    expect(problems(flossCrossFile(kind: 'hc1')), '[2 × unknownStitch (hc1)]');
    expect(
      problems(flossCrossFile(kind: 'qt1', floss: 5)),
      '[2 × unknownColor]',
    );
    expect(problems(flossCrossFile(kind: 'qf1')), '[2 × unknownStitch (qf1)]');
    expect(
      problems(flossCrossFile(cross: [0, 0, 0, 0, 0, 7])),
      '[1 × unknownColor]',
    );
  });

  test('reads a square with petites, from left to right', () {
    final file = flossCrossFile(kind: 'pt', corners: [1, null, 0, 9]);
    final opened = openCharts(file).single;
    expect(opened.chart.full, [2, 0, 0, 0, 0, 2]);
    expect(opened.chart.partCells, [1, 1, 4, 4]);
    expect(opened.chart.parts.take(2), const [
      PartStitch.petite(Corner.topLeft, 2),
      PartStitch.petite(Corner.bottomLeft, 1),
    ]);
    expect('${opened.problems}', '[2 × unknownColor]');
  });

  test('reads each kind of part stitch', () {
    const half = PartStitch.half(slash: true, color: 2);
    const small = PartStitch.quarter, most = PartStitch.threeQuarter;
    for (final (kind, expected) in [
      ('hc2', [const PartStitch.half(slash: true, color: 1)]),
      ('bi1', [half, const PartStitch.half(slash: false, color: 1)]),
      ('qt1', [most(bare: Corner.topRight, color: 1)]),
      ('qt2', [most(bare: Corner.bottomRight, color: 1)]),
      ('qt3', [most(bare: Corner.bottomLeft, color: 1)]),
      ('qt4', [most(bare: Corner.topLeft, color: 1)]),
      for (final (kind, corner) in const [
        ('qf1', Corner.topRight),
        ('qf2', Corner.bottomRight),
        ('qf3', Corner.bottomLeft),
        ('qf4', Corner.topLeft),
      ])
        (kind, [most(bare: corner, color: 2), small(corner, 1)]),
    ]) {
      final file = flossCrossFile(kind: kind, corners: [1, 0]);
      final OpenedChart(:chart, :problems) = openCharts(file).single;
      expect(chart.full, [2, 0, 0, 0, 0, 2], reason: kind);
      expect(
        [
          for (final (i, part) in chart.parts.indexed)
            if (chart.partCells[i] == 1) part,
        ],
        unorderedEquals(expected),
        reason: kind,
      );
      expect(problems, isEmpty, reason: kind);
    }
  });

  test('reads backstitch', () {
    final file = flossCrossFile(
      backstitch: [
        {
          'c': 1,
          'p': [
            [0, 0, 1.5, 2],
            [2, 1, 9, 1],
          ],
        },
        {
          'c': 7,
          'p': [
            [0, 0, 1, 1],
          ],
        },
      ],
    );
    final OpenedChart(:chart, :problems) = openCharts(file).single;
    final line = chart.lines.single;
    expect((line.x1, line.y1, line.x2, line.y2), (0, 0, 1.5, 2));
    expect((line.color, line.kind), (2, LineKind.backstitch));
    expect('$problems', '[1 × outside, 1 × unknownColor]');
  });

  test('says so if there are layers, which no real file has shown yet', () {
    final opened = openCharts(flossCrossFile(layers: 2)).single;
    expect('${opened.problems}', '[1 × untested (FlossCross)]');
  });

  test('reads colours with decimals, as newer versions write them', () {
    final file = flossCrossFile(black: [50.2, 123, 139.8]);
    expect(openCharts(file).single.chart.palette.first.color, 0x327b8c);
  });

  test('refuses squares that don’t fit', () {
    expect(
      () => openCharts(flossCrossFile(cross: [0, 1])),
      throwsFormatException,
    );
  });
}
