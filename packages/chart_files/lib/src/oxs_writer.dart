import 'dart:convert';
import 'dart:typed_data';

import 'package:chart/chart.dart';

/// Writes [chart] as an OXS file, which many other programs can open. With
/// [marks], done stitches are marked in it. The [title] can be another one.
///
/// The format has no parked threads, mistakes or days. It has symbols only as
/// numbers, so every program chooses its own.
Uint8List writeOxs(Chart chart, {Marks? marks, String? title}) {
  final out = StringBuffer('<?xml version="1.0" encoding="UTF-8"?>\n<chart>\n');
  void tag(String name, Map<String, Object?> attributes, {bool end = true}) {
    out.write('<$name');
    attributes.forEach((key, value) {
      if (value != null) out.write(' $key="${_escape('$value')}"');
    });
    out.write(end ? '/>\n' : '>\n');
  }

  void section(String name, void Function() write) {
    out.write('<$name>\n');
    write();
    out.write('</$name>\n');
  }

  bool isDone(int number) => marks?.isDone(number) ?? false;
  String? marked(int number) => isDone(number) ? 'true' : null;

  tag('format', {
    'comments01':
        'Open Cross Stitch format, see '
        'https://www.ursasoftware.com/OXSFormat/',
  });
  final count = _number(chart.fabric.countPerInch);
  tag('properties', {
    'oxsversion': '1.0',
    'software': oxsSoftware,
    'software_version': '',
    'chartheight': chart.height,
    'chartwidth': chart.width,
    'charttitle': title ?? chart.title,
    'author': chart.author,
    'copyright': chart.copyright,
    'instructions': '',
    'stitchesperinch': count,
    'stitchesperinch_y': count,
    'palettecount': chart.palette.length,
  });

  section('palette', () {
    final cloth = _hex(chart.fabric.color);
    tag('palette_item', {
      'index': 0,
      'number': 'cloth',
      'name': 'cloth',
      'color': cloth,
      'printcolor': cloth,
      'blendcolor': 'nil',
      'comments': chart.fabric.name,
      'strands': 2,
      'symbol': 0,
      'dashpattern': '',
      'bsstrands': 1,
      'bscolor': cloth,
    });
    for (final (i, item) in chart.palette.indexed) {
      final color = _hex(item.color);
      final threads = item.threads;
      final names = threads.map((thread) => thread.name);
      final strands = threads.map((thread) => thread.strands).nonNulls;
      tag('palette_item', {
        'index': i + 1,
        'number': item.code,
        'name': names.every((name) => name.isEmpty) ? '' : names.join(' + '),
        'color': color,
        'printcolor': color,
        'blendcolor': 'nil',
        'comments': '',
        // Of a blend, all strands together.
        'strands': strands.isEmpty
            ? null
            : strands.fold<int>(0, (a, b) => a + b),
        'symbol': i + 1,
        'dashpattern': '',
        'bsstrands': item.lineStrands ?? 1,
        'bscolor': _hex(item.lineColor ?? item.color),
      }, end: threads.length < 2);
      if (threads.length < 2) continue;
      for (final thread in threads) {
        tag('blend', {
          'number': thread.fullCode,
          'name': thread.name,
          'strands': thread.strands,
        });
      }
      out.write('</palette_item>\n');
    }
  });

  section('fullstitches', () {
    for (final (cell, color) in chart.full.indexed) {
      if (color == 0) continue;
      tag('stitch', {
        'x': cell % chart.width,
        'y': cell ~/ chart.width,
        'palindex': color,
        'marked': marked(cell),
      });
    }
  });

  // These have no place among the part stitches.
  final corners = <(int cell, PartStitch stitch, int number)>[];
  section('partstitches', () {
    void part(
      int cell,
      int direction, {
      int left = 0,
      int right = 0,
      String? type,
      required int number,
    }) => tag('partstitch', {
      'x': cell % chart.width,
      'y': cell ~/ chart.width,
      'palindex1': left,
      'palindex2': right,
      'direction': direction,
      'objecttype': type,
      'marked': marked(number),
    });

    for (var i = 0; i < chart.parts.length;) {
      final cell = chart.partCells[i];
      final stitches = <(PartStitch, int)>[];
      for (; i < chart.parts.length && chart.partCells[i] == cell; i++) {
        stitches.add((chart.parts[i], chart.firstPart + i));
      }
      while (stitches.isNotEmpty) {
        final (stitch, number) = stitches.removeAt(0);
        switch (stitch.kind) {
          case PartKind.petite:
            corners.add((cell, stitch, number));
          case PartKind.half:
            part(
              cell,
              stitch.corners.contains(Corner.topRight) ? 3 : 4,
              left: stitch.color,
              number: number,
            );
          case PartKind.quarter || PartKind.threeQuarter:
            // Two that fill a square together go into one item, because other
            // programs may show only one item for each square. That needs the
            // same mark for both.
            final at = stitches.indexWhere((other) {
              final (next, nextNumber) = other;
              return next.kind != PartKind.half &&
                  next.kind != PartKind.petite &&
                  next.ownCorner == stitch.ownCorner!.opposite &&
                  (next.kind == PartKind.threeQuarter ||
                      stitch.kind == PartKind.threeQuarter) &&
                  isDone(nextNumber) == isDone(number);
            });
            final other = at < 0 ? null : stitches.removeAt(at).$1;
            if (other == null && stitch.kind == PartKind.quarter) {
              corners.add((cell, stitch, number));
              continue;
            }
            final corner = stitch.ownCorner!;
            // Split like a backslash (1), or like a slash (2).
            final direction = corner.isLeft == corner.isTop ? 2 : 1;
            final (left, right) = corner.isLeft
                ? (stitch, other)
                : (other, stitch);
            part(
              cell,
              direction,
              left: left?.color ?? 0,
              right: right?.color ?? 0,
              // As FlossCross says which of the two is only a quarter.
              type: right?.kind == PartKind.quarter
                  ? 'qf$direction'
                  : left?.kind == PartKind.quarter
                  ? 'qf${direction + 2}'
                  : null,
              number: number,
            );
        }
      }
    }
  });

  section('backstitches', () {
    void line(
      LineStitch line,
      (double, double) from,
      (double, double) to, {
      required bool isDone,
    }) => tag('backstitch', {
      'x1': _number(from.$1),
      'y1': _number(from.$2),
      'x2': _number(to.$1),
      'y2': _number(to.$2),
      'palindex': line.color,
      'objecttype': line.kind == LineKind.straight
          ? 'straightstitch'
          : 'backstitch',
      'sequence': 0,
      'marked': isDone ? 'true' : null,
    });

    var number = chart.firstPiece;
    for (final stitch in chart.lines) {
      final pieces = stitch.pieces;
      final done = [for (final _ in pieces) isDone(number++)];
      // A line that is only done in part becomes several.
      for (var start = 0; start < pieces.length;) {
        var end = start + 1;
        while (end < pieces.length && done[end] == done[start]) {
          end++;
        }
        line(
          stitch,
          pieces[start].from,
          pieces[end - 1].to,
          isDone: done[start],
        );
        start = end;
      }
    }
  });

  section('ornaments_inc_knots_and_beads', () {
    for (final (cell, stitch, number) in corners) {
      final corner = stitch.ownCorner!;
      tag('object', {
        'x1': _number(cell % chart.width + (corner.isLeft ? 0 : .5)),
        'y1': _number(cell ~/ chart.width + (corner.isTop ? 0 : .5)),
        'palindex': stitch.color,
        'objecttype': 'quarter',
        'petit': stitch.kind == PartKind.petite ? 'true' : null,
        'marked': marked(number),
      });
    }
    for (final (i, item) in chart.ornaments.indexed) {
      final size = item.millimetres;
      tag('object', {
        'x1': _number(item.x),
        'y1': _number(item.y),
        'palindex': item.color,
        'objecttype':
            // Only whole sizes have a name in the format.
            size == null || size != size.roundToDouble()
            ? item.kind.name
            : '${item.kind.name}${size.round()}mm',
        'marked': marked(chart.firstOrnament + i),
      });
    }
  });
  out.write('</chart>\n');
  return utf8.encode(out.toString());
}

/// Tells Labra's own files apart. In these, two colours in a square without
/// any other word are two three-quarter stitches for sure.
const oxsSoftware = 'Labra';

String _hex(int color) => color.toRadixString(16).padLeft(6, '0').toUpperCase();

/// Without `.0`, since some programs expect whole numbers.
String _number(double value) => value == value.roundToDouble()
    ? '${value.round()}'
    : '${double.parse(value.toStringAsFixed(4))}';

String _escape(String text) => text
    // XML can't have these at all.
    .replaceAll(RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f\ufffe\uffff]'), '')
    .replaceAllMapped(
      RegExp(r'[&<>"\t\r\n]'),
      (match) => switch (match[0]!) {
        '&' => '&amp;',
        '<' => '&lt;',
        '>' => '&gt;',
        '"' => '&quot;',
        final space => '&#${space.codeUnitAt(0)};',
      },
    );
