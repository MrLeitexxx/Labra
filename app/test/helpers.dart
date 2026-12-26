import 'dart:io';
import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/app.dart';
import 'package:labra/app_data.dart';
import 'package:labra/chart/chart_look.dart';
import 'package:labra/chart/chart_session.dart';
import 'package:labra/chart/tool.dart';
import 'package:labra/l10n/app_localizations.dart';
import 'package:labra/screens/chart_screen.dart';
import 'package:labra/screens/check_screen.dart';
import 'package:material_ui/material_ui.dart';

const red = 0xc80000, blue = 0x0000c8, cream = 0xfffff0;

/// 40 by 40 squares, with a block of red at the top left, one cream stitch in
/// the far corner, two three-quarter stitches in the square at column 10 and
/// row 1, a blue line below row 20 and a knot.
Chart smallChart({
  List<LineStitch>? lines,
  List<Ornament> ornaments = const [Ornament(OrnamentKind.knot, 30, 5, 2)],
}) {
  final full = Uint16List(40 * 40);
  for (var y = 0; y < 3; y++) {
    full.fillRange(y * 40, y * 40 + 4, 1);
  }
  full[38 * 40 + 38] = 3;
  return Chart(
    title: 'Small',
    width: 40,
    height: 40,
    palette: const [
      ChartColor(
        color: red,
        threads: [Thread(brand: 'DMC', code: '666', name: 'Red', strands: 2)],
      ),
      ChartColor(
        color: blue,
        threads: [Thread(brand: 'DMC', code: '820', name: 'Blue', strands: 2)],
      ),
      ChartColor(
        color: cream,
        threads: [Thread(brand: 'DMC', code: '712', name: 'Cream', strands: 2)],
      ),
      ChartColor(
        color: blue,
        threads: [Thread(brand: 'DMC', code: '820', name: 'Blue', strands: 1)],
      ),
    ],
    full: full,
    parts: const {
      9: [
        PartStitch.threeQuarter(bare: Corner.bottomRight, color: 1),
        PartStitch.threeQuarter(bare: Corner.topLeft, color: 2),
      ],
    },
    lines: lines ?? const [LineStitch(2, 20, 12, 20, 4)],
    ornaments: ornaments,
  );
}

/// The small chart with a cream bead on the red block, and a blue one apart.
Chart beadChart() => smallChart(
  ornaments: const [
    Ornament(OrnamentKind.knot, 30.5, 5.5, 2),
    Ornament(OrnamentKind.bead, 2.5, 1.5, 3),
    Ornament(OrnamentKind.bead, 20.5, 30.5, 2),
  ],
);

/// An open chart whose changes go to [lines], if it's there.
ChartSession sessionOf({
  Chart? chart,
  Tool tool = Tool.move,
  ChartLook? look,
  List<Uint8List>? lines,
}) => ChartSession(
  MarkHistory(Marks(chart ?? smallChart())),
  title: 'Small',
  tool: tool,
  look: look,
  record: lines?.add,
);

/// Puts [home] in an app like the real one.
Widget inApp(Widget home, {Locale? locale}) => MaterialApp(
  theme: appTheme(Brightness.light),
  locale: locale,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  home: home,
);

void useScreen(WidgetTester tester, Size size, {double textScale = 1}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

/// What a new app has, in a folder that goes away after the test.
Future<AppData> newData(WidgetTester tester) async {
  final folder = Directory.systemTemp.createTempSync('labra_app');
  addTearDown(() => folder.deleteSync(recursive: true));
  return (await tester.runAsync(() => AppData.load(folder.path)))!;
}

/// Waits for files that the app reads and writes. A test has its own time, so
/// both have to go on in turns. Each turn, the test's own time goes on by
/// [step].
Future<void> waitUntil(
  WidgetTester tester,
  bool Function() isDone, {
  Duration step = const Duration(milliseconds: 20),
}) async {
  // By a real clock, because the computer may be busy with other tests.
  final clock = Stopwatch()..start();
  while (clock.elapsed < const Duration(seconds: 40)) {
    await tester.pump(step);
    if (isDone()) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
  }
  fail('Waited too long');
}

Future<void> waitFor(WidgetTester tester, Finder finder) async {
  await waitUntil(tester, () => finder.evaluate().isNotEmpty);
  await tester.pumpAndSettle();
}

/// Ends the app, and everything that it still saves.
Future<void> closeApp(WidgetTester tester, AppData data) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 4));
  var isDone = false;
  Future.wait([data.store.finish(), data.settings.finish()])
      .then((_) => isDone = true)
      .ignore();
  await waitUntil(tester, () => isDone);
  // The last screen goes a moment after its project.
  await tester.pump(const Duration(seconds: 2));
}

/// Waits for the chart that was just chosen. A new one has a screen to check
/// it first.
Future<void> waitForChart(WidgetTester tester) async {
  await waitUntil(
    tester,
    () =>
        find.byType(CheckScreen).evaluate().isNotEmpty ||
        find.byType(ChartScreen).evaluate().isNotEmpty,
  );
  await tester.pumpAndSettle();
  if (find.byType(ChartScreen).evaluate().isEmpty) {
    await tester.tap(find.text('Start stitching'));
  }
  await waitFor(tester, find.byType(ChartScreen));
}
