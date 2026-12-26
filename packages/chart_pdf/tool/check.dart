import 'dart:io';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:chart_pdf/chart_pdf.dart';
import 'package:chart_pdf/src/cells.dart';
import 'package:chart_pdf/src/grid.dart';
import 'package:chart_pdf/src/place.dart';

/// The same chart as a PDF, from a program that writes both.
Chart? truthOf(String path) {
  final base = path.substring(0, path.length - 4);
  final name = base.split(RegExp(r'[/\\]')).last;
  final folder = path.substring(0, path.length - 4 - name.length);
  final t = 'C:/Projects/Labra/test_files';
  for (final file in [
    '$base.pat',
    '$base.oxs',
    '$folder../patterns/${name.replaceAll('_pattern_keeper', '')}.oxs',
    '$folder${name.replaceAll('_pattern_keeper', '')}.oxs',
    if (name.startsWith('piggies')) '$t/other programs/Piggies.oxs',
    if (name.startsWith('Вишивка')) '$base.xsd',
  ]) {
    if (File(file).existsSync()) {
      return openCharts(File(file).readAsBytesSync()).first.chart;
    }
  }
  return null;
}

void main(List<String> files) {
  for (final path in files) {
    final watch = Stopwatch()..start();
    final file = PdfFile(File(path).readAsBytesSync());
    final name = path.split(RegExp(r'[/\\]')).last;
    final parts = <ChartPart>[];
    final pages = [for (var i = 0; i < file.pageCount; i++) file.read(i)];
    for (final (i, grids) in findAllGrids(pages).indexed) {
      final page = pages[i];
      if (grids.isEmpty) continue;
      parts.add(ChartPart(page, grids.first, findPlace(page, grids.first)));
    }
    final cells = readCells(parts, file.shapes);
    final truth = truthOf(path);
    stdout.writeln(
      '== $name: ${watch.elapsedMilliseconds} ms, ${cells.whole.length} whole, '
      '${cells.corners.length} with corners, ${cells.between.length} between, '
      '${cells.looks.length} looks, ${cells.conflicts} conflicts',
    );
    if (truth != null) _compare(cells, truth);
    file.close();
  }
}

void _compare(CellMap cells, Chart truth) {
  int colorAt((int, int) k) =>
      k.$1 >= 0 && k.$2 >= 0 && k.$1 < truth.width && k.$2 < truth.height
      ? truth.full[k.$2 * truth.width + k.$1]
      : 0;
  final votes = <int, Map<int, int>>{};
  for (final MapEntry(:key, :value) in cells.whole.entries) {
    final v = votes[value] ??= {};
    v[colorAt(key)] = (v[colorAt(key)] ?? 0) + 1;
  }
  final meaning = {
    for (final MapEntry(:key, :value) in votes.entries)
      key: value.entries.reduce((a, b) => b.value > a.value ? b : a).key,
  };
  var right = 0, wrong = 0, missing = 0, extra = 0;
  final parts = <(int, int), List<PartStitch>>{};
  for (final (i, cell) in truth.partCells.indexed) {
    (parts[(cell % truth.width, cell ~/ truth.width)] ??= []).add(
      truth.parts[i],
    );
  }
  final samples = <String>[];
  for (var i = 0; i < truth.full.length; i++) {
    final k = (i % truth.width, i ~/ truth.width);
    final look = cells.whole[k];
    if (truth.full[i] == 0) {
      if (look != null && !parts.containsKey(k)) {
        extra++;
        if (samples.length < 5) samples.add('extra $k $look');
      }
      continue;
    }
    if (look == null) {
      missing++;
      if (samples.length < 5) samples.add('missing $k');
    } else if (meaning[look] == truth.full[i]) {
      right++;
    } else {
      wrong++;
      if (samples.length < 5) samples.add('wrong $k $look');
    }
  }
  final partSeen = parts.keys.where(cells.corners.containsKey).length;
  final partAsWhole = parts.keys.where(cells.whole.containsKey).length;
  final cornersExtra = cells.corners.keys
      .where((k) => !parts.containsKey(k))
      .length;
  final kinds = <String, int>{};
  for (final MapEntry(:key, :value) in parts.entries) {
    final seen = cells.corners[key];
    if (seen == null) continue;
    final truthCorners =
        (value
                .map(
                  (p) =>
                      '${p.kind.name}:${p.corners.map((c) => c.index).join()}',
                )
                .toList()
              ..sort())
            .join(' ');
    final s =
        '$truthCorners → ${(seen.keys.map((c) => c.index).toList()..sort()).join()}';
    kinds[s] = (kinds[s] ?? 0) + 1;
  }
  final top = kinds.entries.toList()..sort((a, b) => b.value - a.value);
  final all = truth.full.where((c) => c > 0).length;
  stdout
    ..writeln(
      '   ${wrong + missing + extra == 0 ? 'OK ' : 'BAD'} of $all: '
      '$right right, $wrong wrong, $missing missing, $extra extra $samples',
    )
    ..writeln(
      '   parts ${parts.length}: $partSeen seen, $partAsWhole as whole, '
      '$cornersExtra extra; knots ${truth.ornaments.length}: '
      '${cells.between.length} seen',
    );
  for (final e in top.take(8)) {
    stdout.writeln('      ${e.key} ×${e.value}');
  }
}
