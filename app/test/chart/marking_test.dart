import 'dart:typed_data';
import 'dart:ui';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/chart/chart_look.dart';
import 'package:labra/chart/chart_session.dart';
import 'package:labra/chart/tool.dart';

import '../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<Uint8List> lines;

  ChartSession make({
    Tool tool = Tool.mark,
    LayerView layers = LayerView.everything,
    Set<int> highlighted = const {},
  }) {
    lines = [];
    final session = sessionOf(
      tool: tool,
      look: ChartLook(layers: layers, highlighted: highlighted),
      lines: lines,
    );
    addTearDown(session.dispose);
    return session;
  }

  /// Taps where only one stitch can be meant.
  TapResult tap(ChartSession session, double x, double y) {
    final meant = session.meantBy(Offset(x, y), scale: 40);
    expect(meant, hasLength(1));
    return session.tap(meant.single, Offset(x, y));
  }

  void drag(ChartSession session, List<Offset> path, {bool cancel = false}) {
    expect(session.startDrag(path.first, scale: 40), isTrue);
    path.forEach(session.dragTo);
    session.endDrag(cancel: cancel);
  }

  /// The marks after starting the app again with what was saved.
  List<List<int>> saved() {
    final history = MarkHistory(Marks(smallChart()));
    final bytes = Uint8List.fromList([for (final line in lines) ...line]);
    expect(Journal.replay(bytes, history).count, lines.length);
    return history.marks.toRuns();
  }

  test('a tap marks one stitch, and a second one takes it back', () {
    final session = make();
    expect(tap(session, 1.5, 1.5), TapResult.changed);
    expect(session.marks.isDone(41), isTrue);
    expect(session.progress.$1, 1);
    expect(saved(), session.marks.toRuns());
    tap(session, 1.5, 1.5);
    expect(session.progress.$1, 0);
    expect(session.meantBy(const Offset(20.5, 20.5), scale: 40), isEmpty);
  });

  test('two part stitches in one square are marked apart', () {
    final session = make();
    final first = session.chart.firstPart, second = first + 1;
    tap(session, 9.15, 0.15);
    expect(session.marks.isDone(first), isTrue);
    expect(session.marks.isDone(second), isFalse);
    // In the middle, or if the square is small, the user has to say which.
    expect(session.meantBy(const Offset(9.5, 0.5), scale: 40), hasLength(2));
    expect(session.meantBy(const Offset(9.2, 0.2), scale: 10), hasLength(2));
    // Unless one of the colours is highlighted.
    session.toggleHighlight(2);
    expect(session.meantBy(const Offset(9.2, 0.2), scale: 10), [second]);
    drag(session, const [Offset(8.5, 0.5), Offset(10.5, 0.5)]);
    expect(session.marks.isDone(second), isTrue);
    expect(session.marks.isDone(first), isTrue);
    session.undo();
    expect(session.marks.isDone(second), isFalse);
    expect(saved(), session.marks.toRuns());
  });

  test('a drag marks everything on its way, and is one step', () {
    final session = make();
    drag(session, const [Offset(0.5, 0.5), Offset(3.5, 0.5), Offset(3.5, 2.5)]);
    expect(session.progress.$1, 6);
    expect(lines, hasLength(1));
    // It starts on something done, so this one takes away.
    drag(session, const [Offset(3.5, 0.5), Offset(1.5, 0.5)]);
    expect(session.progress.$1, 3);
    session
      ..undo()
      ..undo();
    expect(session.progress.$1, 0);
    expect(session.canUndo, isFalse);
    session.redo();
    expect(session.progress.$1, 6);
    expect(saved(), session.marks.toRuns());
  });

  test('a drag that becomes a movement leaves no trace', () {
    final session = make();
    drag(session, const [Offset(0.5, 0.5), Offset(3.5, 0.5)], cancel: true);
    expect(session.progress.$1, 0);
    expect(session.canUndo, isFalse);
    expect(lines, isEmpty);
  });

  test('protected stitches stay done, whatever the finger does', () {
    final session = make()..isLocked = true;
    tap(session, 0.5, 0.5);
    expect(tap(session, 0.5, 0.5), TapResult.locked);
    drag(session, const [Offset(0.5, 0.5), Offset(3.5, 0.5)]);
    expect(session.progress.$1, 4);
    session.selectBlock(const Offset(2, 2));
    session.markSelection(Mark.done);
    expect(session.progress.$1, greaterThan(4));
  });

  test('marking follows the view', () {
    final session = make(layers: LayerView.lines);
    expect(session.meantBy(const Offset(1.5, 1.5), scale: 40), isEmpty);
    drag(session, const [Offset(0.5, 0.5), Offset(3.5, 0.5)]);
    expect(session.progress.$1, 0);
    // One tap for the whole line, and a drag for a part.
    tap(session, 5.5, 20.1);
    expect(session.progress.$1, 10);
    session.undo();
    drag(session, const [Offset(3.1, 20.1), Offset(5.9, 20)]);
    expect(session.progress.$1, 3);

    session.look = session.look.copyWith(layers: LayerView.crosses);
    expect(session.meantBy(const Offset(5.5, 20.1), scale: 40), isEmpty);
  });

  test('a tap on a line that is partly done finishes it', () {
    final session = make(layers: LayerView.lines);
    drag(session, const [Offset(3.1, 20.1), Offset(5.9, 20)]);
    tap(session, 4.5, 20);
    expect(session.progress.$1, 10);
    tap(session, 4.5, 20);
    expect(session.progress.$1, 0);
  });

  test('chooses a rectangle, and marks it after asking', () {
    final session = make(tool: Tool.area);
    drag(session, const [Offset(2.5, 1.5), Offset(0.2, 0.1)]);
    expect(session.selection!.area, const Rect.fromLTRB(0, 0, 3, 2));
    expect(session.selection!.numbers, [0, 1, 2, 40, 41, 42]);
    expect(session.progress.$1, 0);
    expect(session.markSelection(Mark.done), 6);
    expect(session.selection, isNull);
    expect(session.progress.$1, 6);
    expect(lines, hasLength(1));
  });

  test('a block is what the thick lines show, crosses before backstitch', () {
    final session = make(tool: Tool.area)..selectBlock(const Offset(4, 25));
    expect(session.selection!.area, const Rect.fromLTRB(0, 20, 10, 30));
    // Only the line along its upper edge.
    expect(session.selection!.byGroup.keys, [StitchGroup.lines]);
    session.selectArea(const Rect.fromLTRB(0, 0, 40, 40));
    final selection = session.selection!;
    expect(
      selection.byGroup.keys,
      unorderedEquals([
        StitchGroup.crosses,
        StitchGroup.lines,
        StitchGroup.knots,
      ]),
    );
    expect(selection.groups, {StitchGroup.crosses});
    expect(selection.numbers, hasLength(15));
    selection.groups.add(StitchGroup.lines);
    expect(selection.numbers, hasLength(25));
  });

  test('the view for beads marks only beads', () {
    final session = sessionOf(
      chart: beadChart(),
      tool: Tool.mark,
      look: const ChartLook(layers: LayerView.beadsOverCrosses),
    );
    expect(session.meantBy(const Offset(0.5, 0.5), scale: 40), isEmpty);
    expect(session.meantBy(const Offset(30.5, 5.5), scale: 40), isEmpty);
    final bead = session.meantBy(const Offset(2.4, 1.4), scale: 40).single;
    expect(session.tap(bead, const Offset(2.4, 1.4)), TapResult.changed);
    expect(session.counts[2].done.beads, 1);
    expect(session.progress.$1, 1);
    session
      ..tool = Tool.area
      ..selectArea(const Rect.fromLTRB(0, 0, 40, 40));
    expect(session.selection!.byGroup.keys, [StitchGroup.beads]);
    expect(session.selection!.numbers, hasLength(2));
  });

  test('chooses connected stitches of the same state', () {
    final session = make(tool: Tool.connected);
    tap(session, 1.5, 1.5);
    expect(session.selection!.numbers, hasLength(12));
    session.markSelection(Mark.done);
    expect(session.progress.$1, 12);
    // The part stitch of the same colour isn't connected.
    expect(session.counts[0].done.parts, 0);
  });

  test('highlighting limits what is chosen', () {
    final session = make(tool: Tool.area, highlighted: {2})
      ..selectArea(const Rect.fromLTRB(0, 0, 40, 40));
    // A part stitch and a knot.
    expect(session.selection!.numbers, hasLength(1));
    expect(session.selection!.byGroup, hasLength(2));
    // What is highlighted changes, so what was chosen no longer fits.
    session.toggleHighlight(1);
    expect(session.selection, isNull);
  });

  test('parks a thread at a corner, until the stitch is done', () {
    final session = make(tool: Tool.park);
    tap(session, 1.8, 1.2);
    expect(session.marks[41], Mark.parkedTopRight);
    tap(session, 1.2, 1.8);
    expect(session.marks[41], Mark.parkedBottomLeft);
    tap(session, 1.2, 1.8);
    expect(session.marks[41], Mark.left);
    tap(session, 1.5, 1.5);
    expect(session.marks[41], Mark.parkedBottomLeft);
    session.tool = Tool.mark;
    tap(session, 1.5, 1.5);
    expect(session.marks.parked, isEmpty);
    session.tool = Tool.park;
    expect(tap(session, 1.5, 1.5), TapResult.alreadyDone);
    // Backstitch has no corners.
    expect(session.meantBy(const Offset(5.5, 20), scale: 40), isEmpty);
    expect(session.startDrag(Offset.zero, scale: 40), isFalse);
    expect(saved(), session.marks.toRuns());
  });

  test('two threads can wait in the same square', () {
    final session = make(tool: Tool.park);
    tap(session, 9.1, 0.1);
    tap(session, 9.9, 0.9);
    final first = session.chart.firstPart;
    expect(session.marks.parked, [first, first + 1]);
    expect(session.marks[first].corner, Corner.topLeft);
    expect(session.marks[first + 1].corner, Corner.bottomRight);
  });

  test('a mistake can be anywhere, also with a colour highlighted', () {
    final session = make(tool: Tool.mistake, highlighted: {3});
    tap(session, 1.5, 1.5);
    tap(session, 20.5, 30.5);
    expect(session.marks.mistakes, [41, 30 * 40 + 20]);
    tap(session, 1.5, 1.5);
    expect(session.marks.mistakes, [30 * 40 + 20]);
    drag(session, const [Offset(3.5, 1.5), Offset(5.5, 1.5)]);
    expect(session.marks.mistakes, hasLength(4));
    expect(saved(), session.marks.toRuns());
  });

  test('counts what is left of the highlighted colour', () {
    final session = make(highlighted: {1});
    expect(session.highlightedCount, 13);
    drag(session, const [Offset(0.5, 0.5), Offset(3.5, 0.5)]);
    expect(session.highlightedCount, 9);
    session.look = session.look.copyWith(onlyLeft: false);
    expect(session.highlightedCount, 13);
    expect(session.highlightedStitches, hasLength(13));
    session.markAll(session.highlightedStitches, Mark.done);
    session.look = session.look.copyWith(onlyLeft: true);
    expect(session.highlightedCount, 0);
  });

  test('the taste of the user comes back, and nonsense does not', () {
    const look = ChartLook(
      squares: SquareStyle.symbols,
      done: DoneStyle.crossed,
      fading: 0.5,
      highlightColor: 0x00e5ff,
      showMap: false,
    );
    expect(const ChartLook().withTaste(look.taste).taste, look.taste);
    expect(
      const ChartLook().withTaste({
        'squares': 'round',
        'fading': 7,
        'done': 3,
        'showMap': 'yes',
      }).taste,
      const ChartLook(fading: 0.95).taste,
    );
    expect(const ChartLook().withTaste('x').taste, const ChartLook().taste);
  });
}
