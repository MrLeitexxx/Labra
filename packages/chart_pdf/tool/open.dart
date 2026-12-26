// Opens PDFs as the app does, and compares the charts with the chart files
// from the same program.
import 'dart:io';

import 'package:chart/chart.dart';
import 'package:chart_pdf/chart_pdf.dart';

import 'check.dart' show truthOf;

void main(List<String> args) {
  final isLong = args.contains('-v');
  for (final path in args.where((a) => a != '-v')) {
    final watch = Stopwatch()..start();
    final file = PdfFile(File(path).readAsBytesSync());
    final drafts = readDrafts(file);
    file.close();
    stdout.writeln(
      '== ${path.split(RegExp(r'[/\\]')).last}: ${drafts.length} charts, '
      '${watch.elapsedMilliseconds} ms',
    );
    final truth = truthOf(path);
    for (final draft in drafts.take(4)) {
      final opened = draft.build();
      final chart = opened.chart;
      final all = Tally();
      chart.count().forEach((c) => all.add(c.all));
      stdout.writeln(
        '   “${chart.title}” ${chart.width} x ${chart.height}, $all; '
        '${chart.palette.length} colours; without thread '
        '${draft.symbols.where((s) => s.thread == null).map((s) => s.count)} '
        'lines ${draft.lineLooks.where((s) => s.thread == null).map((s) => s.count)}; '
        'guessed ${draft.symbols.where((s) => s.isGuess).map((s) => s.count)} '
        'lines ${draft.lineLooks.where((s) => s.isGuess).map((s) => s.count)}; '
        '${draft.symbols.where((s) => s.path == null).length} no path; '
        '${opened.problems}; unused ${draft.unusedThreads.map((t) => t.key)}',
      );
      if (isLong) {
        stdout.writeln('      knots at ${draft.knots.take(12).toList()}');
        for (final s in draft.symbols) {
          stdout.writeln(
            '      ${s.use.name} ×${s.count} ${s.color.toRadixString(16)} '
            '${s.thread?.key} ${s.isGuess ? '?' : ''}',
          );
        }
        for (final l in draft.lineLooks) {
          stdout.writeln(
            '      line ×${l.count} ${l.color.toRadixString(16)} '
            '${l.isDashed ? 'dashed ' : ''}${l.thread?.key} '
            '${l.isGuess ? '?' : ''}',
          );
        }
        for (final t in draft.threads) {
          stdout.writeln('      listed ${t.kind.name} ${t.key} ${t.printed}');
        }
      }
    }
    if (truth != null && drafts.isNotEmpty) {
      _compare(drafts.first.build().chart, truth, isLong);
    }
  }
}

/// All stitches of each kind, with the place and the thread.
Map<String, Set<String>> _stitches(Chart chart) {
  String codeOf(int color) =>
      (chart.palette[color - 1].threads
              .map(
                (t) =>
                    t.code.toLowerCase().replaceFirst(RegExp('^0+(?=.)'), ''),
              )
              .toList()
            ..sort())
          .join('+');
  String at((double, double) p) =>
      '${(p.$1 * 10).round() / 10},${(p.$2 * 10).round() / 10}';
  return {
    'full': {
      for (final (i, c) in chart.full.indexed)
        if (c > 0) '${i % chart.width},${i ~/ chart.width} ${codeOf(c)}',
    },
    'parts': {
      for (final (i, cell) in chart.partCells.indexed)
        '${cell % chart.width},${cell ~/ chart.width} '
            '${chart.parts[i].kind.name}'
            '${(chart.parts[i].corners.map((c) => c.index).toList()..sort()).join()} '
            '${codeOf(chart.parts[i].color)}',
    },
    'lines': {
      for (final p in chart.pieces)
        '${([at(p.from), at(p.to)]..sort()).join('-')} ${codeOf(p.line.color)}',
    },
    'ornaments': {
      for (final o in chart.ornaments)
        '${at((o.x, o.y))} ${o.kind.name} ${codeOf(o.color)}',
    },
  };
}

void _compare(Chart chart, Chart truth, bool isLong) {
  final ours = _stitches(chart), theirs = _stitches(truth);
  if (chart.width != truth.width || chart.height != truth.height) {
    stdout.writeln('   size ${truth.width} x ${truth.height} expected');
  }
  for (final kind in ours.keys) {
    final a = ours[kind]!, b = theirs[kind]!;
    if (a.isEmpty && b.isEmpty) continue;
    String place(String s) => s.split(' ').first;
    final missing = b.difference(a), extra = a.difference(b);
    final extraPlaces = {for (final s in extra) place(s)};
    final wrongThread = missing.where((s) => extraPlaces.contains(place(s)));
    stdout.writeln(
      '   ${missing.isEmpty && extra.isEmpty ? 'OK ' : 'BAD'} $kind: '
      '${b.length} expected, ${a.intersection(b).length} right, '
      '${missing.length} missing (${wrongThread.length} different), '
      '${extra.length} extra'
      '${missing.isEmpty && extra.isEmpty ? '' : '; missing ${missing.take(isLong ? 12 : 3).toList()} extra ${extra.take(isLong ? 12 : 3).toList()}'}',
    );
  }
}
