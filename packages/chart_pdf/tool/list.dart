// Shows the charts and thread lists found in PDFs, and compares them with the
// chart files from the same program.
import 'dart:io';

import 'package:chart/chart.dart';
import 'package:chart_pdf/chart_pdf.dart';
import 'package:chart_pdf/src/cells.dart';
import 'package:chart_pdf/src/grid.dart';
import 'package:chart_pdf/src/joining.dart';
import 'package:chart_pdf/src/place.dart';
import 'package:chart_pdf/src/same_looks.dart';
import 'package:chart_pdf/src/thread_list.dart';

import 'check.dart' show truthOf;

void main(List<String> args) {
  final isLong = args.contains('-v');
  for (final path in args.where((a) => a != '-v')) {
    final watch = Stopwatch()..start();
    final file = PdfFile(File(path).readAsBytesSync());
    final pages = [for (var i = 0; i < file.pageCount; i++) file.read(i)];
    final grids = findAllGrids(pages);
    final parts = [
      for (final (i, page) in pages.indexed)
        for (final grid in grids[i])
          ChartPart(page, grid, findPlace(page, grid)),
    ];
    final groups = groupPages(parts, file.shapes);
    final best = withoutTwins(groups);
    stdout.writeln(
      '== ${path.split(RegExp(r'[/\\]')).last}: ${parts.length} parts, '
      '${groups.length} groups, ${best.length} charts '
      '${[for (final g in best.take(12)) '${g.parts.map((p) => p.page.index + 1).toSet().join(',')}: ${g.stitches}']}',
    );
    final reader = ThreadListReader(file, pages, grids);
    final truth = truthOf(path);
    for (final group in best.take(4)) {
      final cells = readCells(group.parts, file.shapes);
      final joined = watch.elapsedMilliseconds;
      uniteLooks(cells, file);
      final united = watch.elapsedMilliseconds;
      final counts = <int, int>{};
      for (final look in cells.whole.values) {
        counts[look] = (counts[look] ?? 0) + 1;
      }
      final threads = reader.read(cells, counts);
      if (isLong) stdout.writeln('   joined $joined ms, united $united ms');
      final matched = {for (final t in threads) t.look};
      final stitches = threads.where((t) => t.kind == ListKind.stitches);
      final open = counts.keys.where((l) => !matched.contains(l));
      stdout.writeln(
        '   ${cells.whole.length} squares, ${counts.length} looks; '
        '${threads.length} threads (${stitches.length} stitches), '
        '${open.length} looks without: '
        '${open.take(6).map((l) => '$l×${counts[l]}').join(' ')}; printed '
        '${threads.where((t) => t.printed != null).length}, right '
        '${threads.where((t) => t.printed != null && t.printed == counts[t.look]).length}; '
        '${cells.conflicts} conflicts, ${watch.elapsedMilliseconds} ms',
      );
      if (truth != null) _compare(cells, threads, truth);
      if (isLong) {
        for (final t in threads) {
          stdout.writeln(
            '      p${t.page + 1} ${t.look ?? '–'} ×${counts[t.look] ?? 0} '
            '${t.threads.map((x) => '${x.$1} ${x.$2}').join(' + ')} “${t.name}” '
            '${t.kind.name} strands ${t.strands} printed ${t.printed}${t.printed != null && t.printed != (counts[t.look] ?? 0) ? ' ≠' : ''} '
            '${t.line == null ? '' : 'line ${t.line!.key} ${t.line!.width.toStringAsFixed(1)}'}',
          );
        }
      }
    }
    file.close();
  }
}

void _compare(CellMap cells, List<ListedThread> threads, Chart truth) {
  final votes = <int, Map<int, int>>{};
  for (final MapEntry(key: (x, y), :value) in cells.whole.entries) {
    if (x < 0 || y < 0 || x >= truth.width || y >= truth.height) continue;
    final color = truth.full[y * truth.width + x];
    final v = votes[value] ??= {};
    v[color] = (v[color] ?? 0) + 1;
  }
  var right = 0, wrong = 0, missing = 0;
  final samples = <String>[];
  for (final MapEntry(key: look, value: v) in votes.entries) {
    final color = v.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    if (color == 0) continue;
    final expected = {
      for (final t in truth.palette[color - 1].threads)
        t.code.toLowerCase().replaceFirst(RegExp('^0+(?=.)'), ''),
    };
    final t = threads.where((t) => t.look == look).firstOrNull;
    if (t == null) {
      missing++;
      if (samples.length < 6) samples.add('$look missing $expected');
      continue;
    }
    final found = {
      for (final (_, code) in t.threads)
        code.toLowerCase().replaceFirst(RegExp('^0+(?=.)'), ''),
    };
    if (found.length == expected.length && found.containsAll(expected)) {
      right++;
    } else {
      wrong++;
      if (samples.length < 6) samples.add('$look $found not $expected');
    }
  }
  stdout.writeln(
    '   ${wrong + missing == 0 ? 'OK ' : 'BAD'} threads: $right right, '
    '$wrong wrong, $missing missing $samples',
  );
}
