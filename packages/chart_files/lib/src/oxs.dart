import 'dart:convert';
import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:xml/xml.dart' show XmlException;
import 'package:xml/xml_events.dart';

import 'opened_chart.dart';
import 'oxs_writer.dart';

/// Reads an OXS file, an open format that many programs write.
///
/// It is described at https://www.ursasoftware.com/OXSFormat/. Programs differ
/// in the details, so this accepts more than the description says.
OpenedChart readOxs(Uint8List bytes) {
  try {
    return _OxsReader(_decode(bytes)).read();
  } on XmlException catch (e) {
    throw FormatException('The file is damaged: ${e.message}');
  }
}

String _decode(Uint8List bytes) {
  if (bytes.length >= 2) {
    final little = bytes[0] == 0xff && bytes[1] == 0xfe;
    if (little || bytes[0] == 0xfe && bytes[1] == 0xff) {
      final data = ByteData.sublistView(bytes);
      final endian = little ? Endian.little : Endian.big;
      return String.fromCharCodes([
        for (var i = 2; i + 1 < bytes.length; i += 2) data.getUint16(i, endian),
      ]);
    }
  }
  try {
    return utf8.decode(bytes);
  } on FormatException {
    return latin1.decode(bytes);
  }
}

typedef _Attributes = Map<String, String>;

class _OxsReader {
  _OxsReader(this.text);

  final String text;
  final problems = ProblemCounter();

  _Attributes? properties;
  _Attributes cloth = const {};
  final items = <(_Attributes, List<_Attributes> blends)>[];
  final stitches = <_Attributes>[], partStitches = <_Attributes>[];
  final backstitches = <_Attributes>[], objects = <_Attributes>[];
  var _comments = 0;

