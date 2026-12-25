import 'dart:io';
import 'dart:math';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:pdf_trial/page_items.dart';
import 'package:pdf_trial/read_chart.dart';
import 'package:pdf_trial/threads.dart';

/// `read.dart <pdf> <first page> <last page> [chart file]`: what we can read of
/// a chart. With a file of the same chart, compares every square.
void main(List<String> a) {
  final watch = Stopwatch()..start();
  final chart = readChart(PdfFile(a[0]), [
    for (var i = int.parse(a[1]); i <= int.parse(a[2]); i++) i - 1,
  ]);
  print(
    '== ${a[0].split(RegExp(r'[/\\]')).last}: ${watch.elapsedMilliseconds} ms',
  );
  chart.pages.take(8).forEach((p) => print('  $p'));
  if (chart.pages.length > 8) print('  … ${chart.pages.length} pages');
  if (chart.squares.isEmpty) return;
  int most(int Function((int, int)) f) => chart.squares.keys.map(f).reduce(max);
  int least(int Function((int, int)) f) =>
      chart.squares.keys.map(f).reduce(min);
  print(
    '  columns ${least((k) => k.$1)}–${most((k) => k.$1)}, rows ${least((k) => k.$2)}–${most((k) => k.$2)}, '
    '${chart.squares.length} squares, ${chart.conflicts} conflicts',
  );
  final kinds = <String, int>{};
  var several = 0;
  for (final s in chart.squares.values) {
    if (s.length > 1) several++;
    for (final k in s) {
      kinds[k] = (kinds[k] ?? 0) + 1;
    }
  }
  final list = kinds.entries.toList()..sort((a, b) => b.value - a.value);
  print(
    '  $several squares with several things; ${list.length} kinds: '
    '${list.take(60).map((e) => '${e.key.length > 22 ? '${e.key.substring(0, 12)}~${e.key.hashCode % 9973}' : e.key.split(' ').last} ${e.value}').join(', ')}',
  );
  final lines = <String, (int, double)>{};
  for (final l in chart.lines) {
    final key = '${l.color.toRadixString(16)}/${l.width}';
    final old = lines[key] ?? (0, .0);
    lines[key] = (
      old.$1 + 1,
      old.$2 + sqrt(pow(l.x1 - l.x2, 2) + pow(l.y1 - l.y2, 2)),
    );
  }
  print(
    '  lines: ${lines.entries.map((e) => '${e.key}: ${e.value.$1}, length ${e.value.$2.toStringAsFixed(1)}').join('; ')}',
  );
  if (Platform.environment['SYMBOLS'] case final path?) {
    File(path).writeAsStringSync(
      kinds.entries
          .map((e) => '${e.key.split(' ').last} ${e.value}')
          .join('\n'),
    );
  }
  // Symbols of part stitches and noise are rare; ask about the common ones.
  final common = {
    for (final e in list)
      if (e.value > 4 && !e.key.contains(' #')) e.key,
  };
  final again = Stopwatch()..start();
  final threads = findThreads(PdfFile(a[0]), common);
  print(
    '  THREADS: ${threads.length} of ${common.length} symbols, ${again.elapsedMilliseconds} ms: '
    '${threads.entries.take(12).map((e) => '${e.key.split(' ').last}=${e.value}').join(' ')}',
  );
  if (Platform.environment['THREADS'] case final path?) {
    File(path).writeAsStringSync(
      threads.entries
          .map((e) => '${e.key.split(' ').last} ${e.value}')
          .join('\n'),
    );
  }
  if (a.length > 3)
    checkThreads(
      chart,
      threads,
      openCharts(File(a[3]).readAsBytesSync()).single.chart,
    );
  if (a.length > 3)
    compare(chart, openCharts(File(a[3]).readAsBytesSync()).single.chart);
  exit(0);
}

void compare(ReadChart read, Chart truth) {
  String looks((int, int) k) => (read.squares[k]!.toList()..sort()).join(' + ');
  int color((int, int) k) {
    final inside =
        k.$1 >= 0 && k.$2 >= 0 && k.$1 < truth.width && k.$2 < truth.height;
    return inside ? truth.full[k.$2 * truth.width + k.$1] : 0;
  }

  final none = truth.full.fold<int>(0, (n, c) => c == 0 ? n + 1 : n);
  final votes = <String, Map<int, int>>{};
  for (final k in read.squares.keys) {
    final c = color(k);
    final v = votes[looks(k)] ??= {};
    v[c] = (v[c] ?? 0) + 1;
  }
  final meaning = {
    for (final e in votes.entries)
      e.key: e.value.entries.reduce((a, b) => b.value > a.value ? b : a).key,
  };
  final parts = {
    for (final p in truth.partCells) (p % truth.width, p ~/ truth.width),
  };
  var right = 0, wrong = 0, missing = 0, partsSeen = 0;
  for (var i = 0; i < truth.full.length; i++) {
    if (truth.full[i] == 0) continue;
    final k = (i % truth.width, i ~/ truth.width);
    if (!read.squares.containsKey(k)) {
      missing++;
    } else {
      meaning[looks(k)] == truth.full[i] ? right++ : wrong++;
    }
  }
  for (final k in parts) {
    if (read.squares.containsKey(k)) partsSeen++;
  }
  final extra = read.squares.keys
      .where((k) => !parts.contains(k) && color(k) == 0)
      .length;
  final used = meaning.values.where((c) => c > 0);
  print(
    '  COMPARED with ${truth.width}×${truth.height}: ${truth.full.length - none} full stitches: '
    '$right right, $wrong wrong, $missing missing, $extra extra; '
    '${used.toSet().length} colours from ${used.length} looks; '
    '${parts.length} squares with parts, $partsSeen seen; '
    'lines in the file: ${truth.lines.length}, length '
    '${truth.lines.fold(.0, (s, l) => s + l.length).toStringAsFixed(1)}',
  );
}

void checkThreads(ReadChart read, Map<String, String> threads, Chart truth) {
  final votes = <String, Map<int, int>>{};
  for (final MapEntry(key: (x, y), value: looks) in read.squares.entries) {
    if (looks.length != 1 ||
        x < 0 ||
        y < 0 ||
        x >= truth.width ||
        y >= truth.height)
      continue;
    final v = votes[looks.single] ??= {};
    final c = truth.full[y * truth.width + x];
    v[c] = (v[c] ?? 0) + 1;
  }
  var right = 0;
  final wrong = <String>[];
  for (final MapEntry(:key, :value) in threads.entries) {
    final v = votes[key];
    if (v == null) continue;
    final c = v.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    if (c == 0) continue;
    final codes = truth.palette[c - 1].threads.map((t) => t.code.toLowerCase());
    codes.contains(value.toLowerCase()) ? right++ : wrong.add('$value≠$codes');
  }
  print(
    '  THREADS CHECKED: $right right, ${wrong.length} wrong ${wrong.take(5)}',
  );
}
