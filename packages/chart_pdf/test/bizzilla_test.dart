@TestOn('vm')
library;

import 'dart:io';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:chart_pdf/chart_pdf.dart';
import 'package:test/test.dart';

/// The same patterns as a project and as a PDF, so everything that the PDF
/// reader finds can be compared. They were made with Bizzilla 1.5 for this test.
Chart _project(String name) =>
    openCharts(File('test/bizzilla/$name.bizzilla').readAsBytesSync())
        // The first is the finished pattern.
        .first
        .chart;

PdfDraft _pdf(String name) {
  final file = PdfFile(File('test/bizzilla/$name.pdf').readAsBytesSync());
  try {
    return readDrafts(file).single;
  } finally {
    file.close();
  }
}

/// The threads of a colour. Bizzilla prints the nearest one for a colour without
/// any.
String _threads(Chart chart, int color, Set<int> without) =>
    without.contains(chart.palette[color - 1].color)
    ? 'other'
    : ([
        for (final t in chart.palette[color - 1].threads) t.fullCode,
      ]..sort()).join('+');

/// Everything on [chart] that others can have too.
Map<String, Set<String>> _all(Chart chart, {Set<int> without = const {}}) {
  String code(int color) => _threads(chart, color, without);
  String at((double, double) p) =>
      '${p.$1.toStringAsFixed(1)} ${p.$2.toStringAsFixed(1)}';
  return {
    'squares': {
      for (final (i, color) in chart.full.indexed)
        if (color > 0) '$i ${code(color)}',
    },
    'parts': {
      for (final (i, cell) in chart.partCells.indexed)
        '$cell ${chart.parts[i].kind.name} '
            '${([for (final c in chart.parts[i].corners) c.name]..sort())} '
            '${code(chart.parts[i].color)}',
    },
    'lines': {
      for (final piece in chart.pieces)
        '${([at(piece.from), at(piece.to)]..sort())} ${code(piece.line.color)}',
    },
    'knots and beads': {
      for (final o in chart.ornaments)
        '${o.kind.name} ${o.millimetres} ${at((o.x, o.y))} ${code(o.color)}',
    },
  };
}

void _expectSame(
  Chart chart,
  Chart project, {
  Set<String> but = const {},
  Set<int> without = const {},
}) {
  expect((chart.width, chart.height), (project.width, project.height));
  final expected = _all(project, without: without);
  _all(chart, without: without).forEach((what, found) {
    if (but.contains(what)) return;
    expect(found.difference(expected[what]!), isEmpty, reason: 'only here');
    expect(expected[what]!.difference(found), isEmpty, reason: 'not here');
  });
}

/// A ¾ and a ¼ stitch in one square look like two ¾ stitches in these PDFs.
void _expectSplit(Chart chart, Chart project, {Set<int> without = const {}}) {
  final small = <int>{};
  for (final (i, cell) in project.partCells.indexed) {
    if (project.parts[i].kind != PartKind.quarter) continue;
    final hasLarge = project.partCells.indexed.any(
      (e) => e.$2 == cell && project.parts[e.$1].kind == PartKind.threeQuarter,
    );
    if (hasLarge) small.add(cell);
  }
  final expected = <String>{}, found = <String>{};
  for (final (of, into) in [(project, expected), (chart, found)]) {
    for (final (i, cell) in of.partCells.indexed) {
      final PartStitch(:kind, :corners, :color) = of.parts[i];
      final own = corners.toSet();
      final code = _threads(of, color, without);
      // The corner that the triangle is in.
      final at = switch (kind) {
        PartKind.threeQuarter => Corner.values.firstWhere(
          (c) => !own.contains(c.opposite),
        ),
        _ => own.first,
      };
      into.add(
        small.contains(cell)
            ? '$cell ${at.name} $code'
            : '$cell ${kind.name} ${([for (final c in own) c.name]..sort())} '
                  '$code',
      );
    }
  }
  expect(found, expected);
  // And the user is told about each of them.
  expect(small, isNotEmpty);
  expect(small.difference(chart.unclear), isEmpty);
}

void main() {
  // With the symbols alone, with coloured edges, and in Italian.
  for (final name in ['kinds', 'kinds-border', 'kinds-it']) {
    test('every kind of stitch: $name', () {
      final project = _project('kinds');
      final draft = _pdf(name);
      final opened = draft.build();
      final without = {
        for (final color in project.palette)
          if (color.threads.isEmpty) color.color,
      };
      expect(draft.isComplete, isTrue);
      expect(draft.unusedThreads, isEmpty);
      expect(draft.symbols.where((s) => s.isGuess), isEmpty);
      final chart = opened.chart;
      // The PDF has the name of the nearest thread instead.
      final nearest = <int>{
        for (final (i, color) in project.full.indexed)
          if (color > 0 && project.palette[color - 1].threads.isEmpty)
            chart.palette[chart.full[i] - 1].color,
      };
      _expectSame(
        chart,
        project,
        but: {'parts'},
        without: {...without, ...nearest},
      );
      _expectSplit(chart, project, without: {...without, ...nearest});
      expect(opened.problems.single.kind, ProblemKind.unclearPart);
      expect(opened.problems.single.count, draft.splitCells.length);
    });
  }

  test('the same pattern as OXS', () {
    final file = File('test/bizzilla/kinds.oxs').readAsBytesSync();
    final opened = openCharts(file).single;
    final project = _project('kinds');
    _expectSame(opened.chart, project);
    expect(opened.problems, isEmpty);
    expect(opened.chart.author, project.author);
    expect(opened.chart.copyright, project.copyright);
  });

  // The last page of the wide one has only ten columns, and one of those with
  // large squares has only backstitch and knots.
  for (final name in [
    'motifs',
    'motifs-border',
    'motifs-wide',
    'motifs-large',
  ]) {
    test('backstitch and knots on several pages: $name', () {
      final opened = _pdf(name).build();
      _expectSame(opened.chart, _project('motifs'));
      expect(opened.problems, isEmpty);
    });
  }

  test('a page with ten columns and a number in the title', () {
    final opened = _pdf('narrow').build();
    _expectSame(opened.chart, _project('narrow'));
    expect(opened.problems, isEmpty);
  });

  for (final name in ['beads-on-stitches', 'beads-on-corners']) {
    test('knots and beads: $name', () {
      final draft = _pdf(name);
      _expectSame(draft.build().chart, _project(name));
      expect(draft.symbols.where((s) => s.isGuess), isEmpty);
      expect(draft.build().problems, isEmpty);
    });
  }

  for (final name in ['photo', 'madeira']) {
    test('many threads and blends: $name', () {
      final project = _project(name);
      final draft = _pdf(name);
      final chart = draft.build().chart;
      _expectSame(chart, project, but: {'parts'});
      _expectSplit(chart, project);
      expect(draft.symbols.where((s) => s.isGuess), isEmpty);
      // The printed counts of blends are there too.
      expect([
        for (final s in draft.symbols)
          if (s.thread!.printed == null) s.thread!.key,
      ], isEmpty);
    });
  }
}
