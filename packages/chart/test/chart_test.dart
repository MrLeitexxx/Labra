import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:test/test.dart';

const _palette = [
  ChartColor(
    color: 0x000000,
    threads: [Thread(brand: 'DMC', code: '310')],
  ),
  ChartColor(
    color: 0xff0000,
    threads: [Thread(brand: 'DMC', code: '321')],
  ),
];

Chart _chart({
  List<int> full = const [1, 0, 2, 1, 1, 0],
  Map<int, List<PartStitch>> parts = const {},
  List<LineStitch> lines = const [],
  List<Ornament> ornaments = const [],
}) => Chart(
  width: 3,
  height: 2,
  palette: _palette,
  full: Uint16List.fromList(full),
  parts: parts,
  lines: lines,
  ornaments: ornaments,
);

List<String> _pieces(double x1, double y1, double x2, double y2) => [
  for (final piece in LineStitch(x1, y1, x2, y2, 1).pieces) '$piece',
];

void main() {
  final now = DateTime.utc(2026, 12, 26, 10);

  group('two three-quarter stitches in one square', () {
    final chart = _chart(
      parts: {
        5: const [
          PartStitch.threeQuarter(bare: Corner.bottomRight, color: 1),
          PartStitch.threeQuarter(bare: Corner.topLeft, color: 2),
        ],
        1: const [PartStitch.half(slash: true, color: 2)],
      },
    );
    final [first, second] = chart.stitchesIn(5);

    test('keep their own colour and corner', () {
      expect(chart.colorOf(first), 1);
      expect(chart.colorOf(second), 2);
      final [a, b] = chart.parts.sublist(1);
      expect(a.corners.intersection(b.corners), hasLength(2));
      expect(a.ownCorner, Corner.topLeft);
      expect(b.ownCorner, Corner.bottomRight);
    });

    test('are marked and counted separately', () {
      final marks = Marks(chart)..put([second], Mark.done, when: now);
      expect(marks.isDone(first), isFalse);
      expect(marks.isDone(second), isTrue);
      final [black, red] = chart.count(marks);
      expect((black.all.parts, black.done.parts), (1, 0));
      expect((red.all.parts, red.done.parts), (2, 1));
      expect((black.all.full, red.all.full), (3, 1));
    });
  });

  test('a square can have a full stitch with a part stitch on top', () {
    final chart = _chart(
      parts: {
        0: const [PartStitch.quarter(Corner.topLeft, 2)],
      },
    );
    expect(chart.stitchesIn(0).map(chart.colorOf), [1, 2]);
    expect(chart.stitchesIn(1), isEmpty);
    expect(chart.stitchesIn(2), [2]);
  });

  group('a line is divided', () {
    test('at each square along the grid', () {
      expect(_pieces(0, 1, 3, 1), [
        '(0.0, 1.0) - (1.0, 1.0)',
        '(1.0, 1.0) - (2.0, 1.0)',
        '(2.0, 1.0) - (3.0, 1.0)',
      ]);
      expect(_pieces(0.5, 0, 0.5, 2), hasLength(2));
    });

    test('where it crosses a corner', () {
      expect(_pieces(0, 0, 2, 1), hasLength(1));
      expect(_pieces(4, 2, 0, 0), [
        '(4.0, 2.0) - (2.0, 1.0)',
        '(2.0, 1.0) - (0.0, 0.0)',
      ]);
    });

    test('also if it starts inside a square', () {
      expect(_pieces(2.5, 0, 0, 0), [
        '(2.5, 0.0) - (2.0, 0.0)',
        '(2.0, 0.0) - (1.0, 0.0)',
        '(1.0, 0.0) - (0.0, 0.0)',
      ]);
      expect(_pieces(0.5, 0.5, 2, 2), hasLength(2));
      expect(_pieces(0.5, 0, 2, 1), hasLength(1));
    });

    test('into steps that add up to its length', () {
      for (final line in const [
        LineStitch(0, 0, 9, 6, 1),
        LineStitch(7.5, 2, 1, 2, 1),
        LineStitch(3.2, 0, 0, 7.7, 1),
      ]) {
        final sum = line.pieces.fold(0.0, (sum, piece) => sum + piece.length);
        expect(sum, closeTo(line.length, 1e-9));
        expect(line.pieces.first.from, (line.x1, line.y1));
        expect(line.pieces.last.to, (line.x2, line.y2));
      }
    });

    test('unless it is one long stitch', () {
      const line = LineStitch(0, 0, 3, 0, 1, kind: LineKind.straight);
      expect(line.pieces, hasLength(1));
    });
  });

  test('part of a line can be done', () {
    final chart = _chart(lines: const [LineStitch(0, 0, 3, 0, 2)]);
    final marks = Marks(chart)..put([chart.firstPiece], Mark.done, when: now);
    final red = chart.count(marks)[1];
    expect((red.all.length, red.done.length), (3, 1));
  });

  test('numbers cover every kind of stitch', () {
    final chart = _chart(
      parts: {
        1: const [PartStitch.petite(Corner.topRight, 1)],
      },
      lines: const [LineStitch(0, 0, 2, 0, 2)],
      ornaments: const [
        Ornament(OrnamentKind.knot, 1.5, 1, 1),
        Ornament(OrnamentKind.button, 0.5, 1, 2),
      ],
    );
    expect(chart.numberCount, 6 + 1 + 2 + 2);
    expect((chart.hasKnots, chart.hasBeads), (true, true));
    expect(
      [for (var i = 5; i < chart.numberCount; i++) chart.kindOf(i)],
      [
        StitchKind.full,
        StitchKind.part,
        StitchKind.line,
        StitchKind.line,
        StitchKind.knot,
        StitchKind.bead,
      ],
    );
    expect(
      [for (var i = 0; i < chart.numberCount; i++) chart.colorOf(i)],
      [1, 0, 2, 1, 1, 0, 1, 2, 2, 1, 2],
    );
  });

  group('marks', () {
    test('change only what is different, and never bare squares', () {
      final marks = Marks(_chart());
      expect(marks.put([0, 1, 2], Mark.done, when: now), [0, 2]);
      final later = now.add(const Duration(days: 1));
      expect(marks.put([0, 3], Mark.done, when: later), [3]);
      expect(marks.changedAt(0), now);
      expect(marks.changedAt(3), later);
      expect(marks.put([0], Mark.left, when: later), [0]);
      expect(marks.isDone(0), isFalse);
      expect(marks.changedAt(0), later);
    });

    test('from another program have no date', () {
      final marks = Marks(_chart())..put([0], Mark.done);
      expect(marks.isDone(0), isTrue);
      expect(marks.changedAt(0), isNull);
    });

    test('survive being written and read', () {
      final chart = _chart(lines: const [LineStitch(0, 0, 3, 0, 2)]);
      final marks = Marks(chart)
        ..put([0, 2, 7], Mark.done, when: now)
        ..put([2], Mark.left, when: now.add(const Duration(hours: 1)))
        ..put([4], Mark.done);
      final copy = Marks.fromRuns(chart, marks.toRuns());
      for (var i = 0; i < chart.numberCount; i++) {
        expect(copy.isDone(i), marks.isDone(i), reason: '$i');
        expect(copy.changedAt(i), marks.changedAt(i), reason: '$i');
      }
    });

    test('of another chart are refused', () {
      final chart = _chart();
      for (final runs in [
        [
          [7, 0, 5],
        ],
        [
          [2, 1, 5],
        ],
        [
          [1, 7, 5],
        ],
        [
          [0, 1, 5],
        ],
        [
          [1, 1, -5],
        ],
        ['x'],
      ]) {
        expect(() => Marks.fromRuns(chart, runs), throwsFormatException);
      }
    });
  });

  test('a chart that makes no sense is refused', () {
    final bad = <Chart Function()>[
      () => _chart(full: [1]),
      () => _chart(full: [1, 0, 3, 1, 1, 0]),
      () => _chart(
        parts: {
          6: const [PartStitch.quarter(Corner.topLeft, 1)],
        },
      ),
      () => _chart(
        parts: {
          0: const [PartStitch.quarter(Corner.topLeft, 3)],
        },
      ),
      () => _chart(lines: const [LineStitch(0, 0, 4, 0, 1)]),
      () => _chart(lines: const [LineStitch(1, 1, 1, 1, 1)]),
      () => _chart(lines: const [LineStitch(0, 0, double.nan, 0, 1)]),
      () => _chart(ornaments: const [Ornament(OrnamentKind.bead, 1, 1, 0)]),
      () => Chart(
        width: 1 << 20,
        height: 1 << 20,
        palette: const [],
        full: Uint16List(0),
      ),
    ];
    for (final make in bad) {
      expect(make, throwsFormatException);
    }
  });
}
