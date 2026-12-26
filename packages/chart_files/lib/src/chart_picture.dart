import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:chart/chart.dart';

/// A small picture of the finished [chart] as a PNG file, no side longer than
/// [side] pixels.
Uint8List pictureOf(Chart chart, {int side = 192}) {
  final scale = side / max(chart.width, chart.height);
  final width = max(1, (chart.width * scale).round());
  final height = max(1, (chart.height * scale).round());
  final paper = chart.fabric.color;
  // Red, green and blue of all squares in each pixel, and how many.
  final sums = Float64List(width * height * 3);
  final counts = Float64List(width * height);
  void add(int pixel, int color, double share) {
    counts[pixel] += share;
    sums[3 * pixel] += share * (color >> 16);
    sums[3 * pixel + 1] += share * (color >> 8 & 0xff);
    sums[3 * pixel + 2] += share * (color & 0xff);
  }

  // A square is one pixel or more, or shares it with others.
  final isLarge = scale >= 1;
  int column(double x) => min(width - 1, x * width ~/ chart.width);
  int row(double y) => min(height - 1, y * height ~/ chart.height);
  final palette = chart.palette;
  int colorIn(int cell) =>
      chart.full[cell] == 0 ? paper : palette[chart.full[cell] - 1].color;
  if (isLarge) {
    for (var y = 0; y < height; y++) {
      final cellY = (y + 0.5) * chart.height ~/ height;
      for (var x = 0; x < width; x++) {
        final cellX = (x + 0.5) * chart.width ~/ width;
        add(y * width + x, colorIn(cellY * chart.width + cellX), 1);
      }
    }
  } else {
    for (var cell = 0; cell < chart.full.length; cell++) {
      final x = column(cell % chart.width + 0.5);
      final y = row(cell ~/ chart.width + 0.5);
      add(y * width + x, colorIn(cell), 1);
    }
  }

  /// What covers a point on top of the squares.
  void cover(double x, double y, int color, double share) {
    final pixel = row(y) * width + column(x);
    final before = counts[pixel];
    for (var i = 3 * pixel; i < 3 * pixel + 3; i++) {
      sums[i] *= 1 - share;
    }
    counts[pixel] = before * (1 - share);
    add(pixel, color, before * share);
  }

  // Four points in each corner of a square are enough for one this small.
  final steps = isLarge ? max(1, (scale / 2).ceil()) : 1;
  final share = isLarge ? 1.0 : scale * scale / 4;
  for (final (i, part) in chart.parts.indexed) {
    final cell = chart.partCells[i];
    for (final corner in part.corners) {
      for (var a = 0; a < steps * steps; a++) {
        cover(
          cell % chart.width +
              (corner.isLeft ? 0 : 0.5) +
              (a % steps + 0.5) / steps / 2,
          cell ~/ chart.width +
              (corner.isTop ? 0 : 0.5) +
              (a ~/ steps + 0.5) / steps / 2,
          palette[part.color - 1].color,
          share,
        );
      }
    }
  }
  for (final line in chart.lines) {
    // One point for each pixel. In a large chart, a line is thinner than one.
    final points = max(1, (line.length * scale).ceil());
    for (var i = 0; i <= points; i++) {
      cover(
        line.x1 + (line.x2 - line.x1) * i / points,
        line.y1 + (line.y2 - line.y1) * i / points,
        palette[line.color - 1].color,
        scale >= 2 ? 0.8 : 0.5,
      );
    }
  }
  for (final item in chart.ornaments) {
    cover(item.x, item.y, palette[item.color - 1].color, isLarge ? 1 : 0.5);
  }

  final rows = Uint8List(height * (3 * width + 1));
  var at = 0;
  for (var y = 0; y < height; y++) {
    // The number of the filter. 0 is none.
    rows[at++] = 0;
    for (var x = 0; x < width; x++) {
      final pixel = y * width + x;
      for (var part = 0; part < 3; part++) {
        rows[at++] = (sums[3 * pixel + part] / counts[pixel]).round().clamp(
          0,
          255,
        );
      }
    }
  }
  return _png(width, height, rows);
}

Uint8List _png(int width, int height, Uint8List rows) {
  final result = BytesBuilder()
    ..add(const [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
  void part(String name, List<int> content) {
    final body = [...name.codeUnits, ...content];
    result
      ..add(_number(content.length))
      ..add(body)
      ..add(_number(getCrc32(body)));
  }

  // 8 bits for each of three colours.
  part('IHDR', [..._number(width), ..._number(height), 8, 2, 0, 0, 0]);
  part('IDAT', const ZLibEncoder().encodeBytes(rows));
  part('IEND', const []);
  return result.takeBytes();
}

Uint8List _number(int value) =>
    (ByteData(4)..setUint32(0, value)).buffer.asUint8List();
