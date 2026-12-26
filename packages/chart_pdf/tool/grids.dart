import 'dart:io';

import 'package:chart_pdf/chart_pdf.dart';
import 'package:chart_pdf/src/grid.dart';
import 'package:chart_pdf/src/place.dart';

/// Shows the grids that Labra finds in PDFs.
void main(List<String> files) {
  for (final path in files) {
    final watch = Stopwatch()..start();
    final file = PdfFile(File(path).readAsBytesSync());
    stdout.writeln('== ${path.split(RegExp(r'[/\\]')).last}');
    for (var i = 0; i < file.pageCount && i < 40; i++) {
      final page = file.read(i);
      for (final grid in findGrids(page)) {
        stdout.writeln(
          '  ${i + 1}: $grid · ${findPlace(page, grid)} · '
          '${grid.styles.map((s) => '${s.$1}/${s.$2.toRadixString(16)}').join(' ')}',
        );
      }
    }
    stdout.writeln('  ${watch.elapsedMilliseconds} ms');
    file.close();
  }
}
