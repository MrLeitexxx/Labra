import 'dart:io';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/app.dart';
import 'package:labra/chart/chart_session.dart';
import 'package:labra/l10n/app_localizations.dart';
import 'package:labra/screens/about.dart';
import 'package:labra/screens/chart_screen.dart';
import 'package:labra/screens/check_screen.dart';
import 'package:labra/screens/edit_screen.dart';
import 'package:labra/screens/help_screen.dart';
import 'package:labra/screens/home_screen.dart';
import 'package:labra/screens/needs_screen.dart';
import 'package:labra/screens/progress_screen.dart';
import 'package:labra/widgets/thread_card.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// Every button has a name for screen readers, is large enough for a finger,
/// and every text stands out from what is behind it.
void main() {
  const phone = Size(360, 740);

  /// For rows with six or eight buttons on a phone.
  const tightGuideline = MinimumTapTargetGuideline(
    size: Size(40, 48),
    link: 'https://support.google.com/accessibility/android/answer/7101858',
  );

  Future<void> check(WidgetTester tester, {bool isTight = false}) async {
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(
      tester,
      meetsGuideline(isTight ? tightGuideline : androidTapTargetGuideline),
    );
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  }

  for (final brightness in Brightness.values) {
    Future<void> show(WidgetTester tester, Widget screen) async {
      useScreen(tester, phone);
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(brightness),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: screen,
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> settle(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    }

    void screenTest(
      String name,
      Widget Function(ChartSession session) screen, {
      bool isTight = false,
      Future<void> Function(WidgetTester tester, ChartSession session)? more,
    }) => testWidgets('$name, ${brightness.name}', (tester) async {
      final semantics = tester.ensureSemantics();
      final session = sessionOf(chart: beadChart());
      session.markAll([0, 1], Mark.done);
      await show(tester, screen(session));
      await check(tester, isTight: isTight);
      await more?.call(tester, session);
      await settle(tester);
      session.dispose();
      semantics.dispose();
    });

    testWidgets('about the app, ${brightness.name}', (tester) async {
      final semantics = tester.ensureSemantics();
      await show(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showAbout(context),
            child: const Text('Open'),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final version = RegExp(
        r'^version: (.+)\+',
        multiLine: true,
      ).firstMatch(File('pubspec.yaml').readAsStringSync())!.group(1)!;
      expect(find.text(version), findsOne);
      await check(tester);
      semantics.dispose();
    });

    screenTest('help', (_) => HelpScreen(onSample: () {}, hasKeyboard: true));
    screenTest(
      'the check of a new chart',
      (session) => CheckScreen(
        opened: OpenedChart(
          session.chart,
          problems: const [
            Problem(ProblemKind.unclearPart, 3),
            Problem(ProblemKind.unknownStitch, 1, detail: 'daisy'),
          ],
        ),
        title: 'Small',
        onStart: () {},
      ),
    );
    screenTest('progress', (session) => ProgressScreen(session: session));
    screenTest(
      'what to buy',
      (session) => NeedsScreen(
        session: session,
        details: const ProjectDetails(),
        onChange: (_) {},
      ),
    );
    screenTest(
      'one thread',
      (session) => Scaffold(
        body: ThreadCard(
          session: session,
          number: 1,
          details: const ProjectDetails(),
          onChange: (_) {},
        ),
      ),
    );
    screenTest(
      'correcting',
      (session) => EditScreen(
        history: session.history,
        title: 'Small',
        look: session.look,
        center: const Offset(20, 20),
        scale: 30,
      ),
      isTight: true,
    );
    screenTest(
      'a chart',
      (session) => ChartScreen(session: session),
      isTight: true,
      more: (tester, session) async {
        session.selected = (9, 0);
        session.toggleHighlight(1);
        await tester.pumpAndSettle();
        await check(tester, isTight: true);
        session
          ..selected = null
          ..clearHighlight()
          ..selectArea(const Rect.fromLTWH(0, 0, 10, 10));
        await tester.pumpAndSettle();
        await check(tester, isTight: true);
        session
          ..selection = null
          ..markAll([2], Mark.mistake)
          ..markAll([3], Mark.parkedTopLeft);
        for (final panel in const [
          'Threads',
          'Parked threads and mistakes',
          'View',
          'Go to a square',
        ]) {
          await tester.tap(find.byTooltip(panel));
          await tester.pumpAndSettle();
          await check(tester, isTight: true);
          await tester.tapAt(const Offset(180, 90));
          await tester.pumpAndSettle();
        }
      },
    );

    testWidgets('the first screen, ${brightness.name}', (tester) async {
      final semantics = tester.ensureSemantics();
      final data = await newData(tester);
      await show(tester, HomeScreen(data: data));
      await waitFor(tester, find.text('Open a chart'));
      await check(tester);
      await tester.runAsync(
        () => data.store.create(
          LabraProject(
            id: LabraProject.newId(),
            title: 'Small',
            marks: Marks(smallChart()),
          ),
        ),
      );
      await show(tester, HomeScreen(key: UniqueKey(), data: data));
      await waitFor(tester, find.text('Small'));
      await check(tester);
      await tester.tap(find.byTooltip('Options for Small'));
      await tester.pumpAndSettle();
      await check(tester);
      await tester.tap(find.text('Save as OXS'));
      await tester.pumpAndSettle();
      await check(tester);
      await closeApp(tester, data);
      semantics.dispose();
    });
  }
}
