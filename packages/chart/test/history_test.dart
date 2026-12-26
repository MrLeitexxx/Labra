import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:test/test.dart';

final now = DateTime.utc(2026, 12, 26, 20);
DateTime later(int seconds) => now.add(Duration(seconds: seconds));

/// 5 by 3 squares. Number 4 is bare, and number 7 has two three-quarter
/// stitches, which are 15 and 16. Then a line in 4 steps, and a knot.
Chart smallChart() => Chart(
  width: 5,
  height: 3,
  palette: const [ChartColor(color: 0), ChartColor(color: 1)],
  full: Uint16List.fromList([1, 1, 2, 1, 0, 2, 2, 0, 1, 1, 1, 1, 1, 1, 1]),
  parts: const {
    7: [
      PartStitch.threeQuarter(bare: Corner.topLeft, color: 1),
      PartStitch.threeQuarter(bare: Corner.bottomRight, color: 2),
    ],
  },
  lines: const [LineStitch(0, 0, 4, 0, 2)],
  ornaments: const [Ornament(OrnamentKind.knot, 1, 1, 1)],
);

void main() {
  late Chart chart;
  late Marks marks;
  late MarkHistory history;
  setUp(() {
    chart = smallChart();
    marks = Marks(chart);
    history = MarkHistory(marks);
  });

  group('marks', () {
    test('two stitches in one square are apart in everything', () {
      final [first, second] = chart.stitchesIn(7);
      marks
        ..put([first], Mark.done)
        ..put([second], Mark.parkedBottomLeft);
      expect(marks[first], Mark.done);
      expect(marks[second].corner, Corner.bottomLeft);
      expect(marks.parked, [second]);
    });

    test('parking ends when the stitch is done', () {
      marks.put([0], Mark.parkedAt(Corner.topRight));
      expect(marks[0], Mark.parkedTopRight);
      marks.put([0], Mark.done);
      expect(marks.parked, isEmpty);
    });

    test('a mistake is not done, and can be in a bare square', () {
      expect(marks.put([0, 4], Mark.done), [0]);
      expect(marks.put([0, 4], Mark.mistake), [0, 4]);
      expect(marks.isDone(0), isFalse);
      expect(marks.mistakes, [0, 4]);
      // Stitching it right, or leaving it bare, are both done with one tap.
      marks.put([0, 4], Mark.done);
      expect(marks[0], Mark.done);
      expect(marks[4], Mark.left);
      expect(marks.mistakes, isEmpty);
    });

    test('threads are only parked in squares with a stitch', () {
      final knot = chart.firstOrnament, line = chart.firstPiece;
      expect(marks.put([4, line, knot], Mark.parkedTopLeft), isEmpty);
      expect(marks.parked, isEmpty);
    });

    test('counts go along with every change', () {
      expect(marks.counts[0].done.total, 0);
      final random = Random(1);
      for (var i = 0; i < 500; i++) {
        marks.put([
          random.nextInt(chart.numberCount),
        ], Mark.values[random.nextInt(Mark.values.length)]);
      }
      final again = chart.count(marks);
      for (var i = 0; i < 2; i++) {
        expect('${marks.counts[i].done}', '${again[i].done}');
        expect(marks.counts[i].all.total, again[i].all.total);
        expect(
          marks.counts[i].done.length,
          closeTo(again[i].done.length, 1e-9),
        );
      }
    });

    test('come back from a file, also parked threads and mistakes', () {
      marks
        ..put([0, 1], Mark.done, when: now)
        ..put([4], Mark.mistake, when: now)
        ..put([15], Mark.parkedBottomRight, when: now);
      final copy = Marks.fromRuns(chart, marks.toRuns());
      expect(copy.toRuns(), marks.toRuns());
      expect(copy.parked, [15]);
      expect(copy.mistakes, [4]);
      for (final runs in [
        [
          [5, 1, 0], // a bare square that is done
        ],
        [
          [5, 0, 0],
          [1, 7, 0], // an unknown mark
        ],
        [
          [chart.firstPiece, 0, 0],
          [1, 3, 0], // a parked backstitch
        ],
      ]) {
        expect(() => Marks.fromRuns(chart, runs), throwsFormatException);
      }
    });
  });

  group('undo', () {
    test('restores marks and times exactly', () {
      marks.put([0], Mark.done, when: now);
      final before = marks.toRuns();
      final step = history.put([0, 1, 2, 4], Mark.mistake, later(5))!;
      expect(step.numbers, [0, 1, 2, 4]);
      final change = history.undo()!;
      expect(change.numbers, [0, 1, 2, 4]);
      expect(change.flipped, [0]);
      expect(marks.toRuns(), before);
      expect(history.canUndo, isFalse);
      history.redo();
      expect(marks[4], Mark.mistake);
      expect(marks.changedAt(0), later(5));
      expect(history.canRedo, isFalse);
    });

    test('a drag is one step', () {
      history
        ..begin(Mark.done, now)
        ..add([0])
        ..add([0, 1])
        ..add([2]);
      expect(history.end()!.numbers, [0, 1, 2]);
      history.undo();
      expect(marks.toRuns(), isEmpty);
      expect(history.undo(), isNull);
    });

    test('a cancelled drag leaves nothing, and keeps what can be redone', () {
      history
        ..put([0], Mark.done, now)
        ..undo()
        ..begin(Mark.done, later(1))
        ..add([1, 2]);
      expect(history.cancel().numbers, [1, 2]);
      expect(marks.toRuns(), isEmpty);
      expect(history.canUndo, isFalse);
      expect(history.canRedo, isTrue);
    });

    test('a change of nothing is no step, and a new step ends redo', () {
      history.put([0], Mark.done, now);
      expect(history.put([0], Mark.done, now), isNull);
      history
        ..undo()
        ..put([4], Mark.done, now);
      expect(history.canRedo, isTrue);
      history.put([3], Mark.done, now);
      expect(history.canRedo, isFalse);
    });

    test('forgets the oldest steps, but never the last', () {
      for (var i = 0; i < MarkHistory.maxSteps + 5; i++) {
        history.put([0], i.isEven ? Mark.done : Mark.left, later(i));
      }
      var steps = 0;
      while (history.undo() != null) {
        steps++;
      }
      expect(steps, MarkHistory.maxSteps);

      final wide = Marks(
        Chart(
          width: 1000,
          height: 400,
          palette: const [ChartColor(color: 0)],
          full: Uint16List(400000)..fillRange(0, 400000, 1),
        ),
      );
      final big = MarkHistory(wide)
        ..put([1], Mark.mistake, now)
        ..put(Iterable.generate(400000), Mark.done, now);
      expect(big.undo()!.numbers, hasLength(400000));
      expect(big.undo(), isNull);
      expect(wide.mistakes, [1]);
    });

    test('any order of steps can be undone, also from a file', () {
      final random = Random(7);
      for (var round = 0; round < 50; round++) {
        final marks = Marks(chart);
        var history = MarkHistory(marks);
        final states = [jsonEncode(marks.toRuns())];
        for (var i = 1; i <= 20; i++) {
          final step = history.put(
            [for (var n = 0; n < 4; n++) random.nextInt(chart.numberCount)],
            Mark.values[random.nextInt(Mark.values.length)],
            later(i),
          );
          if (step != null) states.add(jsonEncode(marks.toRuns()));
        }
        final undone = random.nextInt(states.length);
        for (var i = 0; i < undone; i++) {
          history.undo();
        }
        final (undo, redo) = history.steps;
        final json = jsonDecode(
          jsonEncode(MarkHistory.toJson(undo, redo)),
        ) as Map<String, Object?>;
        history = MarkHistory.fromJson(
          marks,
          undo: json['undo']! as List<Object?>,
          redo: json['redo']! as List<Object?>,
        );
        for (var i = states.length - 1 - undone; i > 0; i--) {
          expect(jsonEncode(marks.toRuns()), states[i]);
          history.undo();
        }
        for (var i = 0; i < states.length; i++) {
          expect(jsonEncode(marks.toRuns()), states[i]);
          history.redo();
        }
        expect(history.canRedo, isFalse);
      }
    });

    test('refuses steps of another chart', () {
      for (final step in <Object?>[
        null,
        [9, 0, <Object>[]],
        [
          1,
          0,
          [
            [chart.numberCount, 1, 0, 0],
          ],
        ],
        [
          1,
          0,
          [
            [4, 1, 1, 0], // a bare square that was done
          ],
        ],
      ]) {
        expect(() => MarkStep.fromJson(marks, step), throwsFormatException);
      }
    });
  });
}
