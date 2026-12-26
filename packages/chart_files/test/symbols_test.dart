import 'dart:io';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:test/test.dart';

import '../../../tool/test_files.dart';

void main() {
  // Bizzilla writes its symbols in its own files, but OXS has no room for
  // them. Labra should then choose the same ones, so that the chart looks like
  // the one that was printed.
  for (final name in ['stitches test', 'chart_a']) {
    final own = _find('$name.bizzilla'), oxs = _find('$name.oxs');
    test('$name has the same symbols from OXS as from Bizzilla', () {
      Map<String, String> symbols(File file) {
        final chart = openCharts(file.readAsBytesSync()).first.chart;
        final result = symbolsOf(chart);
        return {
          for (final (i, color) in chart.palette.indexed)
            '${color.code} ${color.threads.firstOrNull?.strands}': result[i],
        };
      }

      expect(symbols(oxs!), symbols(own!));
      final charts = openCharts(own.readAsBytesSync());
      for (final OpenedChart(:chart) in charts) {
        expect(
          chart.palette.map((color) => color.symbol),
          isNot(contains(null)),
        );
      }
    }, skip: own == null || oxs == null ? 'Needs test_files' : false);
  }
}

/// These files aren't in the repository, because of their copyright.
File? _find(String name) {
  for (final folder in ['test_files', '../../test_files']) {
    final file = testFile(folder, name);
    if (file.existsSync()) return file;
  }
  return null;
}
