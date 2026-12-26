import 'dart:math';
import 'dart:typed_data';

import 'package:chart/chart.dart';

/// A small pattern to practise on: a luzzu, a fishing boat from Malta. It has
/// every kind of stitch that Labra can mark.
Chart sampleChart(String title) {
  const width = 46, height = 32;
  const palette = [
    ChartColor(
      color: 0xffd42a,
      threads: [_Dmc(code: '444', name: 'Lemon Dark')],
    ),
    ChartColor(
      color: 0x1f6fc1,
      threads: [_Dmc(code: '3843', name: 'Electric Blue')],
    ),
    ChartColor(
      color: 0xc72b3b,
      threads: [_Dmc(code: '321', name: 'Red')],
    ),
    ChartColor(
      color: 0x3f8f45,
      threads: [_Dmc(code: '701', name: 'Green Light')],
    ),
    ChartColor(
      color: 0xffffff,
      threads: [_Dmc(code: 'Blanc', name: 'White')],
    ),
    ChartColor(
      color: 0x9ed3e6,
      threads: [_Dmc(code: '3761', name: 'Sky Blue Light')],
    ),
    ChartColor(
      color: 0x2f7f9f,
      threads: [_Dmc(code: '3810', name: 'Turquoise Dark')],
    ),
    ChartColor(
      color: 0xf08a24,
      threads: [_Dmc(code: '970', name: 'Pumpkin Light')],
    ),
    // The same thread as the lines of most patterns, with one strand.
    ChartColor(
      color: 0x202020,
      threads: [_Dmc(code: '310', name: 'Black', strands: 1)],
      lineStrands: 1,
    ),
  ];
  const yellow = 1, blue = 2, red = 3, green = 4, white = 5, foam = 6, sea = 7;
  const orange = 8, black = 9;

  final full = Uint16List(width * height);
  final parts = <int, List<PartStitch>>{};
  final lines = <LineStitch>[];
  final ornaments = <Ornament>[];
  void fill(int x, int y, int color) => full[y * width + x] = color;
  void part(int x, int y, PartStitch stitch) =>
      (parts[y * width + x] ??= []).add(stitch);

  // The hull. Its upper edge falls towards the middle, by at most one square
  // for each column, so that every step is a square with a diagonal.
  const left = 3, seaLevel = 25;
  const falls = {0, 1, 3, 6, 10, 15};
  final edge = <int>[12];
  for (var i = 0; i < 40; i++) {
    // The other half is a mirror image.
    final int fall = falls.contains(i)
        ? 1
        : falls.contains(39 - i)
        ? -1
        : 0;
    edge.add(edge.last + fall);
  }
  // From the upper edge down.
  const stripes = [yellow, blue, blue, red, yellow, green, green, green];
  // How far down the hull goes at each column. It gets narrow at the ends.
  int bottomAt(int i) => min(seaLevel, 16 + 2 * min(i, 39 - i));
  int? colorAt(int i, int depth) => depth < 0
      ? null
      : depth < stripes.length
      ? stripes[depth]
      : red;
  for (var i = 0; i < 40; i++) {
    final x = left + i, from = edge[i], to = edge[i + 1];
    final upper = min(from, to);
    for (var y = upper; y < bottomAt(i); y++) {
      if (from == to) {
        fill(x, y, colorAt(i, y - from)!);
        continue;
      }
      // The diagonal of each stripe goes through one square. Above it is one
      // colour, and below it the next.
      final below = colorAt(i, y - upper)!;
      final above = colorAt(i, y - upper - 1);
      if (above == below) {
        fill(x, y, below);
        continue;
      }
      final isFalling = to > from;
      final bare = isFalling ? Corner.topRight : Corner.topLeft;
      if (above != null) {
        part(x, y, PartStitch.threeQuarter(bare: bare.opposite, color: above));
      }
      part(x, y, PartStitch.threeQuarter(bare: bare, color: below));
    }
    lines.add(
      LineStitch(x.toDouble(), from.toDouble(), x + 1, to.toDouble(), black),
    );
  }

  // A post at each end.
  for (final x in [left, left + 39]) {
    fill(x, 11, white);
    fill(x, 10, red);
  }

  // Eyes at the front, as every luzzu has them.
  for (final x in [left + 5, left + 34]) {
    final y = edge[x - left] + 2;
    for (var row = y; row < y + 2; row++) {
      for (var column = x; column < x + 2; column++) {
        parts.remove(row * width + column);
        fill(column, row, white);
      }
    }
    ornaments.add(Ornament(OrnamentKind.knot, x + 1, y + 1, black));
    lines.addAll([
      LineStitch(x + 0.0, y + 0.0, x + 2, y + 0.0, black),
      LineStitch(x + 0.0, y + 2, x + 2, y + 2, black),
      LineStitch(x + 0.0, y + 0.0, x + 0.0, y + 2, black),
      LineStitch(x + 2, y + 0.0, x + 2, y + 2, black),
    ]);
  }

  // The sea: whole stitches, then half stitches that get lighter.
  for (var x = 0; x < width; x++) {
    fill(x, seaLevel, (x ~/ 3).isEven ? foam : sea);
    fill(x, seaLevel + 1, sea);
    fill(x, seaLevel + 2, (x + 1) % 7 < 3 ? foam : sea);
    for (var y = seaLevel + 3; y < height - 1; y++) {
      if ((x + 2 * y) % 5 == 0) continue;
      part(x, y, PartStitch.half(slash: true, color: y.isEven ? sea : foam));
    }
  }
  // Light on the water.
  for (final x in [6, 14, 23, 31, 40]) {
    ornaments.add(Ornament(OrnamentKind.bead, x + .5, seaLevel + 1.5, yellow));
  }

  // The sun, round because of its corners.
  const sunX = 30, sunY = 2;
  for (var y = 0; y < 5; y++) {
    for (var x = 0; x < 5; x++) {
      final isEdgeX = x == 0 || x == 4, isEdgeY = y == 0 || y == 4;
      if (!isEdgeX || !isEdgeY) {
        fill(sunX + x, sunY + y, orange);
        continue;
      }
      final corner = Corner.at(left: x == 0, top: y == 0);
      part(
        sunX + x,
        sunY + y,
        PartStitch.threeQuarter(bare: corner, color: orange),
      );
    }
  }
  // Rays of quarter stitches.
  for (final (x, y, corner) in const [
    (29, 1, Corner.topLeft),
    (35, 1, Corner.topRight),
    (29, 7, Corner.bottomLeft),
    (35, 7, Corner.bottomRight),
  ]) {
    part(x, y, PartStitch.quarter(corner, yellow));
  }

  // Two gulls.
  for (final (x, y) in const [(11.0, 5.0), (19.0, 3.0)]) {
    lines.addAll([
      LineStitch(x - 3, y, x - 1.5, y - 1, black),
      LineStitch(x - 1.5, y - 1, x, y, black),
      LineStitch(x, y, x + 1.5, y - 1, black),
      LineStitch(x + 1.5, y - 1, x + 3, y, black),
    ]);
  }

  return Chart(
    title: title,
    author: 'Labra',
    width: width,
    height: height,
    fabric: const Fabric(name: 'Aida'),
    palette: palette,
    full: full,
    parts: parts,
    lines: lines,
    ornaments: ornaments,
  );
}

class _Dmc extends Thread {
  const _Dmc({required super.code, required super.name, super.strands = 2})
    : super(brand: 'DMC');
}
