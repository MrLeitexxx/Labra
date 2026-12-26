import 'dart:typed_data';

import 'package:chart/chart.dart';

import 'json.dart';
import 'opened_chart.dart';
import 'zip.dart';

/// Reads an `.fcjson` file from FlossCross.
///
/// The format isn't published. What is known comes from the FlossCross pattern
/// generator by Sam Myers, and from one chart that FlossCross saved as
/// `.fcjson`, OXS and PDF. Those show which corners each kind of stitch covers.
/// Kinds that aren't in that chart are counted as a problem.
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
  final problems = ProblemCounter();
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

  /// The position in the palette, counted from 1, or null.
  int? colorOf(Object? floss) {
    if (floss is int && floss >= 0 && floss < palette.length) return floss + 1;
    problems.add(ProblemKind.unknownColor);
    return null;
  }

  final full = Uint16List(width * height);
  final parts = <int, List<PartStitch>>{};
  final lines = <LineStitch>[];
  final layers = image.list('layers', JsonObject.from);
  // The chart that all this was compared with has only one.
  if (layers.length > 1) problems.add(ProblemKind.untested, 'FlossCross');
  for (final layer in layers) {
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
      final isFull = kind['tp'] == 'cr' && kind['fi'] is int;
      final pieces = isFull ? null : _parts(kind);
      if (!isFull && pieces == null) {
        problems.add(ProblemKind.unknownStitch, '${kind['tp'] ?? ''}');
        continue;
      }
      final x = left + i % layerWidth, y = top + i ~/ layerWidth;
      if (x < 0 || x >= width || y < 0 || y >= height) {
        problems.add(ProblemKind.outside);
        continue;
      }
      // Later layers are on top.
      final cell = y * width + x;
      if (pieces == null) {
        final color = colorOf(kind['fi']);
        if (color == null) continue;
        full[cell] = color;
        parts.remove(cell);
        continue;
      }
      final stitches = [
        for (final (floss, stitch) in pieces)
          if (colorOf(floss) case final color?) stitch(color),
      ];
      if (stitches.isEmpty) continue;
      full[cell] = 0;
      parts[cell] = stitches;
    }
    for (final item in layer.get<List<Object?>?>('backstitch') ?? const []) {
      if (item case {'c': final int floss, 'p': final List<Object?> pieces}) {
        for (final piece in pieces) {
          if (piece case [
            final num x1,
            final num y1,
            final num x2,
            final num y2,
          ]) {
            final color = colorOf(floss);
            if (color == null) continue;
            final line = LineStitch(
              left + x1.toDouble(),
              top + y1.toDouble(),
              left + x2.toDouble(),
              top + y2.toDouble(),
              color,
            );
            if (line.fits(width, height)) {
              lines.add(line);
            } else {
              problems.add(ProblemKind.outside);
            }
          } else {
            problems.add(ProblemKind.unknownStitch, 'backstitch');
          }
        }
      } else {
        problems.add(ProblemKind.unknownStitch, 'backstitch');
      }
    }
    for (final MapEntry(:key, :value) in layer.without(const {
      'cross',
      'backstitch',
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
      lines: lines,
    ),
    problems: problems.problems,
    name: name is String ? name.trim() : null,
  );
}

typedef _Piece = (Object? floss, PartStitch Function(int color) stitch);

/// What a kind of square consists of, or null if it isn't known.
List<_Piece>? _parts(Map<String, Object?> kind) {
  final floss = kind['fi'];
  switch ((kind['tp'], kind['fis'])) {
    case ('hc2', _):
      return [(floss, (color) => PartStitch.half(slash: true, color: color))];
    // A cross with each half in its own colour.
    case ('bi1', [final slash, final backslash]):
      return [
        (slash, (color) => PartStitch.half(slash: true, color: color)),
        (backslash, (color) => PartStitch.half(slash: false, color: color)),
      ];
    // A small stitch in each corner, or not in all of them.
    case ('pt', final List<Object?> corners) when corners.length == 4:
      return [
        for (final (i, corner) in Corner.values.indexed)
          if (corners[i] case final floss? when floss is! int || floss >= 0)
            (floss, (color) => PartStitch.petite(corner, color)),
      ];
    // A three-quarter stitch, alone or with a quarter stitch in the corner
    // that it leaves free.
    case (final String type, final flosses):
      final bare = switch (type) {
        'qt1' || 'qf1' => Corner.topRight,
        'qt2' || 'qf2' => Corner.bottomRight,
        'qt3' || 'qf3' => Corner.bottomLeft,
        'qt4' || 'qf4' => Corner.topLeft,
        _ => null,
      };
      if (bare == null) return null;
      PartStitch most(int color) =>
          PartStitch.threeQuarter(bare: bare, color: color);
      if (type.startsWith('qt')) return [(floss, most)];
      return switch (flosses) {
        [final large, final small] => [
          (large, most),
          (small, (color) => PartStitch.quarter(bare, color)),
        ],
        _ => null,
      };
    default:
      return null;
  }
}

/// Newer versions write these with decimals.
int? _color(Object? value) => switch (value) {
  [final num red, final num green, final num blue]
      when [red, green, blue].every((part) => part >= 0 && part <= 255) =>
    red.round() << 16 | green.round() << 8 | blue.round(),
  _ => null,
};
