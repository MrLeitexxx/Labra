@TestOn('vm')
library;

import 'dart:typed_data';

import 'package:chart/chart.dart' hide Area;
import 'package:chart_files/chart_files.dart';
import 'package:chart_pdf/chart_pdf.dart';
import 'package:test/test.dart';

import 'pdf_maker.dart';

List<PdfDraft> _read(PdfMaker maker) {
  final file = PdfFile(maker.build());
  try {
    return readDrafts(file);
  } finally {
    file.close();
  }
}

/// The code of the thread in each square, or nothing.
String _codeAt(Chart chart, int x, int y) {
  final color = chart.full[y * chart.width + x];
  return color == 0 ? '' : chart.palette[color - 1].threads.single.code;
}

void _expectSquares(Chart chart, int width, int height) {
  expect((chart.width, chart.height), (width, height));
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final thread = threadAt(x, y);
      expect(
        _codeAt(chart, x, y),
        thread == 0 ? '' : threads[thread - 1].code,
        reason: 'square $x, $y',
      );
    }
  }
}

int _count(int width, int height, int thread) => [
  for (var y = 0; y < height; y++)
    for (var x = 0; x < width; x++)
      if (threadAt(x, y) == thread) thread,
].length;

/// Which points of a grid are in the outline [path], such as “M1 1L5 1L3 4Z”.
Set<(int, int)> _pointsIn(String path) {
  final outlines = [
    for (final part in path.split('Z'))
      if (part.isNotEmpty)
        [
          for (final point in part.substring(1).split('L'))
            [for (final value in point.split(' ')) double.parse(value)],
        ],
  ];
  bool isIn(double x, double y) {
    var result = false;
    for (final outline in outlines) {
      for (final (i, [x1, y1]) in outline.indexed) {
        final [x2, y2] = outline[(i + 1) % outline.length];
        if ((y1 > y) != (y2 > y) && x < x1 + (y - y1) / (y2 - y1) * (x2 - x1)) {
          result = !result;
        }
      }
    }
    return result;
  }

  return {
    for (var y = 0; y < 50; y++)
      for (var x = 0; x < 50; x++)
        if (isIn(x / 5 + .1, y / 5 + .1)) (x, y),
  };
}

