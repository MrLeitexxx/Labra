/// Makes pictures of the screens for PDF charts, with real files. Use it like
/// `look_test.dart`.
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/app.dart';
import 'package:labra/files/open_chart.dart';
import 'package:labra/l10n/app_localizations.dart';
import 'package:labra/pdf/guide_screen.dart';
import 'package:labra/pdf/page_view.dart';
import 'package:labra/screens/chart_screen.dart';
import 'package:labra/screens/check_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../tool/test_files.dart';
import '../test/helpers.dart';
import 'look_test.dart' show files, loadFonts, only, out;

void main() {
  setUpAll(loadFonts);

  Future<void> shoot(WidgetTester tester, String name) async {
    // The chart and its overview are drawn a moment later.
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump(const Duration(milliseconds: 120));
    }
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const Key('shot')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  Future<void> settle(WidgetTester tester, Finder finder) async {
    await waitUntil(tester, () => finder.evaluate().isNotEmpty);
    await waitUntil(
      tester,
      () => find.byType(CircularProgressIndicator).evaluate().isEmpty,
    );
    await tester.pumpAndSettle();
  }

  void scene(
    String name,
    String file,
    Future<void> Function(WidgetTester tester) run, {
    Size size = const Size(400, 860),
    bool isDark = false,
    Locale? locale,
    double text = 1,
  }) {
    if (only.isNotEmpty && !only.split(' ').contains(name)) return;
    testWidgets(name, (tester) async {
      useScreen(tester, size, textScale: text);
      final data = await newData(tester);
      await tester.pumpWidget(
        RepaintBoundary(
          key: const Key('shot'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: appTheme(isDark ? Brightness.dark : Brightness.light),
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showChart(
                    context,
                    data,
                    file.split('/').last,
                    testFile(files, file).readAsBytes,
                  ),
                  child: const Text('Start'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Start'));
      await run(tester);
      while (find.byType(BackButton).evaluate().isNotEmpty) {
        await tester.tap(find.byType(BackButton).last);
        await tester.pumpAndSettle();
      }
      await closeApp(tester, data);
    });
  }

  final check = find.byType(CheckScreen);

  for (final (name, file) in [
    ('piggies', 'other programs/piggies.monochrome.pdf'),
    ('chart_e', 'free charts/Chart E.pdf'),
    ('cupcake', 'PCStitch/8.pdf'),
  ]) {
    scene('pdf_$name', file, (tester) async {
      await settle(tester, check);
      await shoot(tester, 'pdf_${name}_1');
      await tester.drag(find.byType(ListView).last, const Offset(0, -500));
      await tester.pumpAndSettle();
      await shoot(tester, 'pdf_${name}_2');
      await tester.tap(find.byIcon(Icons.edit_outlined).first);
      await tester.pumpAndSettle();
      await shoot(tester, 'pdf_${name}_3');
      await tester.tap(find.byIcon(Icons.picture_as_pdf_outlined).last);
      await settle(tester, find.byType(RawImage));
      await shoot(tester, 'pdf_${name}_4');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));
      await settle(tester, find.byType(ChartScreen));
      await shoot(tester, 'pdf_${name}_5');
    });
  }

  for (final (name, size, isDark, locale, text) in [
    ('guide', const Size(400, 860), false, const Locale('en'), 1.0),
    ('guide_wide', const Size(1200, 800), true, const Locale('it'), 1.0),
    ('guide_large', const Size(360, 640), false, const Locale('it'), 2.0),
  ]) {
    scene(
      name,
      'free charts/Chart I.pdf',
      (tester) async {
        await waitUntil(
          tester,
          () =>
              find.byType(LinearProgressIndicator).evaluate().isNotEmpty ||
              find.byType(FilledButton).evaluate().isNotEmpty,
        );
        await tester.pump(const Duration(milliseconds: 300));
        await shoot(tester, '${name}_0');
        await settle(tester, find.byType(FilledButton));
        await shoot(tester, '${name}_1');
        await tester.tap(find.byType(FilledButton));
        await settle(tester, find.byType(GuideScreen));
        await tester.ensureVisible(find.byType(Switch));
        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();
        await shoot(tester, '${name}_2');
        PdfPageView view() => tester.widget(find.byType(PdfPageView));
        final fit = tester.getRect(find.byType(RawImage)).width / 630;
        for (final isFirst in [true, false]) {
          final area = view().area!;
          final to = isFirst ? const Offset(42, 272) : const Offset(583, 712);
          await tester.dragFrom(
            tester.getCenter(find.byKey(ValueKey((isFirst, isFirst)))),
            (to - (isFirst ? area.topLeft : area.bottomRight)) * fit,
          );
          await tester.pump();
        }
        await waitUntil(tester, () => view().columns == 100);
        await tester.pumpAndSettle();
        await shoot(tester, '${name}_3');
        await tester.tap(find.byType(FilledButton));
        await settle(tester, check);
        await shoot(tester, '${name}_4');
      },
      size: size,
      isDark: isDark,
      locale: locale,
      text: text,
    );
  }
}
