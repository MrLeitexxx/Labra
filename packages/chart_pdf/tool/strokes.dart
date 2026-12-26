// Shows how lines are drawn on the pages with a chart: each style, with how
// many there are, and whether the grid has the same style.
import 'dart:io';

import 'package:chart_pdf/chart_pdf.dart';
import 'package:chart_pdf/src/grid.dart';

void main(List<String> files) {
  for (final path in files) {
    final file = PdfFile(File(path).readAsBytesSync());
    final pages = [for (var i = 0; i < file.pageCount; i++) file.read(i)];
    stdout.writeln('== ${path.split(RegExp(r'[/\\]')).last}');
    var shown = 0;
    for (final (i, grids) in findAllGrids(pages).indexed) {
      for (final grid in grids) {
        if (shown++ == 3) break;
        stdout.writeln('  page ${i + 1} $grid pitch ${grid.pitch}');
        final styles = <String, List<Stroke>>{};
        for (final s in pages[i].strokes) {
          if (!grid.has((s.x1 + s.x2) / 2, (s.y1 + s.y2) / 2, .2)) continue;
          final isStraight =
              (s.x1 - s.x2).abs() < .3 || (s.y1 - s.y2).abs() < .3;
          final key =
              '${s.width.toStringAsFixed(2)} ${s.color.toRadixString(16)} '
              '${s.dash} ${isStraight ? 'straight' : 'slanted'} '
              '${grid.styles.contains(styleOf(s)) ? 'GRID' : ''}';
          (styles[key] ??= []).add(s);
        }
        for (final MapEntry(:key, :value) in styles.entries) {
          final lengths = [for (final s in value) s.length / grid.pitch]
            ..sort();
          String n(double v) => v.toStringAsFixed(2);
          stdout.writeln(
            '    $key ×${value.length} length ${n(lengths.first)} '
            '${n(lengths[lengths.length ~/ 2])} ${n(lengths.last)}',
          );
        }
      }
    }
    file.close();
  }
}
