import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:chart/chart.dart';

import 'json.dart';
import 'open_file.dart';
import 'opened_chart.dart';
import 'zip.dart';

/// The extension of Labra's own project files, without the dot.
const projectFileExtension = 'labra';

/// The version of the format that this package writes. It reads any file with
/// the same major version. See docs/LABRA_FORMAT.md.
const formatMajor = 1, formatMinor = 0;

/// The file that a chart came from. Keeping it means that a later version of
/// Labra can read more from it.
class OriginalFile {
  const OriginalFile(this.name, this.bytes);

  final String name;
  final Uint8List bytes;
}

/// A chart that someone is stitching, with everything that belongs to it.
class LabraProject {
  LabraProject({
    required this.id,
    required this.title,
    required this.marks,
    this.original,
    this.extra = const {},
    this.otherFiles = const {},
  });

  /// Reads a project. Throws a [FormatException] if [bytes] are damaged or of
  /// another kind, and a [NewerFileException] if too new.
  factory LabraProject.decode(Uint8List bytes) => guard(() {
    final zip = SafeZip(bytes);
    final manifest = JsonObject.parse(zip.read(_manifestFile));
    if (manifest.map['format'] != 'labra') {
      throw const FormatException('This is not a Labra project');
    }
    final version = JsonObject.from(manifest.map['version']);
    if (version.integer('major', min: 1) > formatMajor) {
      throw const NewerFileException();
    }
    final id = manifest.get<String>('id');
    if (!RegExp(r'^[A-Za-z0-9_-]{1,64}$').hasMatch(id)) {
      throw FormatException('Bad ID', id);
    }
    final chart = _readChart(JsonObject.parse(zip.read(_chartFile)));
    final marks = JsonObject.parse(zip.read(_marksFile));
    final originalName = manifest.get<String?>('original');
    return LabraProject(
      id: id,
      title: manifest.get<String?>('title') ?? '',
      marks: Marks.fromRuns(chart, marks.list('runs', (run) => run)),
      original: originalName == null || !zip.contains(_originalFile)
          ? null
          : OriginalFile(originalName, zip.read(_originalFile)),
      extra: manifest.without(const {
        'format', 'version', 'id', 'title', 'original', //
      }),
      otherFiles: {for (final name in zip.unread) name: zip.read(name)},
    );
  });