  OpenedChart read() {
    _collect();
    final properties = this.properties;
    if (properties == null) throw const FormatException('Not an OXS file');
    final width = _size(properties['chartwidth']);
    final height = _size(properties['chartheight']);
    Chart.checkSize(width, height);

    final isFlossCross = properties['software'] == 'FlossCross';
    final isOwn = properties['software'] == oxsSoftware;

    final numbers = <String, int>{};
    final palette = <ChartColor>[];
    for (final (item, blends) in items) {
      palette.add(_color(item, blends));
      numbers[item['index'] ?? '${palette.length}'] = palette.length;
    }

    /// The position in the palette, 0 for bare fabric, or null.
    int? colorOf(String? index) {
      if (index == null || index == '0' || index.isEmpty) return 0;
      final number = numbers[index];
      if (number == null) problems.add(ProblemKind.unknownColor);
      return number;
    }

    // Most programs count squares from 0. If nothing is at 0 and something is
    // just outside the chart, this one counts from 1.
    final (shiftX, shiftY) = (_shift('x', width), _shift('y', height));

    /// The square that a stitch is in, or null.
    int? cellOf(double? x, double? y) {
      if (x == null || y == null) {
        problems.add(ProblemKind.outside);
        return null;
      }
      final column = x.floor() - shiftX, row = y.floor() - shiftY;
      if (column < 0 || column >= width || row < 0 || row >= height) {
        problems.add(ProblemKind.outside);
        return null;
      }
      return row * width + column;
    }

    final full = Uint16List(width * height);
    final parts = <int, List<PartStitch>>{};
    final unclear = <int>{};
    final lines = <LineStitch>[];
    final ornaments = <Ornament>[];
    final fullDone = <int>[], lineDone = <int>[], ornamentDone = <int>[];
    // Part stitches get their final order only in the chart. Two in different
    // squares can be equal, so tell them apart by identity.
    final partDone = Set<PartStitch>.identity();
    void addPart(int cell, PartStitch stitch, _Attributes from) {
      (parts[cell] ??= []).add(stitch);
      if (_isMarked(from)) partDone.add(stitch);
    }

    void addFull(int cell, int color, _Attributes from) {
      if (full[cell] != 0) problems.add(ProblemKind.twice);
      full[cell] = color;
      if (_isMarked(from)) fullDone.add(cell);
    }

    for (final item in stitches) {
      final color = colorOf(item['palindex']);
      if (color == null || color == 0) continue;
      final cell = cellOf(_number(item['x']), _number(item['y']));
      if (cell == null) continue;
      switch (item['objecttype']) {
        // FlossCross: a cross with each half in its own colour.
        case 'bi1':
          addPart(cell, PartStitch.half(slash: true, color: color), item);
          final other = colorOf(item['palindex2']);
          if (other == null || other == 0) continue;
          addPart(cell, PartStitch.half(slash: false, color: other), item);
        case final type? when type.startsWith('bi'):
          problems.add(ProblemKind.unknownStitch, type);
        default:
          addFull(cell, color, item);
      }
    }

    for (final item in partStitches) {
      final left = colorOf(item['palindex1']);
      final right = colorOf(item['palindex2']);
      if (left == null || right == null || left + right == 0) continue;
      final cell = cellOf(_number(item['x']), _number(item['y']));
      if (cell == null) continue;
      final direction = item['direction'];
      switch (direction) {
        // The square is split like a backslash (1) or a slash (2), and has a
        // three-quarter stitch on one side or on both.
        case '1' || '2':
          final onRight = direction == '1' ? Corner.bottomLeft : Corner.topLeft;
          // FlossCross says which of the two is only a quarter stitch, and
          // Bizzilla which is the other one.
          final (leftIsSmall, rightIsSmall) = switch ((
            item['objecttype'],
            left == 0 || right == 0 ? null : item['threequarter'],
          )) {
            ('qf1' || 'qf2', _) || (_, '1') => (false, true),
            ('qf3' || 'qf4', _) || (_, '2') => (true, false),
            _ => (false, false),
          };
          for (final (color, bare, isSmall) in [
            (left, onRight.opposite, leftIsSmall),
            (right, onRight, rightIsSmall),
          ]) {
            if (color == 0) continue;
            addPart(
              cell,
              isSmall
                  ? PartStitch.quarter(bare.opposite, color)
                  : PartStitch.threeQuarter(bare: bare, color: color),
              item,
            );
          }
          // FlossCross has other names for two of the same size.
          final isClear = isOwn || leftIsSmall || rightIsSmall;
          if (left != 0 && right != 0 && !isClear) {
            problems.add(ProblemKind.unclearPart);
            unclear.add(cell);
          }
        case '3' || '4':
          addPart(
            cell,
            PartStitch.half(
              slash: direction == '3',
              color: left == 0 ? right : left,
            ),
            item,
          );
        default:
          problems.add(
            ProblemKind.unknownStitch,
            'partstitch ${direction ?? ''}'.trim(),
          );
      }
    }

    for (final item in backstitches) {
      final color = colorOf(item['palindex']);
      if (color == null || color == 0) continue;
      final kind = switch (item['objecttype'] ?? 'backstitch') {
        'backstitch' => LineKind.backstitch,
        'straightstitch' || 'straight' || 'longstitch' => LineKind.straight,
        final other => () {
          // Such as a daisy. The format says to draw it as a line.
          problems.add(ProblemKind.unknownStitch, other);
          return LineKind.straight;
        }(),
      };
      final ends = [
        for (final key in const ['x1', 'y1', 'x2', 'y2']) _number(item[key]),
      ];
      if (ends case [final x1?, final y1?, final x2?, final y2?]) {
        final line = LineStitch(x1, y1, x2, y2, color, kind: kind);
        if (line.fits(width, height)) {
          if (_isMarked(item)) lineDone.add(lines.length);
          lines.add(line);
          continue;
        }
      }
      problems.add(ProblemKind.outside);
    }

    for (final item in objects) {
      final type = (item['objecttype'] ?? '').toLowerCase();
      final color = colorOf(item['palindex']);
      if (color == null) continue;
      final x = _number(item['x1'] ?? item['x']);
      final y = _number(item['y1'] ?? item['y']);
      if (_ornament(type) case (final kind, final size)?) {
        if (color == 0) continue;
        final ornament = Ornament(
          kind,
          x ?? -1,
          y ?? -1,
          color,
          millimetres: size,
        );
        if (ornament.fits(width, height)) {
          if (_isMarked(item)) ornamentDone.add(ornaments.length);
          ornaments.add(ornament);
        } else {
          problems.add(ProblemKind.outside);
        }
        continue;
      }
      if (color == 0) continue;
      final isWhole = x == x?.floorToDouble() && y == y?.floorToDouble();
      switch (type) {
        case 'quarter':
          final cell = cellOf(x, y);
          if (cell == null) continue;
          final corner = Corner.at(left: x! % 1 < 0.5, top: y! % 1 < 0.5);
          // FlossCross has only petites here, and doesn't say so.
          final petite = isFlossCross || item['petit']?.toLowerCase() == 'true';
          addPart(
            cell,
            petite
                ? PartStitch.petite(corner, color)
                : PartStitch.quarter(corner, color),
            item,
          );
        case 'tent' when isWhole:
          final cell = cellOf(x, y);
          if (cell == null) continue;
          final slash = item['direction'] == '2';
          addPart(cell, PartStitch.half(slash: slash, color: color), item);
        case 'fullcross' when isWhole:
          final cell = cellOf(x, y);
          if (cell != null) addFull(cell, color, item);
        default:
          problems.add(ProblemKind.unknownStitch, type);
      }
    }
    if (_comments > 0) problems.add(ProblemKind.other, 'commentbox');

    final chart = Chart(
      title: properties['charttitle']?.trim() ?? '',
      author: properties['author']?.trim() ?? '',
      copyright: properties['copyright']?.trim() ?? '',
      width: width,
      height: height,
      fabric: Fabric(
        name: cloth['comments']?.trim() ?? '',
        countPerInch: switch (_number(properties['stitchesperinch'])) {
          final count? when count > 0 && count < 1000 => count,
          _ => 14,
        },
        color: _hex(cloth['color']) ?? 0xffffff,
      ),
      palette: palette,
      full: full,
      parts: parts,
      lines: lines,
      ornaments: ornaments,
      unclear: unclear,
    );
    final marks = Marks(chart)
      ..put(fullDone, Mark.done)
      ..put(ornamentDone.map((i) => chart.firstOrnament + i), Mark.done);
    if (partDone.isNotEmpty) {
      marks.put([
        for (final (i, stitch) in chart.parts.indexed)
          if (partDone.contains(stitch)) chart.firstPart + i,
      ], Mark.done);
    }
    if (lineDone.isNotEmpty) {
      final done = Set<LineStitch>.identity()
        ..addAll(lineDone.map((i) => lines[i]));
      marks.put([
        for (final (i, piece) in chart.pieces.indexed)
          if (done.contains(piece.line)) chart.firstPiece + i,
      ], Mark.done);
    }
    return OpenedChart(chart, marks: marks, problems: problems.problems);
  }

