// Writes how each symbol of a PDF's first chart looks in the PDF, and how it
// was traced: symbols.exe <pdf> <file.json>
import 'dart:convert';
import 'dart:io';

import 'package:chart_pdf/chart_pdf.dart';
import 'package:chart_pdf/src/cells.dart';
import 'package:chart_pdf/src/grid.dart';
import 'package:chart_pdf/src/joining.dart';
import 'package:chart_pdf/src/pictures.dart';
import 'package:chart_pdf/src/place.dart';
import 'package:chart_pdf/src/same_looks.dart';
import 'package:chart_pdf/src/symbol_drawings.dart';
import 'package:chart_pdf/src/thread_list.dart';

void main(List<String> args) {
  final file = PdfFile(File(args[0]).readAsBytesSync());
  final pages = [for (var i = 0; i < file.pageCount; i++) file.read(i)];
  final grids = findAllGrids(pages);
  final group = withoutTwins(
    groupPages([
      for (final (i, page) in pages.indexed)
        for (final grid in grids[i])
          ChartPart(page, grid, findPlace(page, grid)),
    ], file.shapes),
  ).first;
  final cells = readCells(group.parts, file.shapes);
  uniteLooks(cells, file);
  final counts = <int, int>{};
  for (final look in cells.whole.values) {
    counts[look] = (counts[look] ?? 0) + 1;
  }
  for (final look in cells.corners.values.expand((c) => c.values)) {
    counts.putIfAbsent(look, () => -1);
  }
  final reader = ThreadListReader(file, pages, grids)..read(cells, counts);
  final looks = [
    for (final look in cells.looks)
      if (look.fill == null &&
          look.samples.isNotEmpty &&
          counts.containsKey(look.id))
        look,
  ];
  final watch = Stopwatch()..start();
  final paths = drawSymbols(file, cells, looks, reader.symbolAreas);
  stderr.writeln('${looks.length} symbols in ${watch.elapsedMilliseconds} ms');
  final squares = {
    // The place in the list is last.
    for (final look in looks)
      look: [...look.squares.take(3), ?reader.symbolAreas[look.id]],
  };
  final drawn = drawAreas(file, squares.values.expand((s) => s), 48, edge: .1);
  File(args[1]).writeAsStringSync(
    jsonEncode([
      for (final look in looks)
        {
          'id': look.id,
          'count': counts[look.id],
          'from': reader.symbolAreas.containsKey(look.id)
              ? 'list'
              : look.isLetter
              ? 'letter'
              : 'chart',
          'path': paths[look],
          'squares': [
            for (final s in squares[look]!)
              [drawn[s]!.width, drawn[s]!.height, drawn[s]!.colors],
          ],
        },
    ]),
  );
}
