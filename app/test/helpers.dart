import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/app.dart';
import 'package:labra/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

const red = 0xc80000, blue = 0x0000c8, cream = 0xfffff0;

/// 40 by 40 squares, with a block of red at the top left, one cream stitch in
/// the far corner, two three-quarter stitches in the square at column 10 and
/// row 1, a blue line below row 20 and a knot.
Chart smallChart({List<LineStitch>? lines}) {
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
    ornaments: const [Ornament(OrnamentKind.knot, 30, 5, 2)],
  );
}

OpenedChart opened([Chart? chart]) => OpenedChart(chart ?? smallChart());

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
