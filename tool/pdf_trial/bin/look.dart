import 'dart:io';

import 'package:pdf_trial/page_items.dart';

/// Lists what the pages of a PDF are made of.
void main(List<String> files) {
  for (final path in files) {
    print('== ${path.split(RegExp(r'[/\\]')).last}');
    final watch = Stopwatch()..start();
    final file = PdfFile(path);
    for (var i = 0; i < file.pageCount && i < 12; i++) {
      final p = file.read(i);
      String top(Iterable<Object> keys) {
        final n = <Object, int>{};
        for (final k in keys) {
          n[k] = (n[k] ?? 0) + 1;
        }
        final list = n.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        return '${n.length} kinds: ${list.take(4).map((e) {
          final k = '${e.key}';
          return '${k.length > 34 ? k.substring(0, 34) : k} ×${e.value}';
        }).join(' | ')}';
      }

      print(' page ${i + 1} (${p.width.round()}×${p.height.round()})');
      if (p.chars.isNotEmpty) {
        print(
          '   ${p.chars.length} characters, fonts '
          '${top(p.chars.map((c) => c.key.substring(0, c.key.lastIndexOf(' '))))}',
        );
      }
      if (p.shapes.isNotEmpty)
        print(
          '   ${p.shapes.length} shapes, ${top(p.shapes.map((s) => s.key))}',
        );
      if (p.pictures.isNotEmpty)
        print(
          '   ${p.pictures.length} pictures, ${top(p.pictures.map((s) => s.key))}',
        );
      if (p.boxes.isNotEmpty)
        print(
          '   ${p.boxes.length} boxes, sizes ${top(p.boxes.map((s) => '${s.width.toStringAsFixed(1)}×${s.height.toStringAsFixed(1)}'))}',
        );
      if (p.segments.isNotEmpty)
        print(
          '   ${p.segments.length} line pieces, ${top(p.segments.map((s) => '${s.width.toStringAsFixed(2)} ${s.color.toRadixString(16)}'))}',
        );
    }
    print(' ${file.pageCount} pages, ${watch.elapsedMilliseconds} ms');
  }
  exit(0);
}
