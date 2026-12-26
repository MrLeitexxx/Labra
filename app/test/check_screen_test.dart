import 'package:chart_files/chart_files.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/screens/check_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  final everything = [
    for (final kind in ProblemKind.values)
      Problem(kind, 1234, detail: 'PCStitch 5'),
    const Problem(ProblemKind.unknownStitch, 2, detail: 'special'),
    const Problem(ProblemKind.untested, 1, detail: 'FlossCross'),
  ];

  Future<void> show(
    WidgetTester tester,
    List<Problem> problems, {
    Locale? locale,
    VoidCallback? onStart,
  }) async {
    await tester.pumpWidget(
      inApp(
        CheckScreen(
          opened: OpenedChart(smallChart(), problems: problems),
          title: 'Small',
          onStart: onStart ?? () {},
        ),
        locale: locale,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('counts everything, together and for each thread', (
    tester,
  ) async {
    useScreen(tester, const Size(400, 1200));
    var starts = 0;
    await show(tester, const [], onStart: () => starts++);
    expect(find.text('40 × 40 squares'), findsOneWidget);
    expect(find.text('13 full'), findsOneWidget);
    expect(find.text('2 part'), findsOneWidget);
    expect(find.text('10 squares of backstitch'), findsOneWidget);
    expect(find.text('1 knots and beads'), findsOneWidget);
    expect(find.text('Red · 2 strands\n12 full, 1 part'), findsOneWidget);
    expect(
      find.text('Blue · 1 strand\n10 squares of backstitch'),
      findsOneWidget,
    );
    await tester.tap(find.text('Start stitching'));
    expect(starts, 1);
  });

  testWidgets('tells what is missing apart from what is good to know', (
    tester,
  ) async {
    useScreen(tester, const Size(500, 2000));
    await show(tester, everything);
    double y(String text) => tester.getTopLeft(find.textContaining(text)).dy;
    final notes = y('Good to know');
    for (final text in [
      '(PCStitch 5)',
      '2 stitches of a kind that Labra can’t show (specialty stitches)',
      '1,234 stitches outside the chart',
      '1,234 stitches without a known colour',
      '1,234 squares with two full stitches',
      'Texts or pictures',
    ]) {
      expect(y(text), lessThan(notes), reason: text);
    }
    for (final text in [
      '1,234 squares with two colours',
      'real files from PCStitch 5',
      'files from FlossCross',
      'it chose its own',
    ]) {
      expect(y(text), greaterThan(notes), reason: text);
    }
  });

  for (final size in const [
    Size(320, 480),
    Size(360, 740),
    Size(740, 340),
    Size(1280, 760),
  ]) {
    testWidgets('fits on $size with large text, in Italian', (tester) async {
      useScreen(tester, size, textScale: 2);
      await show(tester, everything, locale: const Locale('it'));
      await tester.scrollUntilVisible(
        find.textContaining('Blue · 1'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Inizia a ricamare').hitTestable(), findsOneWidget);
    });
  }
}
