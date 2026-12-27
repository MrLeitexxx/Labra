import 'dart:typed_data';

import 'package:chart/chart.dart';

import 'json.dart';
import 'open_file.dart';
import 'opened_chart.dart';
import 'zip.dart';

/// Reads the charts of a Bizzilla project, as described in its published
/// format, version 1. Finished patterns come before drafts.
List<OpenedChart> readBizzilla(Uint8List bytes) => guard(() {
  final zip = SafeZip(bytes);
  final manifest = JsonObject.parse(zip.read('manifest.json'));
  if (JsonObject.from(manifest.map['version']).integer('major', min: 1) > 1) {
    throw const NewerFileException();
  }
  final finished = <OpenedChart>[], drafts = <OpenedChart>[];
  for (final entry in manifest.list('charts', JsonObject.from)) {
    final chart = JsonObject.parse(zip.read(entry.get('file')));
    final list = chart.map['stage'] == 'pattern' ? finished : drafts;
    list.add(_readChart(chart, '${finished.length + drafts.length + 1}'));
  }
  // The newest pattern is the last one.
  final charts = [...finished.reversed, ...drafts.reversed];
  if (charts.isEmpty) throw const FormatException('The project has no charts');
  return charts;
});

OpenedChart _readChart(JsonObject o, String name) {
  final width = o.integer('width', min: 1);
  final height = o.integer('height', min: 1);
  Chart.checkSize(width, height);

  final rows = o.get<List<Object?>>('fullStitches');
  if (rows.length != height) {
    throw FormatException('${rows.length} rows instead of $height');
  }
  final full = Uint16List(width * height);
  for (final (y, row) in rows.indexed) {
    var x = 0;
    for (final run in row is List ? row : const [null]) {
      if (run case [final int count, final int color]
          when count > 0 &&
              count <= width - x &&
              color >= 0 &&
              color <= 0xffff) {
        full.fillRange(y * width + x, y * width + x + count, color);
        x += count;
      } else {
        throw FormatException('Bad stitches in row $y', run);
      }
    }
    if (x != width) throw FormatException('Row $y has $x squares');
  }

  final palette = o.list('palette', _readColor);
  // Everything but full stitches names its own colour, which may be missing
  // above.
  final numbers = <Object, int>{
    for (final (i, color) in palette.indexed) _key(color): i + 1,
  };
  int numberOf(JsonObject group) {
    final color = _readColor(group.map);
    return numbers.putIfAbsent(_key(color), () {
      // Another colour may have got its symbol since. Bizzilla then chooses a
      // new one for this colour.
      final isTaken = palette.any((other) => other.symbol == color.symbol);
      palette.add(isTaken ? color.withSymbol(null) : color);
      return palette.length;
    });
  }

  final parts = <int, List<PartStitch>>{};
  for (final group in o.list('partStitches', JsonObject.from)) {
    final color = numberOf(group);
    for (final item in group.get<List<Object?>>('stitches')) {
      if (item case [final int x, final int y, final String corners]
          when x >= 0 && x < width && y >= 0 && y < height) {
        (parts[y * width + x] ??= []).addAll(_readPart(corners, color));
      } else {
        throw FormatException('Bad part stitch', item);
      }
    }
  }

  final lines = <LineStitch>[];
  for (final group in o.list('backstitches', JsonObject.from)) {
    final color = numberOf(group);
    for (final item in group.get<List<Object?>>('lines')) {
      if (item case [final num x1, final num y1, final num x2, final num y2]) {
        lines.add(
          LineStitch(
            x1.toDouble(),
            y1.toDouble(),
            x2.toDouble(),
            y2.toDouble(),
            color,
          ),
        );
      } else {
        throw FormatException('Bad backstitch', item);
      }
    }
  }

  final ornaments = <Ornament>[];
  final problems = ProblemCounter();
  for (final item in o.get<List<Object?>?>('ornaments') ?? const []) {
    final fields = item is Map<String, Object?> ? item : const {};
    final kind = switch (fields['kind']) {
      'knot' => OrnamentKind.knot,
      'bead' => OrnamentKind.bead,
      _ => null,
    };
    if (kind == null) {
      // Later versions can add kinds, whose fields may differ too.
      problems.add(
        ProblemKind.unknownStitch,
        switch (fields['kind']) {
          final String name => name,
          _ => '',
        },
        switch (fields['points']) {
          final List<Object?> points when points.isNotEmpty => points.length,
          _ => 1,
        },
      );
      continue;
    }
    final group = JsonObject.from(item);
    final color = numberOf(group);
    final size = group.get<num?>('size');
    if (size != null && !(size > 0 && size <= 1000)) {
      throw FormatException('Bad size', size);
    }
    for (final point in group.get<List<Object?>>('points')) {
      if (point case [final num x, final num y]) {
        ornaments.add(
          Ornament(
            kind,
            x.toDouble(),
            y.toDouble(),
            color,
            millimetres: size?.toDouble(),
          ),
        );
      } else {
        throw FormatException('Bad point', point);
      }
    }
  }

  final fabric = JsonObject.from(o.map['fabric']);
  final count = fabric.get<num>('countPerInch');
  Chart make(List<ChartColor> palette) => Chart(
    title: o.get<String?>('title') ?? '',
    author: o.get<String?>('author') ?? '',
    copyright: o.get<String?>('copyright') ?? '',
    width: width,
    height: height,
    fabric: Fabric(
      name: fabric.get<String?>('name') ?? '',
      countPerInch: count > 0 && count < 1000 ? count.toDouble() : 14,
      color: colorFromJson(fabric.map['color']),
    ),
    palette: palette,
    full: full,
    parts: parts,
    lines: lines,
    ornaments: ornaments,
  );
  var chart = make(palette);
  if (palette.any((color) => color.symbol == null)) {
    // Bizzilla only writes the symbols that the user chose, and works out the
    // others in this same way.
    final symbols = symbolsOf(chart);
    chart = make([
      for (final (i, color) in palette.indexed) color.withSymbol(symbols[i]),
    ]);
  }
  return OpenedChart(chart, problems: problems.problems, name: name);
}

