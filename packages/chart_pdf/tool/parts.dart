// Lists the part stitches of the chart file that belongs to each PDF, by kind,
// with the first place of each.
import 'dart:io';

import 'check.dart' show truthOf;

void main(List<String> files) {
  for (final path in files) {
    final chart = truthOf(path);
    if (chart == null || chart.parts.isEmpty) continue;
    final kinds = <String, (int, String)>{};
    for (final (i, part) in chart.parts.indexed) {
      final cell = chart.partCells[i];
      final key = part.kind.name;
      final before = kinds[key];
      kinds[key] = (
        (before?.$1 ?? 0) + 1,
        before?.$2 ?? '${cell % chart.width},${cell ~/ chart.width}',
      );
    }
    stdout.writeln('${path.split(RegExp(r'[/\\]')).last}: $kinds');
  }
}
