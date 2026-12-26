import 'package:chart/chart.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/chart/chart_look.dart';
import 'package:labra/chart/chart_session.dart';
import 'package:labra/chart/chart_view.dart';
import 'package:labra/chart/overview_map.dart';
import 'package:labra/chart/tool.dart';
import 'package:labra/chart/view_position.dart';
import 'package:labra/screens/chart_screen.dart';
import 'package:labra/screens/help_screen.dart';
import 'package:labra/widgets/highlight_bar.dart';
import 'package:labra/widgets/thread_list.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

void main() {
  Future<ChartSession> show(
    WidgetTester tester,
    Size size, {
    double textScale = 1,
    Locale? locale,
    Tool tool = Tool.move,
    List<Uint8List>? lines,
    Chart? chart,
  }) async {
    useScreen(tester, size, textScale: textScale);
    final session = sessionOf(chart: chart, tool: tool, lines: lines);
    await tester.pumpWidget(
      inApp(ChartScreen(session: session), locale: locale),
    );
    await tester.pumpAndSettle();
    addTearDown(session.dispose);
    return session;
  }

  /// Timers may still wait for quick changes to end.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  }

  ViewPosition position(WidgetTester tester) =>
      tester.widget<ChartView>(find.byType(ChartView)).position;

  const phone = Size(360, 740), desktop = Size(1200, 800);

  testWidgets('switches between the four views with one tap', (tester) async {
    final session = await show(tester, phone);
    for (final (name, layers) in [
      ('Crosses only', LayerView.crosses),
      ('Backstitch only', LayerView.lines),
      ('Backstitch over faded crosses', LayerView.linesOverCrosses),
      ('Everything', LayerView.everything),
    ]) {
      await tester.tap(find.byTooltip(name));
      await tester.pump();
      expect(session.look.layers, layers);
    }
    await settle(tester);
  });

  for (final size in const [phone, Size(320, 480), Size(620, 400), desktop]) {
    testWidgets('has two more views for beads on $size', (tester) async {
      final session = await show(tester, size, chart: beadChart());
      for (final (name, layers) in [
        ('Beads only', LayerView.beads),
        ('Beads over faded crosses', LayerView.beadsOverCrosses),
        ('Everything', LayerView.everything),
      ]) {
        await tester.tap(find.byTooltip(name));
        await tester.pump();
        expect(session.look.layers, layers);
      }
      await settle(tester);
    });
  }

  testWidgets('has no views for beads without beads', (tester) async {
    await show(tester, phone);
    expect(find.byTooltip('Beads only'), findsNothing);
    await settle(tester);
  });

  testWidgets('highlights a thread from the list, and goes to its stitch', (
    tester,
  ) async {
    final session = await show(tester, phone);
    await tester.tap(find.byTooltip('Threads'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DMC 712'));
    await tester.pumpAndSettle();
    expect(find.byType(ThreadList), findsNothing);
    expect(session.look.highlighted, {3});
    await settle(tester);
    expect(find.text('1 left · 1 on screen'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(position(tester).center, const Offset(38.5, 38.5));
    expect(position(tester).scale, greaterThan(20));

    // There is no other one.
    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(
      find.text('All stitches of this colour are on screen.'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Stop highlighting'));
    await tester.pump();
    expect(find.byType(HighlightBar), findsNothing);
    await settle(tester);
  });

  testWidgets('Next also finds stitches behind the cards', (tester) async {
    final session = await show(tester, phone);
    session.toggleHighlight(3);
    await settle(tester);
    // Puts the only cream stitch behind the middle of the bar at the bottom.
    final bar = tester.getCenter(find.byType(HighlightBar));
    final chart =
        tester.getTopLeft(find.byType(ChartView)) +
        ChartView.rulerSize.bottomRight(Offset.zero);
    position(tester).hold(const Offset(38.5, 38.5), bar - chart, 26);
    await settle(tester);
    expect(find.text('1 left · 1 on screen'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(position(tester).center, const Offset(38.5, 38.5));
  });

  testWidgets('tells what is in a square, with each part stitch', (
    tester,
  ) async {
    final session = await show(tester, phone);
    final chart = tester.getTopLeft(find.byType(ChartView));
    Offset at(double x, double y) =>
        chart +
        Offset(ChartView.rulerSize.width, ChartView.rulerSize.height) +
        position(tester).toView(Offset(x, y));
    await tester.tapAt(at(9.5, 0.5));
    await tester.pumpAndSettle();
    expect(find.text('Column 10, row 1'), findsOneWidget);
    expect(find.text('¾ stitch'), findsNWidgets(2));

    await tester.longPressAt(at(1.5, 1.5));
    await tester.pumpAndSettle();
    expect(session.look.highlighted, {1});
    await settle(tester);
  });

  testWidgets('goes to a square, and explains what is allowed', (tester) async {
    final session = await show(tester, phone);
    await tester.tap(find.byTooltip('Go to a square'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '41');
    await tester.enterText(find.byType(TextFormField).last, '12');
    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();
    expect(session.selected, isNull);
    await tester.enterText(find.byType(TextFormField).first, '33');
    await tester.tap(find.text('Go'));
    await settle(tester);
    expect(session.selected, (32, 11));
    expect(position(tester).center, const Offset(32.5, 11.5));
    expect(find.text('Column 33, row 12'), findsOneWidget);
  });

  testWidgets('changes how the chart looks', (tester) async {
    final session = await show(tester, phone);
    await tester.tap(find.byTooltip('View'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Symbols'));
    await tester.pump();
    expect(session.look.squares, SquareStyle.symbols);
    await tester.scrollUntilVisible(
      find.text('Hidden'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('Hidden').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hidden').first);
    await tester.pump();
    expect(session.look.rest, RestStyle.hidden);
    await tester.scrollUntilVisible(
      find.text('Centre lines'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Centre lines'));
    await tester.pump();
    expect(session.look.showCenter, isFalse);
    await settle(tester);
  });

  testWidgets('works with a keyboard', (tester) async {
    final session = await show(tester, desktop);
    final fitted = position(tester).scale;
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3, character: '3');
    expect(session.look.layers, LayerView.lines);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1, character: '1');
    await tester.sendKeyEvent(LogicalKeyboardKey.numpadAdd, character: '+');
    await tester.pumpAndSettle();
    expect(position(tester).scale, closeTo(fitted * 1.5, 1e-6));
    final before = position(tester).center;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    expect(position(tester).center.dx, greaterThan(before.dx));

    session.toggleHighlight(3);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyN, character: 'n');
    await settle(tester);
    expect(position(tester).visible.contains(const Offset(38.5, 38.5)), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(session.look.isHighlighting, isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit0, character: '0');
    await tester.pumpAndSettle();
    expect(position(tester).showsAll, isTrue);
    await settle(tester);
  });

  testWidgets('marks with the keyboard alone', (tester) async {
    final session = await show(tester, desktop);
    Future<void> press(LogicalKeyboardKey key, [String? character]) async {
      await tester.sendKeyEvent(key, character: character);
      await tester.pumpAndSettle();
    }

    Future<void> step(LogicalKeyboardKey arrow, [int times = 1]) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      for (var i = 0; i < times; i++) {
        await press(arrow);
      }
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    }

    await step(LogicalKeyboardKey.arrowUp);
    expect(session.selected, (20, 20));
    // It stops at the edge.
    await step(LogicalKeyboardKey.arrowUp, 22);
    await step(LogicalKeyboardKey.arrowLeft, 17);
    expect(session.selected, (3, 0));
    expect(position(tester).visible.contains(const Offset(3.5, .5)), isTrue);
    await press(LogicalKeyboardKey.space);
    expect(session.marks.isDone(3), isTrue);
    await press(LogicalKeyboardKey.space);
    expect(session.marks.isDone(3), isFalse);

    // Two stitches in one square: it asks for one.
    await step(LogicalKeyboardKey.arrowRight, 6);
    await press(LogicalKeyboardKey.space);
    expect(find.text('Which stitch?'), findsOneWidget);
    await tester.tap(find.textContaining('DMC 820').last);
    await tester.pumpAndSettle();
    final parts = session.chart.stitchesIn(9);
    expect(parts.map(session.marks.isDone), [false, true]);

    await press(LogicalKeyboardKey.keyH, 'h');
    expect(session.look.highlighted, {1});
    await press(LogicalKeyboardKey.escape);
    expect(session.selected, isNull);
    await press(LogicalKeyboardKey.escape);
    expect(session.look.isHighlighting, isFalse);
    await settle(tester);
  });

  testWidgets('every tool and panel has a key', (tester) async {
    final session = await show(tester, const Size(700, 800));
    Future<void> press(String letter) async {
      final key = LogicalKeyboardKey(letter.codeUnitAt(0));
      await tester.sendKeyEvent(key, character: letter);
      await tester.pumpAndSettle();
    }

    for (final (letter, tool) in const [
      ('m', Tool.mark),
      ('m', Tool.move),
      ('r', Tool.area),
      ('c', Tool.connected),
      ('p', Tool.park),
      ('x', Tool.mistake),
      ('m', Tool.move),
    ]) {
      await press(letter);
      expect(session.tool, tool);
    }
    await press('l');
    expect(session.isLocked, isTrue);
    for (final (letter, title) in const [
      ('t', 'Threads'),
      ('b', 'Parked threads and mistakes'),
      ('v', 'View'),
      ('g', 'Go to a square'),
    ]) {
      await press(letter);
      expect(find.text(title), findsOneWidget);
      Navigator.of(tester.element(find.text(title))).pop();
      await tester.pumpAndSettle();
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.f1);
    await tester.pumpAndSettle();
    expect(find.byType(HelpScreen), findsOneWidget);
    await tester.pageBack();
    await settle(tester);
  });

  testWidgets('the card of a square marks each stitch in it', (tester) async {
    final session = await show(tester, phone);
    session.selected = (9, 0);
    await tester.pumpAndSettle();
    final parts = session.chart.stitchesIn(9);
    await tester.tap(find.byTooltip('Mark as done').last);
    await tester.pumpAndSettle();
    expect(parts.map(session.marks.isDone), [false, true]);
    expect(find.text('¾ stitch · Done'), findsOneWidget);
    session.isLocked = true;
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Not done'));
    await tester.pumpAndSettle();
    expect(find.text('Done stitches are protected.'), findsOneWidget);
    expect(parts.map(session.marks.isDone), [false, true]);
    await settle(tester);
  });

  for (final size in const [phone, desktop]) {
    testWidgets('the buttons can be on both sides on $size', (tester) async {
      final session = await show(tester, size);
      double at(String name) => tester.getCenter(find.byTooltip(name)).dx;
      final chart = tester.getCenter(find.byType(ChartView)).dx;
      expect(at('Zoom in'), greaterThan(chart));
      if (size == desktop) expect(at('Undo'), greaterThan(chart));
      final before = position(tester);
      session.look = session.look.copyWith(buttonsOnLeft: true);
      await tester.pumpAndSettle();
      expect(at('Zoom in'), lessThan(chart));
      if (size == desktop) expect(at('Undo'), lessThan(chart));
      expect(identical(position(tester), before), isTrue);
      await settle(tester);
    });
  }

  testWidgets('squares that the file left open can change', (tester) async {
    final small = smallChart();
    final chart = small.changed(unclear: {9});
    final session = await show(tester, phone, chart: chart);
    session.markAll([chart.firstPart + 1], Mark.done);
    await tester.tap(find.byTooltip('View'));
    await tester.pumpAndSettle();
    final option = find.text('Darker ¾, lighter ¼');
    await tester.scrollUntilVisible(
      option,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(option);
    await tester.pumpAndSettle();
    expect(session.chart.parts.map((stitch) => stitch.kind), [
      PartKind.quarter,
      PartKind.threeQuarter,
    ]);
    expect(session.marks.isDone(chart.firstPart + 1), isTrue);
    await settle(tester);
  });

  testWidgets('typing in a search field changes nothing else', (tester) async {
    useScreen(tester, desktop);
    final small = smallChart();
    final session = sessionOf(
      chart: Chart(
        width: 40,
        height: 40,
        palette: [
          ...small.palette, ...small.palette, ...small.palette, //
          small.palette.first,
        ],
        full: small.full,
      ),
    );
    addTearDown(session.dispose);
    await tester.pumpWidget(inApp(ChartScreen(session: session)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '712');
    await tester.pump();
    expect(find.text('DMC 712'), findsNWidgets(3));
    expect(find.text('DMC 666'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3, character: '3');
    expect(session.look.layers, LayerView.everything);
    await tester.enterText(find.byType(TextField), 'nothing');
    await tester.pump();
    expect(find.text('No thread has this number or name.'), findsOneWidget);
    await settle(tester);
  });

  testWidgets('shows the overview only if there is more to see', (
    tester,
  ) async {
    await show(tester, desktop);
    expect(find.byType(OverviewMap), findsNothing);
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pumpAndSettle();
    expect(find.byType(OverviewMap), findsOneWidget);
    final map = tester.getRect(find.byType(OverviewMap));
    await tester.tapAt(map.topLeft + map.size.topLeft(const Offset(20, 20)));
    await tester.pumpAndSettle();
    expect(position(tester).center.dx, lessThan(20));
    await settle(tester);
  });

  group('marking', () {
    Offset at(WidgetTester tester, double x, double y) =>
        tester.getTopLeft(find.byType(ChartView)) +
        ChartView.rulerSize.bottomRight(Offset.zero) +
        position(tester).toView(Offset(x, y));

    /// Close enough to tap one stitch.
    Future<void> comeClose(WidgetTester tester, Offset center) async {
      position(tester).animateTo(center, 40);
      await tester.pumpAndSettle();
    }

    testWidgets('one finger marks from where it came down', (tester) async {
      final lines = <Uint8List>[];
      final session = await show(tester, phone, lines: lines);
      await tester.tap(find.byTooltip('Mark stitches'));
      await tester.pump();
      expect(session.tool, Tool.mark);
      await comeClose(tester, const Offset(3, 3));
      final finger = await tester.startGesture(at(tester, 0.5, 0.5));
      for (var x = 0.6; x < 3.6; x += 0.2) {
        await finger.moveTo(at(tester, x, 0.5));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(lines, isEmpty);
      await finger.up();
      await tester.pump();
      expect(session.progress.$1, 4);
      expect(lines, hasLength(1));
      expect(position(tester).center, const Offset(3, 3));
      expect(find.textContaining('15.3% done · 22 left'), findsOneWidget);

      await tester.tap(find.byTooltip('Undo'));
      await tester.pump();
      expect(session.progress.$1, 0);
      await tester.tap(find.byTooltip('Redo'));
      await tester.pump();
      expect(session.progress.$1, 4);
      expect(lines, hasLength(3));
      await settle(tester);
    });

    testWidgets('two fingers move and zoom, and mark nothing', (tester) async {
      final session = await show(tester, phone, tool: Tool.mark);
      await comeClose(tester, const Offset(3, 3));
      final before = position(tester).scale;
      final first = await tester.startGesture(at(tester, 1.5, 1.5));
      // The first one already moved a little and marked something.
      await first.moveBy(const Offset(45, 0));
      await tester.pump(const Duration(milliseconds: 16));
      expect(session.progress.$1, greaterThan(0));
      final second = await tester.startGesture(at(tester, 3, 6), pointer: 9);
      await tester.pump(const Duration(milliseconds: 16));
      for (var i = 0; i < 6; i++) {
        await first.moveBy(const Offset(-10, -10));
        await second.moveBy(const Offset(10, 10));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(session.progress.$1, 0);
      expect(position(tester).scale, greaterThan(before));
      // One finger leaves first. The other one must not mark now.
      await second.up();
      final center = position(tester).center;
      for (var i = 0; i < 6; i++) {
        await first.moveBy(const Offset(12, 12));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(position(tester).center, isNot(center));
      await first.up();
      await settle(tester);
      expect(session.progress.$1, 0);
      expect(session.canUndo, isFalse);
    });

    testWidgets('in the other mode one finger moves', (tester) async {
      final session = await show(tester, phone);
      await comeClose(tester, const Offset(3, 3));
      await tester.dragFrom(at(tester, 1.5, 1.5), const Offset(-60, 0));
      await tester.pumpAndSettle();
      expect(position(tester).center.dx, greaterThan(3.5));
      expect(session.progress.$1, 0);
      await settle(tester);
    });

    testWidgets('asks which stitch if a tap could mean two', (tester) async {
      final session = await show(tester, phone, tool: Tool.mark);
      final [first, second] = session.chart.stitchesIn(9);
      await tester.tapAt(at(tester, 9.5, 0.5));
      await tester.pumpAndSettle();
      expect(find.text('Which stitch?'), findsOneWidget);
      // By its name.
      await tester.tap(find.text('DMC 820'));
      await tester.pumpAndSettle();
      expect(session.marks.isDone(first), isFalse);
      expect(session.marks.isDone(second), isTrue);

      // Or in the picture.
      await tester.tapAt(at(tester, 9.5, 0.5));
      await tester.pumpAndSettle();
      expect(find.textContaining('¾ stitch · Done'), findsOneWidget);
      final picture = tester.getRect(
        find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(ClipRect),
            )
            .last,
      );
      await tester.tapAt(picture.topLeft + const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(session.marks.isDone(first), isTrue);

      // Not if one of them is highlighted.
      session.toggleHighlight(2);
      await tester.pump();
      await tester.tapAt(at(tester, 9.5, 0.5));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(session.marks.isDone(second), isFalse);
      expect(session.marks.isDone(first), isTrue);
      await settle(tester);
    });

    testWidgets('explains why a tap did nothing', (tester) async {
      final session = await show(tester, phone, tool: Tool.mark);
      session
        ..toggleHighlight(3)
        ..isLocked = true;
      await comeClose(tester, const Offset(3, 3));
      await tester.tapAt(at(tester, 1.5, 1.5));
      await tester.pumpAndSettle();
      expect(session.progress.$1, 0);
      expect(find.text('Only the highlighted colour is marked.'), findsOne);
      await tester.tap(find.text('Stop highlighting'));
      await tester.pumpAndSettle();
      expect(session.look.isHighlighting, isFalse);

      await tester.tapAt(at(tester, 1.5, 1.5));
      await tester.pumpAndSettle();
      await tester.tapAt(at(tester, 1.5, 1.5));
      await tester.pumpAndSettle();
      expect(session.progress.$1, 1);
      expect(find.text('Done stitches are protected.'), findsOne);
      await tester.tap(find.text('Stop protecting'));
      await tester.pumpAndSettle();
      await tester.tapAt(at(tester, 1.5, 1.5));
      await tester.pumpAndSettle();
      expect(session.progress.$1, 0);
      await settle(tester);
    });

    testWidgets('marks a block after choosing it', (tester) async {
      final session = await show(tester, phone);
      await tester.tap(find.byTooltip('More tools'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rectangle or 10 × 10 block'));
      await tester.pumpAndSettle();
      await tester.tapAt(at(tester, 5, 5));
      await tester.pumpAndSettle();
      expect(find.text('14 stitches'), findsOneWidget);
      await tester.tap(find.text('Mark as done'));
      await tester.pumpAndSettle();
      expect(session.progress.$1, 14);

      await tester.dragFrom(at(tester, 1.5, 0.5), const Offset(60, 40));
      await tester.pumpAndSettle();
      expect(find.textContaining(RegExp(r'· \d+ done')), findsOneWidget);
      await tester.tap(find.text('Not done'));
      await tester.pumpAndSettle();
      expect(session.progress.$1, lessThan(14));
      await settle(tester);
    });

    testWidgets('marks a whole colour, but asks first', (tester) async {
      final session = await show(tester, phone);
      session.toggleHighlight(1);
      await tester.pumpAndSettle();
      Future<void> choose(String text) async {
        await tester.tap(find.byTooltip('More for this colour'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(text));
        await tester.pumpAndSettle();
      }

      await choose('Mark all as done');
      expect(find.text('Mark 13 stitches of DMC 666 as done?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(session.progress.$1, 0);
      await choose('Mark all as done');
      await tester.tap(find.text('Mark as done'));
      await tester.pumpAndSettle();
      expect(session.progress.$1, 13);
      expect(find.text('All done'), findsOneWidget);
      await choose('Mark all as done');
      expect(find.text('There is nothing to change.'), findsOneWidget);
      await settle(tester);
    });

    testWidgets('parks threads, lists them, and goes there', (tester) async {
      final session = await show(tester, phone, tool: Tool.park);
      // Too small for a corner, so it asks.
      position(tester).animateTo(const Offset(38.5, 38.5), 20);
      await tester.pumpAndSettle();
      await tester.tapAt(at(tester, 38.5, 38.5));
      await tester.pumpAndSettle();
      expect(find.text('Where does the thread wait?'), findsOneWidget);
      final picture = tester.getRect(
        find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(ClipRect),
            )
            .last,
      );
      await tester.tapAt(picture.topRight + const Offset(-20, 20));
      await tester.pumpAndSettle();
      expect(session.marks[38 * 40 + 38], Mark.parkedTopRight);
      // Only what isn't done can wait for a thread.
      final [first, second] = session.chart.stitchesIn(9);
      session.markAll([first], Mark.done);
      await comeClose(tester, const Offset(9.5, 3));
      await tester.tapAt(at(tester, 9.45, 0.55));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(session.marks[second].corner, isNotNull);
      session
        ..undo()
        ..markAll([200], Mark.mistake);

      await comeClose(tester, const Offset(3, 3));
      await tester.tap(find.byTooltip('Parked threads and mistakes'));
      await tester.pumpAndSettle();
      expect(find.text('Parked threads (1)'), findsOneWidget);
      expect(find.text('Mistakes to unpick (1)'), findsOneWidget);
      expect(find.text('Column 39, row 39 · top right'), findsOneWidget);
      expect(find.text('Empty square'), findsOneWidget);
      await tester.tap(find.byTooltip('Unpicked'));
      await tester.pumpAndSettle();
      expect(session.marks.mistakes, isEmpty);
      await tester.tap(find.text('DMC 712'));
      await settle(tester);
      expect(position(tester).center, const Offset(38.5, 38.5));
    });

    testWidgets('undo goes to where it changed something', (tester) async {
      final session = await show(tester, phone);
      session.markAll([38 * 40 + 38], Mark.done);
      await comeClose(tester, const Offset(3, 3));
      await tester.tap(find.byTooltip('Undo'));
      await settle(tester);
      expect(position(tester).center, const Offset(38.5, 38.5));
      expect(session.progress.$1, 0);
    });

    testWidgets('works with keys and a mouse', (tester) async {
      final session = await show(tester, desktop);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyM, character: 'm');
      expect(session.tool, Tool.mark);
      await comeClose(tester, const Offset(3, 3));
      await tester.tapAt(at(tester, 1.5, 1.5), kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
      expect(session.progress.$1, 1);
      Future<void> withControl(LogicalKeyboardKey key) async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(key);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      }

      await withControl(LogicalKeyboardKey.keyZ);
      expect(session.progress.$1, 0);
      await withControl(LogicalKeyboardKey.keyY);
      expect(session.progress.$1, 1);

      // The middle button moves the chart in every mode.
      final before = position(tester).center;
      final mouse = await tester.startGesture(
        at(tester, 2.5, 2.5),
        kind: PointerDeviceKind.mouse,
        buttons: kMiddleMouseButton,
      );
      for (var i = 0; i < 8; i++) {
        await mouse.moveBy(const Offset(-10, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await mouse.up();
      expect(position(tester).center.dx, closeTo(before.dx + 2, 1e-6));
      expect(session.progress.$1, 1);
      await settle(tester);
    });

    testWidgets('has every tool within reach on every screen', (tester) async {
      for (final size in [
        const Size(320, 480), const Size(640, 320), desktop, //
      ]) {
        await show(tester, size, textScale: 2);
        for (final name in ['Move', 'Mark stitches', 'Undo', 'Redo']) {
          expect(find.byTooltip(name).hitTestable(), findsOneWidget);
        }
        if (size != desktop) {
          await tester.tap(find.byTooltip('More tools'));
          await tester.pumpAndSettle();
          final protect = find.byType(CheckedPopupMenuItem<Tool?>);
          await tester.ensureVisible(protect);
          await tester.pumpAndSettle();
          await tester.tap(protect);
        } else {
          await tester.tap(find.byTooltip('Protect done stitches'));
        }
        await tester.pumpAndSettle();
        expect(
          find.byTooltip('Mark stitches. Done ones are protected'),
          findsOneWidget,
        );
        await settle(tester);
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  for (final (name, size, scale) in [
    ('a small phone with large text', const Size(320, 480), 2.0),
    ('a phone on its side', const Size(640, 320), 1.3),
    ('a tablet', const Size(800, 1200), 1.0),
  ]) {
    testWidgets('fits on $name, in Italian', (tester) async {
      final session = await show(
        tester,
        size,
        textScale: scale,
        locale: const Locale('it'),
      );
      // The most that can be open together. Overflows fail the test.
      session
        ..toggleHighlight(2)
        ..selected = (9, 0)
        ..markAll([0], Mark.parkedTopLeft)
        ..markAll([200], Mark.mistake);
      await settle(tester);
      final next = find.byTooltip(RegExp('^Vai al punto più vicino'));
      expect(next, findsOneWidget);
      for (final panel in [
        'Filati', 'Vista', 'Fili parcheggiati ed errori', //
      ]) {
        await tester.tap(find.byTooltip(panel));
        await tester.pumpAndSettle();
        expect(find.text(panel), findsOneWidget);
        await tester.tap(find.byTooltip('Chiudi').last);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byTooltip('Vai a un quadretto'));
      await tester.pumpAndSettle();
      expect(find.text('Colonna'), findsOneWidget);
      await tester.tap(find.text('Annulla'));
      session.selected = null;
      await tester.pumpAndSettle();
      // On the smallest phones, only after moving the card up.
      await tester.ensureVisible(next);
      await tester.pumpAndSettle();
      expect(next.hitTestable(), findsOneWidget);

      session
        ..clearHighlight()
        ..tool = Tool.area
        ..markAll([1], Mark.done)
        ..selectArea(const Rect.fromLTRB(0, 0, 40, 40));
      await settle(tester);
      final done = find.text('Segna come fatti');
      await tester.ensureVisible(done);
      await tester.pumpAndSettle();
      expect(done.hitTestable(), findsOneWidget);
      session.tool = Tool.mark;
      await tester.pumpAndSettle();
      final chart =
          tester.getTopLeft(find.byType(ChartView)) +
          ChartView.rulerSize.bottomRight(Offset.zero);
      await tester.tapAt(
        chart + position(tester).toView(const Offset(9.5, 0.5)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Quale punto?'), findsOneWidget);
      await tester.tap(find.text('Annulla'));
      await settle(tester);
    });
  }
}
