// Draws the looks of the first chart of a PDF next to each other:
// looks.exe <pdf> <file.ppm> [ids]
import 'dart:io';
import 'dart:math';

import 'package:chart_pdf/chart_pdf.dart';
import 'package:chart_pdf/src/cells.dart';
import 'package:chart_pdf/src/grid.dart';
import 'package:chart_pdf/src/joining.dart';
import 'package:chart_pdf/src/pictures.dart';
import 'package:chart_pdf/src/place.dart';
import 'package:chart_pdf/src/thread_list.dart';
import 'package:chart_pdf/src/same_looks.dart';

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
  final ids = args.length > 2 && args[2] != 'list' && args[2] != 'all'
      ? args[2].split(',').map(int.parse).toSet()
      : null;
  final looks = [
    for (final look in cells.looks)
      if (look.samples.isNotEmpty &&
          (args.last == 'all' || (counts[look.id] ?? 0) > 0) &&
          (ids == null || ids.contains(look.id)))
        look,
  ].take(300).toList();
  if (args.last == 'list') {
    looks.clear();
    for (final area in ThreadListReader(
      file,
      pages,
      grids,
    ).candidateAreas.take(300)) {
      looks.add(Look(looks.length, '${area.page + 1}', {}, [area]));
    }
  }
  final pictures = drawAreas(file, [
    for (final l in looks) l.squares.firstOrNull ?? l.samples.first,
  ], 40);
  const cell = 48, across = 20;
  final rows = (looks.length / across).ceil();
  final bytes = List.filled(cell * across * cell * rows * 3, 200);
  for (final (i, look) in looks.indexed) {
    final p = pictures[look.squares.firstOrNull ?? look.samples.first]!;
    for (var y = 0; y < min(p.height, cell - 2); y++) {
      for (var x = 0; x < min(p.width, cell - 2); x++) {
        final at =
            ((i ~/ across * cell + y) * cell * across + i % across * cell + x) *
            3;
        final color = p.at(x, y);
        bytes[at] = color >> 16 & 255;
        bytes[at + 1] = color >> 8 & 255;
        bytes[at + 2] = color & 255;
      }
    }
    stdout.write(
      '${look.id}:${look.name.length > 30 ? look.name.substring(0, 30) : look.name}'
      '×${counts[look.id] ?? 0} ${look.background.toRadixString(16)}${(i + 1) % across == 0 ? '\n' : '  '}',
    );
  }
  stdout.writeln();
  File(args[1]).writeAsBytesSync([
    ...'P6 ${cell * across} ${cell * rows} 255\n'.codeUnits,
    ...bytes,
  ]);
}
