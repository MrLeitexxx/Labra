import 'dart:io';

import 'package:chart_pdf/chart_pdf.dart';

/// Lists what the pages of a PDF are made of.
void main(List<String> files) {
  for (final path in files) {
    final watch = Stopwatch()..start();
    final file = PdfFile(File(path).readAsBytesSync());
    stdout.writeln(
      '== ${path.split(RegExp(r'[/\\]')).last}: ${file.pageCount} pages',
    );
    for (var i = 0; i < file.pageCount && i < 12; i++) {
      final page = file.read(i);
      stdout.writeln(
        ' page ${i + 1} (${page.width.round()}×${page.height.round()})',
      );
      for (final kind in MarkKind.values) {
        final marks = page.marks.where((m) => m.kind == kind);
        if (marks.isEmpty) continue;
        final sizes = <String, int>{};
        for (final m in marks) {
          final key = '${m.font} ${m.size.toStringAsFixed(1)}';
          sizes[key] = (sizes[key] ?? 0) + 1;
        }
        final top = sizes.entries.toList()..sort((a, b) => b.value - a.value);
        stdout.writeln(
          '   ${marks.length} ${kind.name}, '
          '${marks.map((m) => m.shape).toSet().length} shapes: '
          '${top.take(5).map((e) => '${e.key} ×${e.value}').join(' | ')}',
        );
      }
      final boxes = <String, int>{}, lines = <String, int>{};
      for (final b in page.boxes) {
        final key =
            '${b.width.toStringAsFixed(1)}×${b.height.toStringAsFixed(1)}';
        boxes[key] = (boxes[key] ?? 0) + 1;
      }
      for (final s in page.strokes) {
        final key =
            '${s.width.toStringAsFixed(2)} ${s.color.toRadixString(16)} ${s.dash}';
        lines[key] = (lines[key] ?? 0) + 1;
      }
      for (final (name, map) in [('boxes', boxes), ('strokes', lines)]) {
        if (map.isEmpty) continue;
        final top = map.entries.toList()..sort((a, b) => b.value - a.value);
        stdout.writeln(
          '   ${map.values.reduce((a, b) => a + b)} $name: '
          '${top.take(6).map((e) => '${e.key} ×${e.value}').join(' | ')}',
        );
      }
    }
    stdout.writeln(' ${watch.elapsedMilliseconds} ms');
    file.close();
  }
}
