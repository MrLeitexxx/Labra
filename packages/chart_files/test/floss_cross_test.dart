import 'dart:convert';
import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:test/test.dart';

Uint8List flossCrossFile({
  List<Object?> cross = const [0, 1, null, -1, 1, 0],
  List<Object?> backstitch = const [],
  Object? kind = 'cr',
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
            {'tp': kind, 'fi': 0, 'fis': ?corners},
          ],
          'layers': [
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
    // The format isn't published, so the user should check the chart.
    expect(opened.problems.single.kind, ProblemKind.untested);
  });

  test('counts what it can’t read', () {
    String problems(Uint8List bytes) =>
        '${openCharts(bytes).single.problems.skip(1)}';
    expect(
      problems(flossCrossFile(backstitch: [{}, {}, {}])),
      '(3 × unknownStitch (backstitch))',
    );
    expect(problems(flossCrossFile(kind: 'hf')), '(2 × unknownStitch (hf))');
    expect(
      problems(flossCrossFile(cross: [0, 0, 0, 0, 0, 7])),
      '(1 × unknownColor)',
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
    expect('${opened.problems.skip(1)}', '(2 × unknownColor)');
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
