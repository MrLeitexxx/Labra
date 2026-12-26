@TestOn('vm')
library;

import 'dart:io';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:test/test.dart';

import '../../../tool/test_files.dart';

/// Patterns on the development PC. Many are copyrighted, so they aren't in the
/// repository, and these tests are skipped elsewhere.
const _folder = '../../test_files';

OpenedChart _open(String name) =>
    openCharts(testFile(_folder, name).readAsBytesSync()).first;

/// How many full stitches, corners with part stitches, and squares of line
/// each thread has. Programs may write part stitches in different ways, so
/// this doesn't compare their kinds.
Map<String, (int, double)> _byThread(Chart chart) => {
  for (final (i, count) in chart.count().indexed)
    if (count.all.total > 0)
      chart.palette[i].code: (
        count.all.full,
        (count.all.length * 1000).roundToDouble() / 1000,
      ),
};

void main() {
  final skip = Directory(_folder).existsSync() ? null : 'No test files here';

  test('chart_a is the same from Bizzilla and OXS', () {
    final a = _open('chart_a.bizzilla').chart, b = _open('chart_a.oxs').chart;
    expect((a.width, a.height), (480, 270));
    expect(_byThread(a), hasLength(294));
    expect(_byThread(b), _byThread(a));
    String codeAt(Chart chart, int i) =>
        chart.full[i] == 0 ? '' : chart.palette[chart.full[i] - 1].code;
    for (var i = 0; i < a.full.length; i++) {
      if (codeAt(a, i) != codeAt(b, i)) fail('Square $i differs');
    }
  }, skip: skip);

  test('part stitches and backstitch are the same too', () {
    final a = _open('stitches test.bizzilla').chart;
    final b = _open('stitches test.oxs').chart;
    expect(_byThread(b), _byThread(a));
    expect(
      {for (final cell in b.partCells) cell},
      {for (final cell in a.partCells) cell},
    );
    for (final cell in a.partCells) {
      Set<String> codes(Chart chart) => {
        for (final number in chart.stitchesIn(cell))
          chart.palette[chart.colorOf(number) - 1].code,
      };
      expect(codes(b), codes(a), reason: 'square $cell');
    }
  }, skip: skip);

  test('files from other programs', () {
    for (final (name, full, parts, lines, ornaments) in [
      ('Festive Capy.oxs', 2675, 0, 504, 8),
      ('Piggies.oxs', 1000, 55, 1105, 18),
      ('rainbow.oxs', 49, 0, 0, 0),
      ('floral-teacup.oxs', 3179, 0, 0, 0),
    ]) {
      final opened = _open('other programs/$name');
      final all = Tally();
      for (final count in opened.chart.count()) {
        all.add(count.all);
      }
      expect(opened.problems, isEmpty, reason: name);
      expect(
        (all.full, all.parts, opened.chart.lines.length, all.knots + all.beads),
        (full, parts, lines, ornaments),
        reason: name,
      );
    }
  }, skip: skip);

  test('PCStitch charts have as many symbols as their PDFs', () {
    // How often each symbol is on the page that PCStitch printed.
    const printed = {
      '1': [
        576, 391, 235, 227, 219, 218, 217, 205, 191, 163, 147, 143, 101, //
        100, 97, 86, 63, 62,
      ],
      '2': [
        4419, 897, 514, 406, 200, 135, 122, 119, 109, 36, 32, 14, //
      ],
      '3': [161, 88, 79, 74, 23, 1],
      '4': [693, 251, 224, 183, 89, 75, 60, 22],
      '5': [748, 180],
      '6': [
        621, 584, 473, 441, 365, 359, 351, 261, 252, 226, 151, //
      ],
      '7': [152, 101, 40, 27, 16, 2],
      '8': [
        2177, 1629, 1293, 1281, 1097, 1073, 669, 573, 465, 445, 417, 357, //
        329, 125, 97, 81, 9,
      ],
      '9': [541, 136, 65, 26, 23, 11, 3],
      '10': [216, 161, 117, 38],
      '11': [260, 196],
      '12': [313, 148, 145, 135, 23, 19, 14, 6, 6, 3, 3, 3],
      '13': [319, 319, 319, 70, 44, 25],
      '14': [252, 119, 117, 94, 49, 43, 31, 29, 19, 19, 7, 6],
    };
    for (final MapEntry(key: name, value: expected) in printed.entries) {
      final opened = _open('PCStitch/$name.pat');
      expect(opened.problems, isEmpty, reason: name);
      final bytes = testFile(_folder, 'PCStitch/$name.pat').readAsBytesSync();
      // Version 8 has the list of symbols on the same page, and another one
      // for the knots.
      final hasList = bytes[9] == '8'.codeUnitAt(0);
      final counts = [
        for (final ColorCount(all: Tally(:full, :parts, knots: ornaments))
            in opened.chart.count())
          if (full + parts + ornaments > 0)
            full +
                parts +
                ornaments +
                (hasList && full + parts > 0 ? 1 : 0) +
                (hasList && ornaments > 0 ? 1 : 0),
      ]..sort((a, b) => b - a);
      expect(counts, expected, reason: name);
    }
  }, skip: skip);

  test('a Pattern Maker chart has the counts of its PDF', () {
    // Each line of the thread list: full stitches, and quarter stitches.
    const printed = [
      ('DMC 164', 376, 0), ('DMC 164', 47, 0), ('DMC 165', 92, 0), //
      ('DMC 166', 121, 0), ('DMC 307', 200, 0), ('DMC 310', 3, 3),
      ('DMC 336', 15, 0), ('DMC 371', 158, 0), ('DMC 372', 296, 0),
      ('DMC 372', 86, 0), ('DMC 415', 125, 0), ('DMC 433', 55, 5),
      ('DMC 435', 82, 0), ('DMC 445', 112, 0), ('DMC 445', 34, 0),
      ('DMC 519', 34, 0), ('DMC 640', 241, 4), ('DMC 640', 92, 0),
      ('DMC 772', 241, 0), ('DMC 772', 51, 0), ('DMC 825', 26, 0),
      ('DMC 828', 11, 0), ('DMC 890', 24, 0), ('DMC 898', 64, 0),
      ('DMC 904', 132, 0), ('DMC 905', 41, 0), ('DMC 906', 190, 0),
      ('DMC 907', 127, 0), ('DMC 977', 18, 0), ('DMC 989', 140, 0),
      ('DMC 995', 16, 0), ('DMC 996', 14, 0), ('DMC 3032', 129, 2),
      ('DMC 3033', 168, 5), ('DMC 3046', 34, 0), ('DMC 3047', 93, 0),
      ('DMC 3371', 71, 3), ('DMC 3776', 16, 6), ('DMC 3787', 64, 11),
      ('DMC B5200', 82, 0), ('DMC 3776', 43, 0),
      ('DMC 371 + DMC 435', 76, 0), ('DMC 307 + DMC 166', 83, 0),
      ('DMC 3033 + DMC 372', 176, 0), ('DMC 164 + DMC 772', 224, 0),
      ('DMC 519 + DMC 977', 12, 0), ('DMC 828 + DMC 3033', 72, 0),
      ('DMC 825 + DMC 3776', 18, 0), ('DMC 825 + DMC 3843', 13, 0),
    ];
    // The length of the lines, as centimetres of 14 squares each
    const printedLines = [33.8, 13.9, 55.1, 26.7, 0.7, 25.8];

    final Chart(:palette, :lines, :parts, :ornaments, :count) = _open(
      'Вишивка.xsd',
    ).chart;
    final counts = [
      for (final (i, ColorCount(:all)) in count().indexed)
        if (all.full + all.parts > 0) (palette[i].code, all.full, all.parts),
    ];
    expect(counts, unorderedEquals(printed));
    expect(parts.every((stitch) => stitch.kind == PartKind.quarter), isTrue);
    expect(ornaments, hasLength(2));
    final lengths = <int, double>{};
    for (final line in lines) {
      lengths.update(
        line.color,
        (length) => length + line.length / 14,
        ifAbsent: () => line.length / 14,
      );
    }
    final colors = lengths.keys.toList()..sort();
    for (final (i, color) in colors.indexed) {
      expect(lengths[color], closeTo(printedLines[i], 0.06));
    }
  }, skip: skip);

  test('piggies is the same from Pattern Maker and OXS', () {
    final a = _open('other programs/piggies.xsd').chart;
    final b = _open('other programs/Piggies.oxs').chart;
    String codeAt(Chart chart, int i) =>
        chart.full[i] == 0 ? '' : chart.palette[chart.full[i] - 1].code;
    expect((a.width, a.height), (b.width, b.height));
    for (var i = 0; i < a.full.length; i++) {
      if (codeAt(a, i) != codeAt(b, i)) fail('Square $i differs');
    }
  }, skip: skip);

  test('special stitches are counted, not forgotten', () {
    final opened = _open('other programs/specials.xsd');
    expect('${opened.problems}', '[76 × unknownStitch (special)]');
  }, skip: skip);

  test('every file survives being saved as a project', () {
    final files = Directory(_folder).listSync(recursive: true);
    for (final file in files.whereType<File>()) {
      final bytes = file.readAsBytesSync();
      final OpenedChart opened;
      try {
        opened = openCharts(bytes).first;
      } on UnsupportedFileException {
        continue;
      }
      final copy = LabraProject.decode(
        LabraProject(
          id: LabraProject.newId(),
          title: 'x',
          marks: opened.marks,
          original: OriginalFile(file.path, bytes),
        ).encode(),
      ).chart;
      final chart = opened.chart;
      expect(copy.full, chart.full, reason: file.path);
      expect(copy.parts, chart.parts, reason: file.path);
      expect(copy.partCells, chart.partCells, reason: file.path);
      expect('${copy.lines}', '${chart.lines}', reason: file.path);
      expect(copy.numberCount, chart.numberCount, reason: file.path);
    }
  }, skip: skip);

  test('FlossCross with every kind of stitch, also as OXS', () {
    final a = _open('fcjson test.fcjson'), b = _open('icon-512_png.oxs');
    for (final OpenedChart(:chart, :problems) in [a, b]) {
      expect((chart.width, chart.height), (123, 123));
      // The PDF shows a symbol in each corner that a stitch covers.
      final kinds = <PartKind, int>{};
      for (final stitch in chart.parts) {
        kinds.update(stitch.kind, (n) => n + 1, ifAbsent: () => 1);
      }
      expect(kinds, {
        PartKind.half: 17 + 2 * 62,
        PartKind.threeQuarter: 28 + 27 + 17 + 18 + 72,
        PartKind.quarter: 23 + 22 + 15 + 12,
        PartKind.petite: 4 * 24,
      });
      expect(chart.lines, hasLength(5));
      expect(problems, isEmpty);
    }
    expect(b.chart.full, a.chart.full);
    // The two stitches of a square can be in any order.
    List<String> parts(Chart chart) => [
      for (final (i, stitch) in chart.parts.indexed)
        '${chart.partCells[i]} $stitch',
    ]..sort();
    expect(parts(b.chart), parts(a.chart));
    expect('${b.chart.lines}', '${a.chart.lines}');
    expect(
      [for (final color in b.chart.palette) color.code],
      [for (final color in a.chart.palette) color.code],
    );
  }, skip: skip);
}
