import 'package:chart/chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/chart/chart_drawing.dart';
import 'package:labra/chart/chart_editor.dart';
import 'package:labra/chart/chart_look.dart';
import 'package:labra/chart/chart_session.dart';

import '../helpers.dart';
import 'chart_drawing_test.dart' show shoot;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ChartSession session;
  late ChartEditor editor;
  Chart chart() => session.chart;

  void start([Chart? chart]) {
    session = sessionOf(chart: chart);
    editor = ChartEditor(session);
    addTearDown(session.dispose);
    addTearDown(editor.dispose);
  }

  setUp(start);

  test('puts a cross in place of everything else in a square', () {
    session.markAll([9 + 0, chart().firstPart], Mark.done);
    editor.chooseColor(2);
    expect(editor.place(const Offset(9.9, 0.1)), isTrue);
    expect(chart().full[9], 2);
    expect(chart().parts, isEmpty);
    // The same once more changes nothing.
    expect(editor.place(const Offset(9.1, 0.8)), isFalse);
    editor.undo();
    expect(chart().parts, hasLength(2));
    expect(session.marks.isDone(chart().firstPart), isTrue);
    editor.redo();
    expect(chart().full[9], 2);
    expect(editor.canRedo, isFalse);
  });

  test('part stitches go where the tap is in the square', () {
    const x = 20.0, y = 10.0;
    for (final (tool, dx, dy, expected) in const [
      (
        EditTool.threeQuarter,
        0.1,
        0.2,
        PartStitch.threeQuarter(bare: Corner.bottomRight, color: 1),
      ),
      (EditTool.quarter, 0.9, 0.2, PartStitch.quarter(Corner.topRight, 1)),
      (EditTool.half, 0.9, 0.2, PartStitch.half(slash: true, color: 1)),
      (EditTool.half, 0.1, 0.9, PartStitch.half(slash: true, color: 1)),
      (EditTool.half, 0.1, 0.2, PartStitch.half(slash: false, color: 1)),
      (EditTool.half, 0.7, 0.8, PartStitch.half(slash: false, color: 1)),
    ]) {
      start();
      editor.tool = tool;
      expect(editor.place(const Offset(x, y) + Offset(dx, dy)), isTrue);
      final numbers = chart().stitchesIn(10 * 40 + 20);
      expect(
        [for (final n in numbers) chart().parts[n - chart().firstPart]],
        [expected],
      );
      // It stays, with its mark.
      session.markAll(numbers, Mark.done);
      expect(editor.place(const Offset(x, y) + Offset(dx, dy)), isFalse);
      expect(session.marks.isDone(numbers.single), isTrue);
    }
  });

  test('draws lines from corner to corner', () {
    editor
      ..chooseColor(1)
      ..tool = EditTool.line;
    expect(editor.place(const Offset(4.8, 30.3)), isFalse);
    expect(session.anchor, const Offset(5, 30));
    expect(editor.place(const Offset(8.2, 29.9)), isTrue);
    expect(chart().lines.last.pieces, hasLength(3));
    // It goes on from there.
    expect(editor.place(const Offset(8, 32)), isTrue);
    expect(chart().pieces, hasLength(10 + 3 + 2));
    // The same corner again ends it.
    expect(editor.place(const Offset(8.1, 32.1)), isFalse);
    expect(session.anchor, isNull);

    // Over a line of the same colour, nothing changes.
    editor.place(const Offset(8, 32));
    expect(editor.place(const Offset(8, 30)), isFalse);
    // With another colour, it replaces those steps, and no other.
    editor
      ..chooseColor(2)
      ..place(const Offset(6, 30))
      ..place(const Offset(7, 30));
    expect(chart().pieces, hasLength(10 + 3 + 2));
    expect(
      [
        for (var i = chart().firstPiece; i < chart().firstOrnament; i++)
          chart().colorOf(i),
      ].where((color) => color == 2),
      hasLength(1),
    );
  });

  test('knots and beads go on the grid, or in the middle', () {
    editor.tool = EditTool.knot;
    expect(editor.place(const Offset(20.1, 20.4)), isTrue);
    final knot = chart().ornaments.last;
    expect((knot.kind, knot.x, knot.y), (OrnamentKind.knot, 20, 20.5));
    expect(editor.place(const Offset(20.1, 20.4)), isFalse);
    // There can be only one at a place.
    editor.tool = EditTool.bead;
    expect(editor.place(const Offset(20, 20.5)), isTrue);
    expect(chart().ornaments, hasLength(2));
    expect(chart().hasBeads, isTrue);
  });

  test('takes one step of a line away', () {
    final number = chart().firstPiece + 4;
    editor.erase(number);
    expect(chart().pieces, hasLength(9));
    expect(chart().lines, hasLength(2));
    editor.undo();
    expect(chart().lines, hasLength(1));
  });

  test('a new thread comes into the list with its first stitch', () {
    editor.chooseThread(const Thread(brand: 'DMC', code: '444'), 0xffd600);
    expect(editor.color, isNull);
    expect(chart().palette, hasLength(4));
    final symbols = symbolsOf(chart());
    editor.place(const Offset(30, 30));
    expect(editor.color, 5);
    expect(chart().palette.last.code, 'DMC 444');
    // The others keep their symbols.
    expect(symbolsOf(chart()).take(4), symbols);
    expect(symbolsOf(chart()).toSet(), hasLength(symbols.toSet().length + 1));

    // After going back, it can still be used, and only once.
    editor.undo();
    expect(editor.color, isNull);
    expect(editor.currentColor!.code, 'DMC 444');
    editor.redo();
    expect(editor.color, 5);
    editor.undo();
    editor.place(const Offset(31, 30));
    expect(chart().palette, hasLength(5));

    // One that the chart has already isn't new.
    editor.chooseThread(const Thread(brand: 'DMC', code: '820'), blue);
    expect(editor.color, 2);
  });

  test('the drawing shows the corrected chart', () async {
    const plain = ChartLook(squares: SquareStyle.colors, showCenter: false);
    final drawing = ChartDrawing(session.marks, plain);
    await shoot(drawing, 20);
    editor
      ..chooseThread(const Thread(code: 'X'), 0x00a000)
      ..place(const Offset(1.5, 1.5))
      ..tool = EditTool.line
      ..place(const Offset(20, 10))
      ..place(const Offset(20, 14));
    drawing.replace(session.marks, plain);
    // The first pictures of the new chart are made in the background.
    await shoot(drawing, 20);
    final shot = await shoot(drawing, 20);
    expect(shot.at(1.25, 1.75), 0x00a000);
    expect(shot.at(20.02, 12.5), 0x00a000);
    expect(shot.at(0.25, 1.75), red);
    drawing.dispose();
  });

  test('keeps the highlighting, and a view that still makes sense', () {
    start(beadChart());
    final own = session;
    final before = own.history;
    own.look = own.look.copyWith(
      layers: LayerView.beads,
      highlighted: const {2},
    );
    expect(own.highlightedCount, 1);
    own.replaceChart(
      Correction(
        removed: {own.chart.firstOrnament + 1, own.chart.firstOrnament + 2},
      ).applyTo(before)!,
    );
    expect(own.look.layers, LayerView.everything);
    expect(own.look.highlighted, {2});
    // A knot and a part stitch.
    expect(own.highlightedCount, 2);
  });
}
