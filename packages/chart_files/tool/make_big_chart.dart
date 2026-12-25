/// Makes a chart to test the speed with: large, with many colours, part
/// stitches, lines and knots.
///
///     dart run packages/chart_files/tool/make_big_chart.dart big.labra 1000
library;

import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';

const _colors = 200;

/// Used for one stitch only, and very pale.
const _hidden = _colors;

void main(List<String> arguments) {
  final [path, size] = arguments;
  final side = int.parse(size);
  final random = Random(1);

  // Soft areas with some noise, as in a pattern made from a photo.
  double wave(int x, int y, double scale) =>
      sin(x / scale) + cos(y / scale * 1.3) + sin((x + y) / scale / 1.7);
  int colorAt(int x, int y) {
    final value = wave(x, y, 60) + 0.5 * wave(x, y, 13);
    final place = (value + 4.5) / 9 * (_colors - 1) + random.nextInt(9) - 4;
    return place.round().clamp(1, _colors - 1);
  }

  final full = Uint16List(side * side);
  final parts = <int, List<PartStitch>>{};
  for (var y = 0; y < side; y++) {
    for (var x = 0; x < side; x++) {
      final cell = y * side + x;
      if (random.nextInt(40) != 0) {
        full[cell] = colorAt(x, y);
        continue;
      }
      final corner = Corner.values[random.nextInt(4)];
      parts[cell] = [
        PartStitch.threeQuarter(bare: corner, color: colorAt(x, y)),
        PartStitch.threeQuarter(bare: corner.opposite, color: colorAt(x, y)),
      ];
    }
  }
  full[side * (side * 3 ~/ 4) + side ~/ 5] = _hidden;

  final lines = <LineStitch>[];
  for (var i = 0; i < side * 3; i++) {
    var x = random.nextInt(side - 10), y = random.nextInt(side - 10);
    for (var step = 0; step < 4; step++) {
      final (toX, toY) = (x + random.nextInt(4), y + 1 + random.nextInt(2));
      lines.add(
        LineStitch(
          x.toDouble(),
          y.toDouble(),
          toX.toDouble(),
          toY.toDouble(),
          1 + random.nextInt(20) * 9,
        ),
      );
      (x, y) = (toX, toY);
    }
  }
  final chart = Chart(
    title: 'Big chart',
    width: side,
    height: side,
    palette: [
      for (var i = 0; i < _colors; i++)
        ChartColor(
          color: i == _hidden - 1
              ? 0xfffff0
              : (60 + 90 * (1 + sin(i / 11))).round() << 16 |
                    (50 + 95 * (1 + sin(i / 17 + 2))).round() << 8 |
                    (60 + 90 * (1 + sin(i / 7 + 4))).round(),
          threads: [Thread(brand: 'Test', code: '${i + 1}')],
        ),
    ],
    full: full,
    parts: parts,
    lines: lines,
    ornaments: [
      for (var i = 0; i < side * 2; i++)
        Ornament(
          i.isEven ? OrnamentKind.knot : OrnamentKind.bead,
          random.nextInt(side).toDouble(),
          random.nextInt(side).toDouble(),
          1 + random.nextInt(_colors - 1),
        ),
    ],
  );
  final project = LabraProject(
    id: LabraProject.newId(),
    title: chart.title,
    marks: Marks(chart),
  );
  File(path).writeAsBytesSync(project.encode());
  stdout.writeln(
    '${chart.full.where((c) => c != 0).length} full, ${chart.parts.length} '
    'part, ${chart.pieces.length} line steps, ${chart.ornaments.length} knots',
  );
}