  /// A new random ID.
  static String newId() {
    final random = Random.secure();
    return [
      for (var i = 0; i < 16; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
  }

  /// Stays the same for the life of the project.
  final String id;

  /// The user can change this. The chart keeps its own title.
  final String title;
  final Marks marks;
  final OriginalFile? original;

  /// What newer versions added, kept as it is.
  final Map<String, Object?> extra;
  final Map<String, Uint8List> otherFiles;

  Chart get chart => marks.chart;
  OpenedChart get opened => OpenedChart(chart, marks: marks, name: title);

  Uint8List encode() {
    final archive = Archive();
    void add(String name, Uint8List bytes) =>
        archive.add(ArchiveFile.bytes(name, bytes));
    add(
      _manifestFile,
      encodeJson({
        ...extra,
        'format': 'labra',
        'version': {'major': formatMajor, 'minor': formatMinor},
        'id': id,
        'title': title,
        'original': ?original?.name,
      }),
    );
    add(_chartFile, encodeJson(_chartToJson(chart)));
    add(_marksFile, encodeJson({'runs': marks.toRuns()}));
    if (original case final original?) add(_originalFile, original.bytes);
    otherFiles.forEach(add);
    return ZipEncoder().encodeBytes(archive);
  }
}

const _manifestFile = 'manifest.json';
const _chartFile = 'chart.json';
const _marksFile = 'marks.json';

/// Always the same name in the ZIP, because the real one could be anything.
const _originalFile = 'original';

Map<String, Object?> _chartToJson(Chart chart) => {
  'title': chart.title,
  'author': chart.author,
  'copyright': chart.copyright,
  'width': chart.width,
  'height': chart.height,
  'fabric': {
    'name': chart.fabric.name,
    'countPerInch': chart.fabric.countPerInch,
    'color': colorToJson(chart.fabric.color),
  },
  'palette': [
    for (final item in chart.palette)
      {
        'color': colorToJson(item.color),
        'threads': [
          for (final thread in item.threads)
            {
              'brand': thread.brand,
              'code': thread.code,
              'name': thread.name,
              'strands': ?thread.strands,
            },
        ],
        'symbol': ?item.symbol,
        if (item.lineColor case final color?) 'lineColor': colorToJson(color),
        'lineStrands': ?item.lineStrands,
      },
  ],
  'full': _runs(chart.full),
  'parts': [
    for (final (i, stitch) in chart.parts.indexed)
      [
        chart.partCells[i] % chart.width,
        chart.partCells[i] ~/ chart.width,
        stitch.kind.name,
        [
          for (final corner in Corner.values)
            if (stitch.corners.contains(corner)) corner.name,
        ].join(' '),
        stitch.color,
      ],
  ],
  'lines': [
    for (final line in chart.lines)
      [line.x1, line.y1, line.x2, line.y2, line.kind.name, line.color],
  ],
  'ornaments': [
    for (final item in chart.ornaments)
      [item.x, item.y, item.kind.name, item.color, ?item.millimetres],
  ],
};

List<List<int>> _runs(Uint16List cells) {
  final runs = <List<int>>[];
  for (final cell in cells) {
    if (runs.isNotEmpty && runs.last[1] == cell) {
      runs.last[0]++;
    } else {
      runs.add([1, cell]);
    }
  }
  return runs;
}

Chart _readChart(JsonObject o) {
  final width = o.integer('width', min: 1);
  final height = o.integer('height', min: 1);
  Chart.checkSize(width, height);
  final full = Uint16List(width * height);
  var at = 0;
  for (final run in o.get<List<Object?>>('full')) {
    if (run case [final int count, final int color]
        when count > 0 &&
            count <= full.length - at &&
            color >= 0 &&
            color <= 0xffff) {
      full.fillRange(at, at += count, color);
    } else {
      throw FormatException('Bad stitches', run);
    }
  }
  if (at != full.length) throw FormatException('$at squares');

  final parts = <int, List<PartStitch>>{};
  for (final item in o.get<List<Object?>>('parts')) {
    if (item
        case [
          final int x,
          final int y,
          final String kind,
          final String corners,
          final int color,
        ]
        when x >= 0 && x < width && y >= 0 && y < height) {
      (parts[y * width + x] ??= []).add(_readPart(kind, corners, color));
    } else {
      throw FormatException('Bad part stitch', item);
    }
  }
  final fabric = JsonObject.from(o.map['fabric']);
  final count = fabric.get<num>('countPerInch').toDouble();
  if (!(count > 0 && count < 1000)) throw FormatException('Bad count: $count');
  return Chart(
    title: o.get('title'),
    author: o.get('author'),
    copyright: o.get('copyright'),
    width: width,
    height: height,
    fabric: Fabric(
      name: fabric.get('name'),
      countPerInch: count,
      color: colorFromJson(fabric.map['color']),
    ),
    palette: o.list('palette', _readColor),
    full: full,
    parts: parts,
    lines: o.list(
      'lines',
      (item) => switch (item) {
        [
          final num x1,
          final num y1,
          final num x2,
          final num y2,
          final String kind,
          final int color,
        ] =>
          LineStitch(
            x1.toDouble(),
            y1.toDouble(),
            x2.toDouble(),
            y2.toDouble(),
            color,
            kind: _named(LineKind.values, kind),
          ),
        _ => throw FormatException('Bad line', item),
      },
    ),
    ornaments: o.list(
      'ornaments',
      (item) => switch (item) {
        [
          final num x,
          final num y,
          final String kind,
          final int color,
          ...final rest,
        ] =>
          Ornament(
            _named(OrnamentKind.values, kind),
            x.toDouble(),
            y.toDouble(),
            color,
            millimetres: switch (rest) {
              [final num size, ...] => size.toDouble(),
              _ => null,
            },
          ),
        _ => throw FormatException('Bad ornament', item),
      },
    ),
  );
}

ChartColor _readColor(Object? json) {
  final o = JsonObject.from(json);
  final lineColor = o.map['lineColor'];
  return ChartColor(
    color: colorFromJson(o.map['color']),
    threads: o.list('threads', (item) {
      final thread = JsonObject.from(item);
      return Thread(
        brand: thread.get('brand'),
        code: thread.get('code'),
        name: thread.get('name'),
        strands: thread.get('strands'),
      );
    }),
    symbol: o.get('symbol'),
    lineColor: lineColor == null ? null : colorFromJson(lineColor),
    lineStrands: o.get('lineStrands'),
  );
}

PartStitch _readPart(String kind, String text, int color) {
  final corners = {
    for (final name in text.split(' ')) _named(Corner.values, name),
  };
  final first = corners.first;
  final stitch = switch (_named(PartKind.values, kind)) {
    PartKind.quarter => PartStitch.quarter(first, color),
    PartKind.petite => PartStitch.petite(first, color),
    PartKind.half => PartStitch.half(
      slash: first == Corner.topRight || first == Corner.bottomLeft,
      color: color,
    ),
    PartKind.threeQuarter => PartStitch.threeQuarter(
      bare: Corner.values.firstWhere(
        (corner) => !corners.contains(corner),
        orElse: () => throw FormatException('Bad corners', text),
      ),
      color: color,
    ),
  };
  if (stitch.corners.length != corners.length ||
      !stitch.corners.containsAll(corners)) {
    throw FormatException('Bad corners', text);
  }
  return stitch;
}

T _named<T extends Enum>(List<T> values, String name) =>
    values.asNameMap()[name] ?? (throw FormatException('Unknown kind', name));
