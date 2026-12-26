// Shows how long each step of opening a PDF takes.
import 'dart:io';

import 'package:chart_pdf/chart_pdf.dart';
import 'package:chart_pdf/src/cells.dart';
import 'package:chart_pdf/src/grid.dart';
import 'package:chart_pdf/src/joining.dart';
import 'package:chart_pdf/src/place.dart';
import 'package:chart_pdf/src/same_looks.dart';
import 'package:chart_pdf/src/thread_list.dart';

void main(List<String> files) {
  for (final path in files) {
    final watch = Stopwatch()..start();
    var last = 0;
    final times = <String>[];
    T step<T>(String name, T Function() run) {
      final result = run();
      times.add('$name ${watch.elapsedMilliseconds - last}');
      last = watch.elapsedMilliseconds;
      return result;
    }

    final file = PdfFile(File(path).readAsBytesSync());
    final pages = step(
      'read',
      () => [for (var i = 0; i < file.pageCount; i++) file.read(i)],
    );
    final grids = step('grids', () => findAllGrids(pages));
    final parts = step(
      'places',
      () => [
        for (final (i, page) in pages.indexed)
          for (final grid in grids[i])
            ChartPart(page, grid, findPlace(page, grid)),
      ],
    );
    final groups = step('groups', () => groupPages(parts, file.shapes));
    final best = withoutTwins(groups);
    final reader = ThreadListReader(file, pages, grids);
    final group = best.reduce((a, b) => b.stitches > a.stitches ? b : a);
    final cells = step('cells', () => readCells(group.parts, file.shapes));
    step('unite', () => uniteLooks(cells, file));
    final counts = <int, int>{};
    for (final look in cells.whole.values) {
      counts[look] = (counts[look] ?? 0) + 1;
    }
    step('words', () => reader.words);
    step('list', () => reader.read(cells, counts));
    stdout.writeln('${path.split(RegExp(r'[/\\]')).last}: ${times.join(', ')}');
    file.close();
  }
}
