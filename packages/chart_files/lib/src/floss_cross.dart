import 'dart:typed_data';

import 'package:chart/chart.dart';

import 'json.dart';
import 'opened_chart.dart';
import 'zip.dart';

/// Reads an `.fcjson` file from FlossCross.
///
/// The format isn't published. What is known comes from the FlossCross pattern
/// generator by Sam Myers, and from a file with every kind of stitch. That one
/// shows how full and petite stitches are stored. For the others, it doesn't
/// say which corner or diagonal they mean, so they are counted as a problem.
List<OpenedChart> readFlossCross(Uint8List bytes) => guard(() {
  final file = JsonObject.parse(bytes);
  final info = file.map['info'];
  final title = switch (info) {
    {'title': final String title} => title.trim(),
    _ => '',
  };
  final images = JsonObject.from(file.map['model'])
      .list('images', JsonObject.from);
  if (images.isEmpty) throw const FormatException('The file has no charts');
  return [for (final image in images) _readImage(image, title)];
});

OpenedChart _readImage(JsonObject image, String title) {
  final problems = ProblemCounter()..add(ProblemKind.untested, 'FlossCross');
  final width = image.integer('width', min: 1);
  final height = image.integer('height', min: 1);
  Chart.checkSize(width, height);

  final defaults = image.map['defaults'];
  int? usual(String key) => switch (defaults) {
    final Map<String, Object?> map => switch (map[key]) {
      final int strands when strands > 0 && strands <= 100 => strands,
      _ => null,
    },
    _ => null,
  };
  final strands = usual('crossStrands'), lineStrands = usual('bsStrands');
  final palette = image.list('flossIndexes', (item) {
    final floss = JsonObject.from(item);
    final brand = floss.map['sys'], name = floss.map['name'];
    return ChartColor(
      color: _color(floss.map['rgb']) ?? 0x808080,
      threads: [
        Thread(
          brand: brand is String ? brand.trim() : '',
          code: '${floss.map['id'] ?? ''}'.trim(),
          name: name is String ? name.trim() : '',
          strands: strands,
        ),
      ],
      lineStrands: lineStrands,
    );
  });
  // A square names a kind of stitch, which names its thread.
  final kinds = image.list('crossIndexes', JsonObject.from);

  final full = Uint16List(width * height);
  final parts = <int, List<PartStitch>>{};
  for (final layer in image.list('layers', JsonObject.from)) {
    final layerWidth = layer.integer('width');
    final (left, top) = switch (layer.map['position']) {
      {'left': final int left, 'top': final int top} => (left, top),
      _ => (0, 0),
    };
    final squares = layer.get<List<Object?>?>('cross') ?? const [];
    if (squares.length != layerWidth * layer.integer('height')) {
      throw FormatException('${squares.length} squares');
    }
    for (final (i, square) in squares.indexed) {
      if (square == null || square is int && square < 0) continue;
      if (square is! int || square >= kinds.length) {
        problems.add(ProblemKind.unknownColor);
        continue;
      }
      final kind = kinds[square].map;
      if (kind case {'tp': 'pt', 'fis': final List<Object?> corners}
          when corners.length == 4) {
        _addPetites(
          full,
          parts,
          (left + i % layerWidth, top + i ~/ layerWidth),
          (width, height),
          corners,
          palette.length,
          problems,
        );
        continue;
      }
      final floss = kind['fi'];
      if (kind['tp'] != 'cr' || floss is! int) {
        problems.add(ProblemKind.unknownStitch, '${kind['tp'] ?? ''}');
        continue;
      }
      if (floss < 0 || floss >= palette.length) {
        problems.add(ProblemKind.unknownColor);
        continue;
      }
      final x = left + i % layerWidth, y = top + i ~/ layerWidth;
      if (x < 0 || x >= width || y < 0 || y >= height) {
        problems.add(ProblemKind.outside);
        continue;
      }
      // Later layers are on top.
      full[y * width + x] = floss + 1;
      parts.remove(y * width + x);
    }
    for (final MapEntry(:key, :value) in layer.without(const {
      'cross',
    }).entries) {
      if (value is List && value.isNotEmpty) {
        problems.add(ProblemKind.unknownStitch, key, value.length);
      }
    }
  }

  final cloth = image.map['cloth'];
  final name = image.map['name'];
  return OpenedChart(
    Chart(
      title: title.isEmpty && name is String ? name.trim() : title,
      width: width,
      height: height,
      fabric: Fabric(
        name: switch (cloth) {
          {'type': final String type} => type,
          _ => '',
        },
        color: switch (cloth) {
          {'color': final Object color} => _color(color) ?? 0xffffff,
          _ => 0xffffff,
        },
      ),
      palette: palette,
      full: full,
      parts: parts,
    ),
    problems: problems.problems,
    name: name is String ? name.trim() : null,
  );
}

/// A square with a small stitch in each corner: top left, top right, bottom
/// left and bottom right.
void _addPetites(
  Uint16List full,
  Map<int, List<PartStitch>> parts,
  (int x, int y) place,
  (int width, int height) size,
  List<Object?> flosses,
  int colors,
  ProblemCounter problems,
) {
  final (x, y) = place;
  final (width, height) = size;
  if (x < 0 || x >= width || y < 0 || y >= height) {
    return problems.add(ProblemKind.outside);
  }
  final stitches = <PartStitch>[];
  for (final (i, corner) in Corner.values.indexed) {
    final floss = flosses[i];
    if (floss == null || floss is int && floss < 0) continue;
    if (floss is! int || floss >= colors) {
      problems.add(ProblemKind.unknownColor);
      continue;
    }
    stitches.add(PartStitch.petite(corner, floss + 1));
  }
  if (stitches.isEmpty) return;
  // Whatever an earlier layer had here is below it.
  full[y * width + x] = 0;
  parts[y * width + x] = stitches;
}

/// Newer versions write these with decimals.
int? _color(Object? value) => switch (value) {
  [final num red, final num green, final num blue]
      when [red, green, blue].every((part) => part >= 0 && part <= 255) =>
    red.round() << 16 | green.round() << 8 | blue.round(),
  _ => null,
};
