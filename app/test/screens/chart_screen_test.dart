import 'package:chart/chart.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/chart/chart_look.dart';
import 'package:labra/chart/chart_session.dart';
import 'package:labra/chart/chart_view.dart';
import 'package:labra/chart/overview_map.dart';
import 'package:labra/chart/view_position.dart';
import 'package:labra/screens/chart_screen.dart';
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
  }) async {
    useScreen(tester, size, textScale: textScale);
    final session = ChartSession(opened(), title: 'Small');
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
    await tester.tap(find.text('Hidden'));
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

  testWidgets('typing in a search field changes nothing else', (tester) async {
    useScreen(tester, desktop);
    final small = smallChart();
    final session = ChartSession(
      opened(
        Chart(
          width: 40,
          height: 40,
          palette: [
            ...small.palette, ...small.palette, ...small.palette, //
            small.palette.first,
          ],
          full: small.full,
        ),
      ),
      title: 'Many',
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
        ..selected = (9, 0);
      await settle(tester);
      expect(find.text('Prossimo'), findsOneWidget);
      for (final panel in ['Filati', 'Vista']) {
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
      await settle(tester);
    });
  }
}
