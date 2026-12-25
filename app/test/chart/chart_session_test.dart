import 'package:chart/chart.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/chart/chart_look.dart';
import 'package:labra/chart/chart_session.dart';

import '../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ChartSession make([Chart? chart]) {
    final session = ChartSession(opened(chart), title: 'Test');
    addTearDown(session.dispose);
    return session;
  }

  test('counts what is highlighted, in the chart and on screen', () {
    final session = make()..toggleHighlight(1);
    expect(session.highlightedCount, 13);
    session.countOnScreen(const Rect.fromLTRB(0, 0, 2, 2));
    expect(session.onScreen.value, 4);

    expect(session.drawing.look.isHighlighting, isTrue);

    // This view has only backstitch, and red has none. So nothing fades, but
    // red is still chosen for when the crosses come back.
    session.look = session.look.copyWith(layers: LayerView.lines);
    expect(session.highlightedCount, 0);
    expect(session.drawing.look.isHighlighting, isFalse);
    session.look = session.look.copyWith(layers: LayerView.crosses);
    expect(session.drawing.look.highlighted, {1});
    session.toggleHighlight(1);
    expect(session.look.isHighlighting, isFalse);
    expect(session.finder, isNull);
  });

  test('highlights one symbol, or the whole thread', () {
    final session = make()..toggleHighlight(2);
    expect(session.hasOtherSymbols, isTrue);
    // A part stitch and a knot.
    expect(session.highlightedCount, 2);
    session.highlightWholeThread(true);
    expect(session.look.highlighted, {2, 4});
    expect(session.highlightedCount, 12);
    expect(session.highlightedColor, 2);
    session.highlightWholeThread(false);
    expect(session.look.highlighted, {2});
    session.toggleHighlight(1);
    expect(session.hasOtherSymbols, isFalse);
  });

  test('highlights the stitch under a finger', () {
    final session = make();
    expect(session.highlightAt(const Offset(9.2, 0.2), reach: 0.2), isTrue);
    expect(session.look.highlighted, {1});
    expect(session.highlightAt(const Offset(9.8, 0.8), reach: 0.2), isTrue);
    expect(session.look.highlighted, {2});
    expect(session.highlightAt(const Offset(5.5, 20.1), reach: 0.2), isTrue);
    expect(session.look.highlighted, {4});
    // Bare fabric changes nothing.
    expect(session.highlightAt(const Offset(25, 30), reach: 0.2), isFalse);
    expect(session.look.highlighted, {4});
  });

  test('has the stitches of a square, as far as they are visible', () {
    final session = make()..selected = (9, 0);
    final chart = session.chart;
    expect(session.selectedStitches, [chart.firstPart, chart.firstPart + 1]);
    session.selected = (3, 20);
    expect(session.selectedStitches, [chart.firstPiece + 1]);
    session.look = session.look.copyWith(layers: LayerView.crosses);
    expect(session.selectedStitches, isEmpty);
    session.selected = (29, 4);
    expect(session.selectedStitches, [chart.firstOrnament]);
    session.look = session.look.copyWith(layers: LayerView.lines);
    expect(session.selectedStitches, isEmpty);
  });

  test('blackwork starts with the backstitch', () {
    expect(make().look.layers, LayerView.everything);
    final blackwork = Chart(
      width: 5,
      height: 5,
      palette: const [ChartColor(color: 0)],
      full: smallChart().full.sublist(5 * 40, 5 * 40 + 25),
      lines: const [LineStitch(0, 0, 5, 5, 1)],
    );
    expect(make(blackwork).look.layers, LayerView.lines);
  });
}