  void _collect() {
    for (final event in parseEvents(text)) {
      if (event is! XmlStartElementEvent) continue;
      _Attributes attributes() => {
        for (final a in event.attributes) a.localName.toLowerCase(): a.value,
      };
      switch (event.localName.toLowerCase()) {
        case 'properties':
          properties ??= attributes();
        case 'palette_item':
          final item = attributes();
          item['index'] == '0' ? cloth = item : items.add((item, []));
          if (items.length >= 0xffff) {
            throw const FormatException('Many colours');
          }
        case 'blend':
          items.lastOrNull?.$2.add(attributes());
        case 'stitch':
          stitches.add(attributes());
        case 'partstitch':
          partStitches.add(attributes());
        case 'backstitch':
          backstitches.add(attributes());
        case 'object':
          objects.add(attributes());
        case 'commentbox':
          _comments++;
      }
    }
  }

  int _shift(String key, int size) {
    var outside = false;
    for (final item in stitches.followedBy(partStitches)) {
      final at = _number(item[key]);
      if (at == null) continue;
      if (at < 1 || at > size) return 0;
      if (at == size) outside = true;
    }
    return outside ? 1 : 0;
  }

  static ChartColor _color(_Attributes item, List<_Attributes> blends) {
    final color = _hex(item['color']) ?? 0x808080;
    final lineColor = _hex(item['bscolor']);
    final threads = blends.isNotEmpty
        ? [for (final blend in blends) ..._threads(blend)]
        : _threads(item);
    return ChartColor(
      color: color,
      threads: threads,
      lineColor: lineColor == color ? null : lineColor,
      lineStrands: _strands(item['bsstrands']),
    );
  }

  /// Such as `DMC 310`, `DMC    943`, or `  310` without a brand. Some programs
  /// write a blend as `DMC 823 + DMC 3799`.
  static List<Thread> _threads(_Attributes item) {
    final numbers = [
      for (final part in (item['number'] ?? '').split(' + '))
        if (part.trim().isNotEmpty) part.trim(),
    ];
    final name = item['name']?.trim() ?? '';
    final names = name.split(' + ');
    final strands = _strands(item['strands']);
    return [
      for (final (i, number) in numbers.indexed)
        Thread(
          brand: _brand.firstMatch(number)?[1] ?? '',
          code: _brand.firstMatch(number)?[2] ?? number,
          name: names.length == numbers.length ? names[i].trim() : name,
          strands: numbers.length == 1 ? strands : null,
        ),
    ];
  }

  static final _brand = RegExp(r'^(\D*[^\d\s])\s+(\S+)$');

  static int? _strands(String? text) => switch (_number(text)?.round()) {
    final strands? when strands > 0 && strands <= 100 => strands,
    _ => null,
  };

  static (OrnamentKind, double?)? _ornament(String type) {
    if (type == 'knot' || type == 'frenchknot') {
      return (OrnamentKind.knot, null);
    }
    final match = RegExp(r'^(bead|button|sequin)(\d+(?:\.\d+)?)?(mm)?$')
        .firstMatch(type);
    if (match == null) return null;
    final kind = OrnamentKind.values.byName(match[1]!);
    return (kind, match[2] == null ? null : double.tryParse(match[2]!));
  }

  static bool _isMarked(_Attributes item) =>
      item['marked']?.toLowerCase() == 'true' || item['marked'] == '1';

  static int _size(String? text) => switch (_number(text)) {
    final size? when size >= 1 && size <= maxChartSquares => size.floor(),
    _ => throw FormatException('Bad chart size', text),
  };

  /// Some programs write a comma, depending on the language of Windows.
  static double? _number(String? text) {
    final number = double.tryParse(text?.trim().replaceFirst(',', '.') ?? '');
    return number != null && number.isFinite ? number : null;
  }

  static int? _hex(String? text) {
    final match = RegExp(r'^\s*#?([0-9a-fA-F]{6})\s*$').firstMatch(text ?? '');
    return match == null ? null : int.parse(match[1]!, radix: 16);
  }
}
