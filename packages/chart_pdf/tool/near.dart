// Prints everything around a point: near.exe <pdf> <page> <x> <y> [size]
import 'dart:io';

import 'package:chart_pdf/chart_pdf.dart';
import 'package:chart_pdf/src/grid.dart';

void main(List<String> args) {
  final file = PdfFile(File(args[0]).readAsBytesSync());
  final page = file.read(int.parse(args[1]) - 1);
  final [x, y, ...more] = args.skip(2).map(double.parse).toList();
  final size = more.isEmpty ? 8.0 : more.first;
  bool isNear(double l, double t, double r, double b) =>
      r > x - size && l < x + size && b > y - size && t < y + size;
  String f(double v) => v.toStringAsFixed(2);
  for (final g in findAllGrids([page]).first) {
    stdout.writeln(
      'grid ${f(g.left)} ${f(g.top)} pitch ${f(g.pitchX)} ${f(g.pitchY)} '
      '${g.columns}×${g.rows}',
    );
  }
  for (final m in page.marks) {
    if (!isNear(m.left, m.top, m.right, m.bottom)) continue;
    stdout.writeln(
      '${m.kind.name} ${m.shape} ${m.text ?? ''} ${f(m.left)} ${f(m.top)} '
      '${f(m.right)} ${f(m.bottom)} ${m.color.toRadixString(16)}',
    );
  }
  for (final b in page.boxes) {
    if (!isNear(b.left, b.top, b.right, b.bottom)) continue;
    stdout.writeln(
      'box ${f(b.left)} ${f(b.top)} ${f(b.right)} ${f(b.bottom)} '
      '${b.color.toRadixString(16)}',
    );
  }
  for (final s in page.strokes) {
    if (!isNear(
      s.x1 < s.x2 ? s.x1 : s.x2,
      s.y1 < s.y2 ? s.y1 : s.y2,
      s.x1 < s.x2 ? s.x2 : s.x1,
      s.y1 < s.y2 ? s.y2 : s.y1,
    )) {
      continue;
    }
    stdout.writeln(
      'line ${f(s.x1)} ${f(s.y1)} ${f(s.x2)} ${f(s.y2)} w ${f(s.width)} '
      '${s.color.toRadixString(16)} ${s.dash}',
    );
  }
}
