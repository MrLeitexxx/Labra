import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:test/test.dart';

const crosses = {StitchKind.full, StitchKind.part};
const all = {...StitchKind.values};

/// 10 by 10 squares of colour 1, except for a diagonal of colour 2. The square
/// at 5, 0 has two three-quarter stitches instead.
Chart chart({List<LineStitch> lines = const []}) {
  final full = Uint16List(100)..fillRange(0, 100, 1);
  for (var i = 0; i < 10; i++) {
    full[i * 10 + i] = 2;
  }
  full[5] = 0;
  return Chart(
    width: 10,
    height: 10,
    palette: const [
      ChartColor(color: 0),
      ChartColor(color: 1),
      ChartColor(color: 2),
    ],
    full: full,
    parts: const {
      5: [
        PartStitch.threeQuarter(bare: Corner.bottomRight, color: 1),
        PartStitch.threeQuarter(bare: Corner.topLeft, color: 3),
      ],
    },
    lines: lines,
    ornaments: const [Ornament(OrnamentKind.knot, 8.5, 0.5, 3)],
  );
}

void main() {
  group('a tap', () {
    test('on one side of a square means that part stitch', () {
      final c = chart();
      final [first, second] = c.stitchesIn(5);
      expect(c.stitchesAt(5.2, 0.2, doubt: 0.3), [first]);
      expect(c.stitchesAt(5.8, 0.8, doubt: 0.3), [second]);
      // In between, it could be either.
      expect(
        c.stitchesAt(5.5, 0.45, doubt: 0.3),
        unorderedEquals([first, second]),
      );
      expect(c.stitchesAt(5.2, 0.2, doubt: 0.6), [first, second]);
    });

    test('only means the highlighted colour', () {
      final c = chart();
      final [first, second] = c.stitchesIn(5);
      expect(c.stitchesAt(5.2, 0.2, colors: {3}, doubt: 9), [second]);
      expect(c.stitchesAt(5.8, 0.8, colors: {1}, doubt: 9), [first]);
      expect(c.stitchesAt(5.8, 0.8, colors: {2}, doubt: 9), isEmpty);
    });

    test('outside the chart means nothing', () {
      expect(chart().stitchesAt(-1, 3), isEmpty);
      expect(chart().stitchesAt(3, 10), isEmpty);
    });
  });

  group('a drag over crosses', () {
    List<int> drag(
      List<(double, double)> path, {
      Set<int>? colors,
      Set<StitchKind> kinds = crosses,
      bool withBare = false,
      Chart? on,
    }) {
      final (x, y) = path.first;
      final brush = Brush(
        on ?? chart(),
        x: x,
        y: y,
        kinds: kinds,
        colors: colors,
        withBare: withBare,
      );
      return [
        for (final (x, y) in path) ...brush.moveTo(x, y), //
      ];
    }

    test('finds every square on the way, also if it is quick', () {
      expect(drag([(0.5, 2.5), (9.5, 2.5)]), [
        for (var x = 20; x < 30; x++) x, //
      ]);
      // Near the edge of the row it still means the row.
      expect(drag([(0.1, 2.95), (9.9, 2.95)]), hasLength(10));
    });

    test('from corner to corner leaves out the squares beside it', () {
      final diagonal = [for (var i = 0; i < 10; i++) i * 11];
      expect(drag([(0.5, 0.5), (9.5, 9.5)]), diagonal);
      expect(drag([(0.5, 0.65), (4.4, 4.6), (9.4, 9.5)]), diagonal);
    });

    test('finds the first square, wherever in it the finger comes down', () {
      expect(drag([(3.05, 3.95)]), [33]);
    });

    test('only finds the highlighted colour, and never the other part', () {
      final c = chart();
      final [first, second] = c.stitchesIn(5);
      expect(drag([(0.5, 0.5), (9.5, 0.5)], colors: {3}), [second]);
      expect(drag([(0.5, 0.5), (9.5, 0.5)], colors: {1}), contains(first));
      expect(
        drag([(0.5, 0.5), (9.5, 0.5)], colors: {1}),
        isNot(contains(second)),
      );
    });

    test('finds both parts if nothing is highlighted', () {
      expect(drag([(5.5, 0.5)]), chart().stitchesIn(5));
    });

    test('finds a square only once, and may leave the chart', () {
      expect(drag([(1.5, 5.5), (-3, 5.5), (1.5, 5.5)]), [51, 50]);
    });

    test('does not mark lines or knots on the way', () {
      final c = chart(lines: const [LineStitch(0, 0.5, 10, 0.5, 1)]);
      expect(
        drag([(0.5, 1.5), (9.5, 0.9)], kinds: all, on: c),
        everyElement(lessThan(c.firstPiece)),
      );
      // Unless it starts there.
      expect(drag([(8.5, 0.5), (8.5, 5.5)], kinds: all), [
        chart().firstOrnament,
      ]);
    });

    test('finds bare squares only if asked', () {
      final c = Chart(
        width: 3,
        height: 1,
        palette: const [ChartColor(color: 0)],
        full: Uint16List.fromList([1, 0, 0]),
      );
      const path = [(0.5, 0.5), (2.5, 0.5)];
      expect(drag(path, on: c), [0]);
      expect(drag(path, on: c, withBare: true), [0, 1, 2]);
    });
  });

  group('a drag along lines', () {
    // A frame around the squares 2 to 6, a line that crosses it, and a slanted
    // one.
    final c = chart(
      lines: const [
        LineStitch(2, 2, 7, 2, 1),
        LineStitch(7, 2, 7, 7, 1),
        LineStitch(4, 0, 4, 9, 2),
        LineStitch(0, 5, 3, 8, 3),
      ],
    );
    List<LinePiece> drag(List<(double, double)> path, {double reach = 0.4}) {
      final (x, y) = path.first;
      final brush = Brush(
        c,
        x: x,
        y: y,
        kinds: const {StitchKind.line},
        reach: reach,
      );
      return [
        for (final (x, y) in path)
          for (final number in brush.moveTo(x, y))
            c.pieces[number - c.firstPiece],
      ];
    }

    test('marks only the part that the finger followed', () {
      final pieces = drag([(3.1, 2.2), (4.5, 1.9), (5.9, 2.15)]);
      expect(
        [for (final piece in pieces) piece.from],
        [(3.0, 2.0), (4.0, 2.0), (5.0, 2.0)],
      );
      expect(pieces.every((piece) => piece.line == c.lines[0]), isTrue);
    });

    test('goes around a corner', () {
      final pieces = drag([(6.1, 2), (7, 2.1), (7, 3), (7.1, 4)]);
      expect(
        [for (final piece in pieces) piece.to],
        [(7.0, 2.0), (7.0, 3.0), (7.0, 4.0)],
      );
    });

    test('also finds slanted lines, and works backwards', () {
      expect(drag([(3, 8.1), (0, 5.1)]), hasLength(3));
    });

    test('a very short one finds nothing', () {
      expect(drag([(3.5, 2), (3.6, 2)]), isEmpty);
    });

    test('a tap means the whole line', () {
      final number = c.stitchAt(5.5, 2.1, kinds: const {StitchKind.line})!;
      final line = c.wholeLine(number);
      expect(line, hasLength(5));
      expect(line, contains(number));
      expect(line.map(c.colorOf).toSet(), {1});
    });

    test('lines are found wherever they are', () {
      for (final (i, piece) in c.pieces.indexed) {
        final (:x, :y) = c.middleOf(c.firstPiece + i);
        expect(c.piecesNear(x, y, 0.1), contains(i), reason: '$piece');
      }
      final long = Chart(
        width: 100,
        height: 100,
        palette: const [ChartColor(color: 0)],
        full: Uint16List(10000),
        lines: const [LineStitch(3, 1, 97, 88, 1, kind: LineKind.straight)],
      );
      for (var t = 0.0; t <= 1; t += 0.01) {
        final (x, y) = (3 + 94 * t, 1 + 87 * t);
        expect(long.stitchAt(x + 0.1, y - 0.1), long.firstPiece);
      }
    });
  });

  group('connected', () {
    test('crosses of the same colour, also by a corner', () {
      final c = chart();
      expect(
        c.connectedTo(11, (n) => c.colorOf(n) == 2),
        unorderedEquals([for (var i = 0; i < 10; i++) i * 11]),
      );
    });

    test('part stitches belong to it, but not the other one', () {
      final c = chart();
      final [first, second] = c.stitchesIn(5);
      final found = c.connectedTo(4, (n) => c.colorOf(n) == 1);
      expect(found, contains(first));
      expect(found, isNot(contains(second)));
    });

    test('stops where stitches are not wanted', () {
      final c = chart();
      expect(
        c.connectedTo(11, (n) => c.colorOf(n) == 2 && n != 44),
        unorderedEquals([0, 11, 22, 33]),
      );
    });

    test('lines that touch at their ends', () {
      final c = chart(
        lines: const [
          LineStitch(0, 0, 3, 0, 1),
          LineStitch(3, 0, 3, 2, 1),
          LineStitch(3, 2, 5, 2, 2),
          LineStitch(6, 6, 8, 6, 1),
        ],
      );
      final found = c.connectedTo(c.firstPiece, (n) => c.colorOf(n) == 1);
      expect(
        found,
        unorderedEquals([for (var i = 0; i < 5; i++) c.firstPiece + i]),
      );
    });

    test('an area as large as a chart', () {
      final c = Chart(
        width: 1000,
        height: 1000,
        palette: const [ChartColor(color: 0)],
        full: Uint16List(1000000)..fillRange(0, 1000000, 1),
      );
      expect(c.connectedTo(500500, (_) => true), hasLength(1000000));
    });
  });
}
