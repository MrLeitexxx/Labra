import 'dart:io';

import 'package:chart_pdf/chart_pdf.dart';
import 'package:chart_pdf/src/grid.dart';
import 'package:chart_pdf/src/words.dart';

/// Shows the text outside the charts: `words <pdf>`
void main(List<String> files) {
  for (final path in files) {
    final file = PdfFile(File(path).readAsBytesSync());
    final pages = [
      for (var i = 0; i < file.pageCount && i < 12; i++) file.read(i),
    ];
    stdout.writeln('== ${path.split(RegExp(r'[/\\]')).last}');
    for (final (i, grids) in findAllGrids(pages).indexed) {
      final words = wordsOf(pages[i], (m) => grids.any((g) => g.has(m.x, m.y)));
      final lines = <String>[];
      double? y;
      for (final w in words) {
        if (y == null || (w.baseline - y).abs() > .7) lines.add('');
        y = w.baseline;
        lines.last += '${w.text}[${w.left.round()}] ';
      }
      stdout.writeln(' page ${i + 1}');
      for (final l in lines.take(60)) {
        stdout.writeln('   $l');
      }
    }
  }
}