void main() {
  test('symbols and their thread list', () {
    final maker = PdfMaker()
      ..page()
      ..chart(columns: 40, rows: 50)
      ..page()
      ..list();
    final draft = _read(maker).single;
    expect(draft.isComplete, isTrue);
    expect(draft.unusedThreads, isEmpty);
    expect(draft.symbols.where((s) => s.isGuess), isEmpty);
    final OpenedChart(:chart, :problems) = draft.build();
    expect(problems, isEmpty);
    _expectSquares(chart, 40, 50);
    final red = chart.palette.firstWhere((c) => c.threads.single.code == '321');
    expect(red.threads.single.name, 'Red');
    expect(red.symbol, isNotNull);
    // The list doesn't show colours, so they come from Labra's own.
    expect(red.color, ThreadBrand.dmc.find('321')!.color);
  });

  test('coloured squares and a list with the colours', () {
    final maker = PdfMaker()
      ..page()
      ..chart(columns: 40, rows: 50, look: PdfLook.colors)
      ..page()
      ..list(look: PdfLook.colors);
    _expectSquares(_read(maker).single.build().chart, 40, 50);
  });

  test('pages with some of the same rows and columns are one chart', () {
    final maker = PdfMaker();
    for (final (row, rows) in [(0, 50), (47, 33)]) {
      for (final (column, columns) in [(0, 40), (37, 40), (74, 6)]) {
        maker
          ..page()
          ..chart(column: column, row: row, columns: columns, rows: rows);
      }
    }
    maker
      ..page()
      ..list();
    final draft = _read(maker).single;
    expect(draft.places, hasLength(6));
    _expectSquares(draft.build().chart, 80, 80);
  });

  test('numbers in a text are not those of the columns', () {
    final maker = PdfMaker();
    for (final (i, (column, columns)) in [(0, 60), (60, 10)].indexed) {
      maker
        ..page()
        ..chart(column: column, columns: columns, rows: 60, pitch: 7)
        ..text(60, 30, 'Flowers 70')
        ..text(60, 74, 'Page ${i + 1} of 10', size: 7);
    }
    maker
      ..page()
      ..list();
    final draft = _read(maker).single;
    expect(draft.places, hasLength(2));
    _expectSquares(draft.build().chart, 70, 60);
  });

  test('the printed counts are there to compare', () {
    final counts = {
      for (var i = 0; i < 3; i++) threads[i].code: _count(40, 50, i + 1),
    };
    final maker = PdfMaker()
      ..page()
      ..chart(columns: 40, rows: 50)
      ..page()
      ..list(counts: counts);
    final draft = _read(maker).single;
    for (final symbol in draft.symbols) {
      expect(symbol.thread!.printed, symbol.count);
    }
  });

  test('says which threads it did not find, and which symbols are open', () {
    int at(int x, int y) => threadAt(x, y) == 3 ? 0 : threadAt(x, y);
    final missing = _read(
      PdfMaker()
        ..page()
        ..chart(columns: 40, rows: 50, at: at)
        ..page()
        ..list(),
    ).single;
    expect(missing.unusedThreads.single.key, 'DMC 702');

    final open = _read(
      PdfMaker()
        ..page()
        ..chart(columns: 40, rows: 50)
        ..page()
        ..list(own: threads.take(2).toList()),
    ).single;
    expect(open.isComplete, isFalse);
    final symbol = open.symbols.singleWhere((s) => s.thread == null);
    expect(symbol.count, _count(40, 50, 3));

    // The user can say it.
    symbol.thread = DraftThread(
      threads: const [Thread(brand: 'DMC', code: '702', name: 'Kelly Green')],
      color: 0x47a72f,
    );
    expect(open.isComplete, isTrue);
    _expectSquares(open.build().chart, 40, 50);

    // Or that it isn't a stitch.
    symbol.use = SymbolUse.nothing;
    final chart = open.build().chart;
    expect(chart.palette, hasLength(2));
    expect(
      chart.full.where((s) => s > 0),
      hasLength(_count(40, 50, 1) + _count(40, 50, 2)),
    );
  });

  test('backstitch with its own thread', () {
    final maker = PdfMaker()..page();
    final (left, top) = maker.chart(columns: 40, rows: 50);
    void stitch(int x1, int y1, int x2, int y2) => maker.line(
      left + x1 * 9,
      top + y1 * 9,
      left + x2 * 9,
      top + y2 * 9,
      width: 1.6,
      color: 0x1010c0,
    );
    stitch(3, 4, 4, 4);
    stitch(4, 4, 5, 5);
    stitch(5, 5, 5, 9);
    maker
      ..page()
      ..list()
      ..text(60, 300, 'Backstitch')
      ..line(62, 317, 90, 317, width: 1.6, color: 0x1010c0)
      ..text(110, 320, '820')
      ..text(160, 320, 'Royal Blue');
    final chart = _read(maker).single.build().chart;
    _expectSquares(chart, 40, 50);
    expect({
      for (final p in chart.pieces)
        (p.from, p.to, chart.palette[p.line.color - 1].code),
    }, hasLength(6));
    expect(
      {for (final l in chart.lines) chart.palette[l.color - 1].code},
      {'DMC 820'},
    );
  });

  test('a long stitch from one page to the next', () {
    final maker = PdfMaker();
    for (final column in [0, 40]) {
      maker.page();
      final (left, top) = maker.chart(column: column, columns: 40, rows: 50);
      void stitch(int x1, int y1, int x2, int y2) => maker.line(
        left + (x1 - column) * 9,
        top + y1 * 9,
        left + (x2 - column) * 9,
        top + y2 * 9,
        width: 1.6,
        color: 0x1010c0,
      );
      stitch(39, 4, 41, 5);
      stitch(37, 9, 44, 12);
      // Only on the first page, so it could be an arrow.
      if (column == 0) stitch(38, 20, 43, 22);
    }
    maker
      ..page()
      ..list();
    final chart = _read(maker).single.build().chart;
    _expectSquares(chart, 80, 50);
    expect(
      {for (final l in chart.lines) (l.x1, l.y1, l.x2, l.y2)},
      {(39.0, 4.0, 41.0, 5.0), (37.0, 9.0, 44.0, 12.0)},
    );
  });

  test('a page with only backstitch belongs to the chart too', () {
    final maker = PdfMaker();
    int at(int x, int y) => x >= 40 && x < 80 ? 0 : threadAt(x, y);
    for (final column in [0, 40, 80]) {
      maker.page();
      final (left, top) = maker.chart(
        column: column,
        columns: 40,
        rows: 50,
        at: at,
      );
      if (column != 40) continue;
      maker.line(
        left + 3 * 9,
        top + 4 * 9,
        left + 4 * 9,
        top + 5 * 9,
        width: 1.6,
        color: 0x1010c0,
      );
    }
    maker
      ..page()
      ..list();
    final draft = _read(maker).single;
    expect(draft.places, hasLength(3));
    final chart = draft.build().chart;
    expect((chart.width, chart.height), (120, 50));
    final line = chart.lines.single;
    expect((line.x1, line.y1, line.x2, line.y2), (43, 4, 44, 5));
  });

  test('a coloured edge in each square is not backstitch', () {
    final maker = PdfMaker()..page();
    final (left, top) = maker.chart(columns: 40, rows: 50);
    for (final (i, thread) in threads.indexed) {
      maker.frames([
        for (var y = 0; y < 50; y++)
          for (var x = 0; x < 40; x++)
            if (threadAt(x, y) == i + 1)
              (left + x * 9 + .7, top + y * 9 + .7, 7.6),
      ], thread.color);
    }
    maker
      ..page()
      ..list();
    final chart = _read(maker).single.build().chart;
    _expectSquares(chart, 40, 50);
    expect(chart.lines, isEmpty);
  });

  test('backstitch through a symbol is not drawn as a part of it', () {
    Map<int, String?> pathsOf({required bool withLines}) {
      final maker = PdfMaker()..page();
      final (left, top) = maker.chart(columns: 40, rows: 50);
      if (withLines) {
        for (var y = 0; y < 50; y++) {
          for (var x = y % 4; x < 40; x += 4) {
            maker.line(
              left + x * 9,
              top + y * 9,
              left + (x + 1) * 9,
              top + (y + 1) * 9,
              width: 1.6,
            );
          }
        }
      }
      // Without a list, there are only the squares of the chart to go by.
      return {for (final s in _read(maker).single.symbols) s.count: s.path};
    }

    final clean = pathsOf(withLines: false);
    expect(clean, hasLength(3));
    final crossed = pathsOf(withLines: true);
    expect(crossed.keys.toSet(), clean.keys.toSet());
    clean.forEach((count, path) {
      final points = _pointsIn(path!), others = _pointsIn(crossed[count]!);
      final different =
          points.difference(others).length + others.difference(points).length;
      expect(different, lessThan(points.length * .04), reason: '$count');
    });
  });

  test('a small symbol in a corner is a part stitch', () {
    int at(int x, int y) => x == 5 && y == 5 ? 0 : threadAt(x, y);
    PdfDraft read() {
      final maker = PdfMaker()..page();
      final (left, top) = maker.chart(columns: 40, rows: 50, pitch: 12, at: at);
      maker
        ..symbol(left + 5.25 * 12, top + 5.25 * 12, 's', size: 4)
        ..symbol(left + 5.75 * 12, top + 5.75 * 12, 'u', size: 4)
        ..page()
        ..list();
      return _read(maker).single;
    }

    final draft = read();
    expect(draft.singleCorners, 2);
    final opened = draft.build();
    expect(opened.problems.single.kind, ProblemKind.unclearPart);
    List<PartStitch> partsOf(Chart chart) => chart.parts;
    expect(
      {for (final p in partsOf(opened.chart)) p.kind},
      {PartKind.threeQuarter},
    );
    // Two of them are two stitches, each with its own thread.
    expect(partsOf(opened.chart), hasLength(2));
    draft.cornerMeaning = CornerMeaning.quarter;
    expect(
      {for (final p in partsOf(draft.build().chart)) p.kind},
      {PartKind.quarter},
    );
  });

  test('a PDF without a chart has none', () {
    final maker = PdfMaker()
      ..page()
      ..text(60, 80, 'Read this first: 310 is black.')
      ..list(y: 200);
    expect(_read(maker), isEmpty);
  });

  group('a picture of a chart', () {
    const pitch = 10;
    PdfMaker maker() => PdfMaker()
      ..page()
      ..picture(50, 60, 420, 525, 40 * pitch + 20, 50 * pitch + 25, (x, y) {
        // Some white around it.
        x -= 10;
        y -= 12;
        if (x < 0 || y < 0 || x > 40 * pitch || y > 50 * pitch) return 0xffffff;
        if (x % pitch == 0 || y % pitch == 0) return 0x999999;
        final thread = threadAt(x ~/ pitch, y ~/ pitch);
        // Never exactly the same, as in a photo.
        final noise = (x * 7 + y * 13) % 5 * 0x010101;
        return thread == 0
            ? 0xffffff - noise
            : (threads[thread - 1].color | noise);
      });

    test('is not found, but can be shown', () {
      final file = PdfFile(maker().build());
      addTearDown(file.close);
      expect(readDrafts(file), isEmpty);
      // About as exact as a finger.
      final place = measurePlace(file, 0, 63, 70, 457, 575)!;
      expect((place.columns, place.rows), (40, 50));
      final draft = readShownDraft(file, [place])!;
      expect(draft.symbols, hasLength(3));
      expect(draft.isComplete, isFalse);
      for (final symbol in draft.symbols) {
        final color = ThreadBrand.dmc.find(
          threads
              .firstWhere(
                (t) =>
                    (t.color >> 16) - (symbol.color >> 16) < 9 &&
                    (t.color >> 16) - (symbol.color >> 16) > -9,
              )
              .code,
        )!;
        symbol.thread = DraftThread(
          threads: [Thread(brand: 'DMC', code: color.code, name: color.name)],
          color: color.color,
        );
      }
      _expectSquares(draft.build().chart, 40, 50);
    });

    test('its squares are counted from any corners near it', () {
      // Fine lines, and wide ones.
      for (final size in const [10, 30]) {
        final file = PdfFile(
          (PdfMaker()
                ..page()
                ..picture(100, 100, 400, 500, 40 * size, 50 * size, (x, y) {
                  if (x % size < size / 10 || y % size < size / 10) {
                    return 0x999999;
                  }
                  final thread = threadAt(x ~/ size, y ~/ size);
                  return thread == 0 ? 0xffffff : threads[thread - 1].color;
                }))
              .build(),
        );
        for (final (l, t, r, b) in const [
          (102.0, 98.0, 497.0, 603.0),
          (100.0, 100.0, 500.0, 600.0),
          (103.0, 97.0, 502.0, 597.0),
          (96.0, 104.0, 504.0, 603.0),
        ]) {
          final place = measurePlace(file, 0, l, t, r, b)!;
          expect((place.columns, place.rows), (40, 50), reason: '$size $l $t');
          expect(place.left, closeTo(100, 1.5));
          expect(place.bottom, closeTo(600, 1.5));
        }
        file.close();
      }
    });

    test('the same thread twice becomes one', () {
      final file = PdfFile(maker().build());
      addTearDown(file.close);
      final draft = readShownDraft(file, [
        const ChartPlace(
          page: 0,
          left: 60,
          top: 72,
          right: 460,
          bottom: 572,
          columns: 40,
          rows: 50,
        ),
      ])!;
      final black = DraftThread(
        threads: const [Thread(brand: 'DMC', code: '310')],
        color: 0,
      );
      for (final symbol in draft.symbols) {
        symbol.thread = black;
      }
      expect(draft.build().chart.palette, hasLength(1));
    });
  });

  test('a chart that is shown in another place on two pages', () {
    final maker = PdfMaker()
      ..page()
      ..chart(columns: 40, rows: 50)
      ..page()
      ..chart(column: 40, columns: 20, rows: 50)
      ..page()
      ..list();
    final file = PdfFile(maker.build());
    addTearDown(file.close);
    final places = [
      for (final (page, columns) in [(0, 40), (1, 20)])
        measurePlace(
          file,
          page,
          63,
          78,
          60 + columns * 9 - 2,
          533,
        )!.copyWith(column: page * 40),
    ];
    _expectSquares(readShownDraft(file, places)!.build().chart, 60, 50);
  });

  test('a size that is too large is refused', () {
    final file = PdfFile(
      (PdfMaker()
            ..page()
            ..chart(columns: 40, rows: 50))
          .build(),
    );
    addTearDown(file.close);
    final place = measurePlace(file, 0, 60, 80, 420, 530)!;
    expect(
      () => readShownDraft(file, [place, place.copyWith(column: 1 << 20)]),
      throwsFormatException,
    );
  });

  test('damaged PDFs give a clear error or a chart, nothing else', () {
    final good =
        (PdfMaker()
              ..page()
              ..chart(columns: 20, rows: 20)
              ..page()
              ..list())
            .build();
    void tryIt(Uint8List bytes) {
      PdfFile? file;
      try {
        file = PdfFile(bytes);
        for (final draft in readDrafts(file)) {
          draft.build();
        }
      } on FormatException {
        // Fine.
      } finally {
        file?.close();
      }
    }

    tryIt(Uint8List(0));
    tryIt(Uint8List.fromList('%PDF-1.4'.codeUnits));
    for (var i = 1; i < 30; i++) {
      tryIt(Uint8List.sublistView(good, 0, good.length * i ~/ 30));
      final changed = Uint8List.fromList(good);
      for (var j = 0; j < 8; j++) {
        changed[(i * 7919 + j * 104729) % good.length] ^= 1 << (j % 8);
      }
      tryIt(changed);
    }
  });
}
