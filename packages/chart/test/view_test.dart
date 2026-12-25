import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:test/test.dart';

const _palette = [
  ChartColor(
    color: 0xffffff,
    threads: [Thread(brand: 'DMC', code: '164', strands: 2)],
  ),
  ChartColor(
    color: 0x000000,
    threads: [Thread(brand: 'DMC', code: '310')],
  ),
  ChartColor(
    color: 0xffffff,
    threads: [Thread(brand: 'DMC', code: '164', strands: 1)],
  ),
];

/// The size of the part of a square inside a polygon.
double _size(List<Spot> outline) {
  var sum = 0.0;
  for (final (i, a) in outline.indexed) {
    final b = outline[(i + 1) % outline.length];
    sum += a.x * b.y - b.x * a.y;
  }
  return sum.abs() / 2;
}

void main() {
  group('StitchFinder', () {
    // Ten squares in a row, with colour 1 at the start and the end.
    final chart = Chart(
      width: 10,
      height: 1,
      palette: _palette,
      full: Uint16List.fromList([1, 1, 2, 2, 0, 0, 2, 2, 2, 1]),
      parts: const {
        4: [
          PartStitch.threeQuarter(bare: Corner.bottomRight, color: 1),
          PartStitch.quarter(Corner.bottomRight, 2),
        ],
      },
      lines: const [LineStitch(5, 0, 7, 0, 1)],
      ornaments: const [Ornament(OrnamentKind.knot, 8.5, 0.5, 2)],
    );
    final marks = Marks(chart)..set([1], done: true);

    test('counts by colour, kind, place, and what is left', () {
      expect(StitchFinder(marks, colors: {1}).count(), 6);
      expect(StitchFinder(marks, colors: {1}, onlyLeft: true).count(), 5);
      expect(
        StitchFinder(marks, colors: {1}, kinds: {StitchKind.line}).count(),
        2,
      );
      expect(StitchFinder(marks, colors: {1, 2}).count(), 13);
      expect(
        StitchFinder(marks, colors: {1}).count(area: const Area(4, 0, 6, 1)),
        2,
        reason: 'the three-quarter stitch and the first half of the line',
      );
    });

    test('next visits every place once, and then starts over', () {
      final finder = StitchFinder(
        marks,
        colors: {1},
        kinds: {StitchKind.full, StitchKind.part},
        onlyLeft: true,
      );
      final visited = <int>[];
      var x = 5.0;
      for (var i = 0; i < 5; i++) {
        final number = finder.next((
          x: x,
          y: 0.5,
        ), visible: Area(x - 0.8, 0, x + 0.8, 1))!;
        visited.add(number);
        x = chart.middleOf(number).x;
      }
      expect(visited, [0, 9, chart.firstPart, 0, chart.firstPart]);
    });

    test('there is no next if everything is on screen', () {
      final finder = StitchFinder(marks, colors: {1});
      expect(
        finder.next((x: 5, y: 0.5), visible: const Area(0, 0, 11, 2)),
        isNull,
      );
      expect(finder.next((x: 0, y: 0)), 0);
    });

    test('finds the other symbols of a thread', () {
      expect(chart.sameThreadAs(1), {1, 3});
      expect(chart.sameThreadAs(2), {2});
    });
  });

  group('PartShape', () {
    PartShape shape(PartStitch stitch, [List<PartStitch> others = const []]) =>
        PartShape.of(stitch, others);

    test('two three-quarter stitches fill the square together', () {
      const first = PartStitch.threeQuarter(bare: Corner.bottomRight, color: 1);
      const second = PartStitch.threeQuarter(bare: Corner.topLeft, color: 2);
      expect(
        _size(shape(first).outline) + _size(shape(second).outline),
        closeTo(1, 1e-9),
      );
      expect(shape(first).symbolAt.x, lessThan(0.5));
      expect(shape(second).symbolAt.x, greaterThan(0.5));
      // Neither has the corner that belongs to the other.
      expect(shape(first).outline, isNot(contains((x: 1.0, y: 1.0))));
      expect(shape(second).outline, isNot(contains((x: 0.0, y: 0.0))));
    });

    test('symbols stay in their own part of the square', () {
      for (final corner in Corner.values) {
        for (final stitch in [
          PartStitch.quarter(corner, 1),
          PartStitch.petite(corner, 1),
          PartStitch.threeQuarter(bare: corner.opposite, color: 1),
        ]) {
          final (:x, :y) = shape(stitch).symbolAt;
          expect(x < 0.5, corner.isLeft, reason: '$stitch');
          expect(y < 0.5, corner.isTop, reason: '$stitch');
        }
      }
    });

    test('the symbols of two crossing half stitches are apart', () {
      const slash = PartStitch.half(slash: true, color: 1);
      const other = PartStitch.half(slash: false, color: 2);
      expect(shape(slash).symbolAt, (x: 0.5, y: 0.5));
      expect(shape(slash, [slash, other]).symbolAt.x, greaterThan(0.6));
      expect(shape(other, [slash, other]).symbolAt.x, lessThan(0.4));
      expect(shape(slash).outline, contains((x: 1.0, y: 0.0)));
      expect(shape(other).outline, contains((x: 0.0, y: 0.0)));
    });
  });

  group('stitchAt', () {
    // Two three-quarter stitches in the left square, a full stitch in the
    // right one, and lines along the bottom and slanted over both.
    final chart = Chart(
      width: 2,
      height: 1,
      palette: const [
        ChartColor(color: 0),
        ChartColor(color: 1),
        ChartColor(color: 2),
      ],
      full: Uint16List.fromList([0, 3]),
      parts: const {
        0: [
          PartStitch.threeQuarter(bare: Corner.bottomRight, color: 1),
          PartStitch.threeQuarter(bare: Corner.topLeft, color: 2),
        ],
      },
      lines: const [LineStitch(0, 1, 2, 1, 1), LineStitch(0, 0, 2, 1, 2)],
      ornaments: const [Ornament(OrnamentKind.knot, 2, 0, 3)],
    );
    int? at(double x, double y, [Set<StitchKind>? kinds]) => kinds == null
        ? chart.stitchAt(x, y)
        : chart.stitchAt(x, y, kinds: kinds);

    test('tells the stitches in one square apart', () {
      expect(at(0.3, 0.45, {StitchKind.part}), chart.firstPart);
      expect(at(0.7, 0.75, {StitchKind.part}), chart.firstPart + 1);
      expect(at(1.6, 0.3), 1);
    });

    test('finds lines and knots next to it', () {
      expect(at(0.5, 0.9), chart.firstPiece);
      expect(at(1.5, 0.95), chart.firstPiece + 1);
      expect(at(1, 0.55), chart.firstPiece + 2);
      expect(at(1.9, 0.1), chart.firstOrnament);
      expect(at(0.5, 0.9, {StitchKind.part}), chart.firstPart + 1);
    });

    test('finds nothing where nothing is', () {
      expect(at(0.5, 0.6, {StitchKind.full}), null);
      expect(at(1.7, 0.3, {StitchKind.line}), null);
      expect(at(-1, 0), null);
    });

    test('detailsIn has the lines and knots of a square', () {
      expect(chart.detailsIn(0), [chart.firstPiece, chart.firstPiece + 2]);
      expect(chart.detailsIn(1), [
        chart.firstPiece + 1,
        chart.firstPiece + 2,
        chart.firstOrnament,
      ]);
    });
  });

  group('symbolsOf', () {
    Chart chart(int colors, {String? first}) => Chart(
      width: colors,
      height: 1,
      palette: [
        for (var i = 0; i < colors; i++)
          ChartColor(color: i * 1000, symbol: i == 0 ? first : null),
      ],
      full: Uint16List.fromList(List.generate(colors, (i) => i + 1)),
    );

    test('every colour gets its own, for as many as there are', () {
      expect(symbolsOf(chart(450)).toSet(), hasLength(450));
      expect(symbolsOf(chart(600)), hasLength(600));
    });

    test('keeps the one from the file, and gives it to nobody else', () {
      final own = symbolsOf(chart(1)).single;
      final symbols = symbolsOf(chart(3, first: own));
      expect(symbols.first, own);
      expect(symbols.toSet(), hasLength(3));
    });
  });
}
