import 'dart:io';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';

/// Shows what Labra finds in files: `dart run tool/inspect.dart [-t] <file>...`
/// With `-t`, it also lists the threads.
void main(List<String> arguments) {
  final withThreads = arguments.contains('-t');
  for (final path in arguments.where((a) => a != '-t')) {
    final bytes = File(path).readAsBytesSync();
    stdout.writeln('${path.split(RegExp(r'[/\\]')).last}: ');
    final watch = Stopwatch()..start();
    try {
      final charts = openCharts(bytes);
      final kind = FileKind.of(bytes).name;
      stdout.writeln('  $kind, ${watch.elapsedMilliseconds} ms');
      for (final opened in charts) {
        final chart = opened.chart;
        final all = Tally(), done = Tally();
        final counts = chart.count(opened.marks);
        for (final count in counts) {
          all.add(count.all);
          done.add(count.done);
        }
        stdout
          ..writeln(
            '  "${chart.title}" ${chart.width} x ${chart.height}, '
            '${chart.palette.length} colours: $all',
          )
          ..writeln('    ${chart.lines.length} lines, done: ${done.total}')
          ..writeln('    problems: ${opened.problems}');
        if (!withThreads) continue;
        for (final (i, color) in chart.palette.indexed) {
          stdout.writeln(
            '    ${color.code}, ${color.threads.firstOrNull?.strands} strands: '
            '${counts[i].all}',
          );
        }
      }
    } on Object catch (e) {
      stdout.writeln('  $e');
    }
  }
}
