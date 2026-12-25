@TestOn('vm')
library;

import 'dart:io';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:test/test.dart';

/// Patterns on the development PC. Many are copyrighted, so they aren't in the
/// repository, and these tests are skipped elsewhere.
const _folder = '../../test_files';

OpenedChart _open(String name) =>
    openCharts(File('$_folder/$name').readAsBytesSync()).first;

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
        (all.full, all.parts, opened.chart.lines.length, all.ornaments),
        (full, parts, lines, ornaments),
        reason: name,
      );
    }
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
}