ChartColor _readColor(Object? json) {
  final o = JsonObject.from(json);
  final symbol = o.map['symbol'];
  return ChartColor(
    color: colorFromJson(o.map['color']),
    threads: o.list('threads', (item) {
      final thread = JsonObject.from(item);
      return Thread(
        brand: thread.get('brand'),
        code: thread.get('code'),
        name: thread.get<String?>('name') ?? '',
        strands: thread.integer('strands', min: 1, max: 100),
      );
    }),
    symbol: symbol == null ? null : JsonObject.from(symbol).get('path'),
    lineStrands: 1,
  );
}

/// What makes two colours the same, according to the format.
Object _key(ChartColor color) => (color.color, color.code);

/// In the format, each corner belongs to only one colour, so the corners say
/// what kind of stitch it is.
Iterable<PartStitch> _readPart(String text, int color) {
  const names = {
    'tl': Corner.topLeft,
    'tr': Corner.topRight,
    'bl': Corner.bottomLeft,
    'br': Corner.bottomRight,
  };
  final corners = {
    for (final name in text.split(' '))
      names[name] ?? (throw FormatException('Unknown corner', text)),
  };
  if (corners.length == 4) {
    return [
      PartStitch.half(slash: false, color: color),
      PartStitch.half(slash: true, color: color),
    ];
  }
  if (corners.length == 3) {
    final bare = Corner.values.firstWhere((c) => !corners.contains(c));
    return [PartStitch.threeQuarter(bare: bare, color: color)];
  }
  if (corners.length == 2 && corners.first.opposite == corners.last) {
    final slash = corners.contains(Corner.topRight);
    return [PartStitch.half(slash: slash, color: color)];
  }
  return [for (final corner in corners) PartStitch.quarter(corner, color)];
}
