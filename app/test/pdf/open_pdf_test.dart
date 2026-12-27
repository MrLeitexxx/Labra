import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:chart_pdf/chart_pdf.dart' show CornerMeaning;
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/app_data.dart';
import 'package:labra/files/open_chart.dart';
import 'package:labra/pdf/guide_screen.dart';
import 'package:labra/pdf/page_view.dart';
import 'package:labra/pdf/thread_picker.dart';
import 'package:labra/screens/chart_screen.dart';
import 'package:labra/screens/check_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../../packages/chart_pdf/test/locked_pdf.dart';
import '../../../packages/chart_pdf/test/pdf_maker.dart';
import '../helpers.dart';

void main() {
  late AppData data;

  Future<void> settle(WidgetTester tester, bool Function() isDone) async {
    await waitUntil(tester, isDone);
    // Something else than a page that is still drawn can't move for ever.
    await waitUntil(
      tester,
      () => find.byType(CircularProgressIndicator).evaluate().isEmpty,
    );
    await tester.pumpAndSettle();
  }

  bool isShown(Finder finder) => finder.evaluate().isNotEmpty;

  /// Opens a PDF as the app does, until it shows something.
  Future<void> open(
    WidgetTester tester,
    Uint8List bytes, {
    Locale? locale,
  }) async {
    data = await newData(tester);
    await tester.pumpWidget(
      inApp(
        locale: locale,
        Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                showChart(context, data, 'my chart.pdf', () async => bytes),
            child: const Text('Start'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Start'));
    await settle(
      tester,
      () =>
          !isShown(find.byType(LinearProgressIndicator)) &&
          (isShown(find.byType(CheckScreen)) ||
              isShown(find.byType(SimpleDialog)) ||
              isShown(find.byType(FilledButton))),
    );
  }

  Future<void> close(WidgetTester tester) async {
    while (find.text('Start').hitTestable().evaluate().isEmpty) {
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
    await closeApp(tester, data);
  }

  Uint8List pdf({
    List<PdfThread> own = threads,
    Map<String, int> counts = const {},
  }) =>
      (PdfMaker()
            ..page()
            ..chart(columns: 40, rows: 50)
            ..page()
            ..list(own: own, counts: counts))
          .build();

  int countOf(int thread) => [
    for (var y = 0; y < 50; y++)
      for (var x = 0; x < 40; x++)
        if (threadAt(x, y) == thread) 1,
  ].length;

  Chart chart(WidgetTester tester) =>
      tester.widget<ChartScreen>(find.byType(ChartScreen)).session.chart;

  testWidgets('opens a chart, and says that its numbers are right', (
    tester,
  ) async {
    useScreen(tester, const Size(400, 1400));
    await open(
      tester,
      pdf(
        counts: {for (var i = 0; i < 3; i++) threads[i].code: countOf(i + 1)},
      ),
    );
    expect(find.text('40 × 50 squares'), findsOneWidget);
    expect(find.text('my chart'), findsOneWidget);
    expect(find.textContaining('All 3 numbers'), findsOneWidget);
    expect(find.textContaining('A PDF only says'), findsOneWidget);
    expect(find.text('Please check this'), findsNothing);
    expect(find.text('DMC 702'), findsOneWidget);
    await tester.tap(find.text('Start stitching'));
    await waitFor(tester, find.byType(ChartScreen));
    expect(chart(tester).palette, hasLength(3));
    expect(
      chart(tester).full.where((s) => s > 0),
      hasLength(countOf(1) + countOf(2) + countOf(3)),
    );
    await close(tester);
  });

  testWidgets('says if a ¾ and a ¼ look like two ¾ stitches', (tester) async {
    useScreen(tester, const Size(400, 1400));
    final file = File('../packages/chart_pdf/test/bizzilla/kinds.pdf');
    await open(tester, file.readAsBytesSync());
    expect(find.textContaining('8 squares with two colours'), findsOneWidget);
    // There is nothing to choose for the small ones that are alone.
    expect(find.byType(SegmentedButton<CornerMeaning>), findsNothing);
    await close(tester);
  });

  testWidgets('a wrong number in the list is shown', (tester) async {
    useScreen(tester, const Size(400, 1400));
    await open(
      tester,
      pdf(counts: {'310': countOf(1), '321': 5, '702': countOf(3)}),
    );
    expect(find.text('Please check this'), findsOneWidget);
    expect(find.textContaining('1 of 3 numbers'), findsOneWidget);
    expect(
      find.textContaining('The PDF’s list says 5', findRichText: true),
      findsOneWidget,
    );
    await close(tester);
  });

  testWidgets('the user can choose a thread that is missing', (tester) async {
    useScreen(tester, const Size(400, 1400));
    await open(tester, pdf(own: threads.take(2).toList()));
    expect(
      find.textContaining('1 symbol or colour has no thread yet'),
      findsOneWidget,
    );
    // It comes first.
    await tester.tap(find.textContaining('No thread yet', findRichText: true));
    await tester.pumpAndSettle();
    expect(find.byType(ThreadPicker), findsOneWidget);
    expect(find.text('In the PDF’s thread list'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '702');
    await tester.pumpAndSettle();
    // The brand's own thread, and not only one that has this number inside.
    await tester.tap(find.text('DMC 702'));
    await tester.pumpAndSettle();
    expect(find.byType(ThreadPicker), findsNothing);
    expect(find.text('Please check this'), findsNothing);
    expect(find.text('DMC 702'), findsOneWidget);
    await tester.tap(find.text('Start stitching'));
    await waitFor(tester, find.byType(ChartScreen));
    expect(
      {for (final c in chart(tester).palette) c.code},
      {'DMC 310', 'DMC 321', 'DMC 702'},
    );
    await close(tester);
  });

  testWidgets('or type any other, or say that it is no stitch', (tester) async {
    useScreen(tester, const Size(400, 1400));
    await open(tester, pdf());
    await tester.tap(find.text('DMC 702'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Kreinik 032');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use “Kreinik 032”'));
    await tester.pumpAndSettle();
    expect(find.text('Kreinik 032'), findsOneWidget);
    // Its thread isn't used now, and that could be a mistake.
    expect(find.textContaining('not found on the chart: DMC 702'), findsOne);

    await tester.tap(find.text('Kreinik 032'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not a stitch'));
    await tester.pumpAndSettle();
    expect(find.text('Not a stitch'), findsOneWidget);
    await tester.tap(find.text('Start stitching'));
    await waitFor(tester, find.byType(ChartScreen));
    expect(chart(tester).palette, hasLength(2));
    await close(tester);
  });

  testWidgets('a symbol in a corner can be ¾ or ¼', (tester) async {
    useScreen(tester, const Size(400, 1400));
    final maker = PdfMaker()..page();
    final (left, top) = maker.chart(
      columns: 40,
      rows: 50,
      pitch: 12,
      at: (x, y) => x == 5 && y == 5 ? 0 : threadAt(x, y),
    );
    maker
      ..symbol(left + 5.25 * 12, top + 5.25 * 12, 's', size: 4)
      ..page()
      ..list();
    await open(tester, maker.build());
    expect(find.textContaining('1 symbol is in only one corner'), findsOne);
    await tester.tap(find.text('¼ stitch'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start stitching'));
    await waitFor(tester, find.byType(ChartScreen));
    expect(chart(tester).parts.single.kind, PartKind.quarter);
    await close(tester);
  });

  Uint8List picture() =>
      (PdfMaker()
            ..page()
            ..text(60, 100, 'Read this first')
            ..page()
            ..picture(100, 100, 400, 500, 400, 500, (x, y) {
              if (x % 10 == 0 || y % 10 == 0) return 0x999999;
              final thread = threadAt(x ~/ 10, y ~/ 10);
              return thread == 0 ? 0xffffff : threads[thread - 1].color;
            }))
          .build();

  for (final size in const [Size(400, 900), Size(1100, 800)]) {
    testWidgets('the user can show where the chart is, on $size', (
      tester,
    ) async {
      useScreen(tester, size);
      await open(tester, picture());
      expect(find.text('No chart found'), findsOneWidget);
      await tester.tap(find.text('Show the chart'));
      await settle(tester, () => isShown(find.byType(GuideScreen)));
      final read = find.widgetWithText(FilledButton, 'Read the chart');
      expect(tester.widget<FilledButton>(read).onPressed, isNull);
      await tester.tap(find.byTooltip('Next page'));
      await settle(tester, () => isShown(find.text('Page 2 of 2')));
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      // Move two corners near those of the chart.
      final view = tester.widget<PdfPageView>(find.byType(PdfPageView));
      final page = tester.getRect(find.byType(RawImage));
      final fit = page.width / 595;
      Future<void> drag(bool isLeft, bool isTop, Offset to) async {
        final area = tester.widget<PdfPageView>(find.byType(PdfPageView)).area!;
        final from = Offset(
          isLeft ? area.left : area.right,
          isTop ? area.top : area.bottom,
        );
        final handle = tester.getCenter(find.byKey(ValueKey((isLeft, isTop))));
        await tester.dragFrom(handle, (to - from) * fit);
        await tester.pump();
      }

      expect(view.area, isNotNull);
      await drag(true, true, const Offset(102, 98));
      await drag(false, false, const Offset(497, 603));
      await waitUntil(
        tester,
        () =>
            tester.widget<PdfPageView>(find.byType(PdfPageView)).columns == 40,
      );
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, '40'), findsOneWidget);
      expect(find.widgetWithText(TextField, '50'), findsOneWidget);
      await tester.tap(read);
      await settle(tester, () => isShown(find.byType(CheckScreen)));
      expect(find.text('40 × 50 squares'), findsOneWidget);
      expect(
        find.textContaining('3 symbols or colours have no thread'),
        findsOne,
      );

      // Black: the most like its colour is DMC 310.
      final row = find.textContaining('No thread yet', findRichText: true);
      await tester.scrollUntilVisible(row.first, 100);
      // Not behind the button at the bottom.
      await Scrollable.ensureVisible(tester.element(row.first), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(row.first);
      await tester.pumpAndSettle();
      expect(find.text('Most like its colour'), findsOneWidget);
      await close(tester);
    });
  }

  testWidgets('asks for the password until it is right', (tester) async {
    useScreen(tester, const Size(400, 800));
    await open(tester, base64Decode(lockedPdf));
    expect(find.text('This PDF has a password'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'wrong');
    await tester.tap(find.text('Open'));
    await settle(
      tester,
      () => isShown(find.text('This isn’t the right password.')),
    );
    await tester.enterText(find.byType(TextField), 'stitch è');
    await tester.tap(find.text('Open'));
    // This one has no chart.
    await settle(tester, () => isShown(find.text('No chart found')));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await close(tester);
  });

  testWidgets('a damaged PDF and the next one after it', (tester) async {
    useScreen(tester, const Size(400, 1400));
    await open(tester, utf8.encode('%PDF-1.7 and so on'));
    expect(find.textContaining('This PDF is damaged'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await close(tester);
    await open(tester, pdf());
    expect(find.byType(CheckScreen), findsOneWidget);
    await close(tester);
  });

  testWidgets('asks which chart if there are several', (tester) async {
    useScreen(tester, const Size(400, 1400));
    int other(int x, int y) => threadAt(y + 3, x) == 1 ? 1 : 0;
    await open(
      tester,
      (PdfMaker()
            ..page()
            ..chart(columns: 40, rows: 50)
            ..page()
            ..chart(columns: 30, rows: 30, pitch: 12, at: other)
            ..page()
            ..list())
          .build(),
    );
    expect(find.text('Which chart?'), findsOneWidget);
    await tester.tap(find.textContaining('30 × 30'));
    await settle(tester, () => isShown(find.byType(CheckScreen)));
    expect(find.text('30 × 30 squares'), findsOneWidget);
    await close(tester);
  });

  testWidgets('fits on a small screen with large text, also in Italian', (
    tester,
  ) async {
    useScreen(tester, const Size(320, 640), textScale: 2);
    await open(
      tester,
      pdf(own: threads.take(2).toList(), counts: {'321': 5}),
      locale: const Locale('it'),
    );
    expect(find.text('Da controllare'), findsOneWidget);
    Future<void> reach(Finder finder) async {
      await tester.scrollUntilVisible(finder, 100);
      // Not only its edge.
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
    }

    await reach(find.text('Lo schema non è giusto'));
    await tester.tap(find.text('Lo schema non è giusto'));
    await settle(tester, () => isShown(find.byType(GuideScreen)));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await reach(find.text('DMC 321'));
    await tester.tap(find.text('DMC 321'));
    await tester.pumpAndSettle();
    expect(find.byType(ThreadPicker), findsOneWidget);
    await close(tester);
  });
}
