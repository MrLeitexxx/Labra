@TestOn('vm')
library;

import 'dart:io';

import 'package:chart/chart.dart' hide Area;
import 'package:chart_files/chart_files.dart';
import 'package:chart_pdf/chart_pdf.dart';
import 'package:test/test.dart';

/// Patterns on the development PC. Many are copyrighted, so they aren't in the
/// repository, and these tests are skipped elsewhere.
const _folder = '../../test_files';

List<PdfDraft> _read(String name) {
  final file = PdfFile(File('$_folder/$name').readAsBytesSync());
  try {
    return readDrafts(file);
  } finally {
    file.close();
  }
}

Chart _chart(String name) =>
    openCharts(File('$_folder/$name').readAsBytesSync()).first.chart;

/// Programs write `02` and `2`, and some leave out the brand.
String _codes(ChartColor color) => ([
  for (final t in color.threads)
    t.code.toLowerCase().replaceFirst(RegExp('^0+(?=.)'), ''),
]..sort()).join('+');

/// Fails unless each full stitch is at the same place with the same thread.
void _expectSameSquares(Chart chart, Chart truth) {
  Map<(int, int), String> squares(Chart c) => {
    for (final (i, color) in c.full.indexed)
      if (color > 0) (i % c.width, i ~/ c.width): _codes(c.palette[color - 1]),
  };
  final own = squares(chart), other = squares(truth);
  expect(own.length, other.length);
  for (final MapEntry(key: at, value: code) in other.entries) {
    if (own[at] != code) fail('Square $at is ${own[at]}, not $code');
  }
}

void main() {
  final skip = Directory(_folder).existsSync() ? null : 'No test files here';

  for (final (pdf, truth) in [
    ('chart_a.pdf', 'chart_a.oxs'),
    ('stitches test.pdf', 'stitches test.oxs'),
    ('icon-512_png.pdf', 'icon-512_png.oxs'),
    ('Вишивка.pdf', 'Вишивка.xsd'),
    ('other programs/piggies.color.pdf', 'other programs/Piggies.oxs'),
    (
      'other programs/floral-teacup_pattern_keeper.pdf',
      'other programs/floral-teacup.oxs',
    ),
    for (final n in const [
      1, 2, 3, 4, //
      5, 6, 7, 8,
      9, 10, 11, 12,
      13, 14,
    ])
      ('PCStitch/$n.pdf', 'PCStitch/$n.pat'),
  ]) {
    test('$pdf has every full stitch of $truth', () {
      _expectSameSquares(_read(pdf).first.build().chart, _chart(truth));
    }, skip: skip);
  }

  test('a thread that the PDF shows without a symbol is reported', () {
    final draft = _read('other programs/piggies.monochrome.pdf').first;
    expect(draft.unusedThreads.map((t) => t.key), ['DMC 322']);
  }, skip: skip);

  // Without a chart file to compare with. The numbers of squares come from the
  // PDFs' own lists, or from counting the dark squares of the drawn page.
  for (final (pdf, size, squares, threads) in [
    // 29,501 full and 19,895 half stitches.
    ('Chart D.pdf', (260, 190), 49396, 54),
    // The list says 740, 713 and 311.
    ('Chart C.pdf', (82, 82), 1764, 3),
    ('free charts/Chart E.pdf', (36, 33), 458, 10),
    ('free charts/Chart F.pdf', (42, 59), 1821, 23),
    (
      'free charts/Chart H.pdf',
      (39, 43),
      559,
      9,
    ),
    (
      'free charts/Chart G.pdf',
      (71, 71),
      2329,
      5,
    ),
  ]) {
    test('$pdf has the size, squares and threads that it should', () {
      final draft = _read(pdf).first;
      expect(draft.isComplete, isTrue);
      final chart = draft.build().chart;
      expect(
        (
          (chart.width, chart.height),
          {
            for (final (i, color) in chart.full.indexed)
              if (color > 0) i,
            ...chart.partCells,
          }.length,
          {for (final c in chart.palette) _codes(c)}.length,
        ),
        (size, squares, threads),
      );
    }, skip: skip);
  }

  test('Chart I is a picture, and has to be shown', () {
    final file = PdfFile(
      File(
        '$_folder/free charts/Chart I.pdf',
      ).readAsBytesSync(),
    );
    addTearDown(file.close);
    expect(readDrafts(file), isEmpty);
    final place = measurePlace(file, 0, 42, 272, 583, 712)!;
    expect((place.columns, place.rows), (100, 80));
    final draft = readShownDraft(file, [place])!;
    // Its list has ten threads.
    expect(draft.symbols, hasLength(10));
  }, skip: skip);
}
