/// Makes pictures of the screens with real files, to look at them without
/// starting the app. From the folder `app`:
///
///     LOOK_FILES=../test_files LOOK_OUT=<folder> flutter test tool/look_test.dart
///
/// `LOOK_ONLY` can have the names of the scenes that you need, with spaces in
/// between. Thick black borders around cards are how tests draw shadows.
library;

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/app.dart';
import 'package:labra/chart/chart_look.dart';
import 'package:labra/chart/chart_session.dart';
import 'package:labra/l10n/app_localizations.dart';
import 'package:labra/screens/chart_screen.dart';
import 'package:material_ui/material_ui.dart';

final out = Platform.environment['LOOK_OUT']!;
final files = Platform.environment['LOOK_FILES']!;
final only = Platform.environment['LOOK_ONLY'] ?? '';

Future<void> loadFonts() async {
  final fonts =
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  Future<ByteData> read(String name) async =>
      ByteData.sublistView(File('$fonts/$name').readAsBytesSync());
  final roboto = FontLoader('Roboto');
  for (final name in [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
  ]) {
    roboto.addFont(read(name));
  }
  await roboto.load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(read('MaterialIcons-Regular.otf'))).load();
}

/// Every kind of stitch, close together.
OpenedChart kinds() {
  const w = 12, h = 14;
  final full = Uint16List(w * h);
  for (var x = 0; x < w; x++) {
    full[12 * w + x] = x % 4 + 1;
  }
  for (var y = 0; y < 2; y++) {
    for (var x = 8; x < 12; x++) {
      full[y * w + x] = 1;
    }
  }
  final parts = <int, List<PartStitch>>{};
  for (final (i, corner) in Corner.values.indexed) {
    parts[1 * w + 1 + 2 * i ~/ 1 + 0] = [PartStitch.quarter(corner, 1)];
    parts[3 * w + 1 + 2 * i] = [PartStitch.petite(corner, 2)];
    parts[5 * w + 1 + 2 * i] = [
      PartStitch.threeQuarter(bare: corner.opposite, color: 3),
    ];
    parts[7 * w + 1 + 2 * i] = [
      PartStitch.threeQuarter(bare: corner.opposite, color: 1),
      PartStitch.threeQuarter(bare: corner, color: 4),
    ];
    parts[9 * w + 1 + 2 * i] = [
      PartStitch.threeQuarter(bare: corner.opposite, color: 2),
      PartStitch.quarter(corner.opposite, 4),
    ];
  }
  parts[11 * w + 1] = const [PartStitch.half(slash: true, color: 1)];
  parts[11 * w + 3] = const [PartStitch.half(slash: false, color: 2)];
  parts[11 * w + 5] = const [
    PartStitch.half(slash: true, color: 3),
    PartStitch.half(slash: false, color: 4),
  ];
  parts[11 * w + 7] = [
    for (final (i, corner) in Corner.values.indexed)
      PartStitch.quarter(corner, i + 1),
  ];
  final chart = Chart(
    title: 'Kinds',
    width: w,
    height: h,
    palette: const [
      ChartColor(
        color: 0x2a2a30,
        threads: [Thread(brand: 'DMC', code: '310', name: 'Black', strands: 2)],
      ),
      ChartColor(
        color: 0xffffff,
        threads: [
          Thread(brand: 'DMC', code: 'B5200', name: 'Snow White', strands: 2),
        ],
      ),
      ChartColor(
        color: 0xc72b3b,
        threads: [Thread(brand: 'DMC', code: '321', name: 'Red', strands: 2)],
      ),
      ChartColor(
        color: 0x5a9bd4,
        threads: [Thread(brand: 'DMC', code: '321', name: 'Red', strands: 1)],
      ),
    ],
    full: full,
    parts: parts,
    lines: const [
      LineStitch(8, 0, 12, 2, 1),
      LineStitch(8, 2, 12, 2, 3),
      LineStitch(9, 4, 11, 6, 2),
      LineStitch(9, 6.5, 11.5, 6.5, 4),
      LineStitch(9, 8, 11, 11, 1, kind: LineKind.straight),
    ],
    ornaments: const [
      Ornament(OrnamentKind.knot, 11, 3.5, 3),
      Ornament(OrnamentKind.bead, 10, 3.5, 4),
      Ornament(OrnamentKind.button, 9, 12, 2),
    ],
  );
  return OpenedChart(chart);
}

void main() {
  setUpAll(loadFonts);

  Future<void> shoot(WidgetTester tester, String name) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump();
    }
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const Key('shot')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(
        pixelRatio: tester.view.devicePixelRatio,
      );
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  void look(
    String name,
    String file,
    Size size,
    double ratio,
    Future<void> Function(
      WidgetTester,
      ChartSession,
      Future<void> Function(String),
    )
    steps, {
    Locale locale = const Locale('en'),
    double text = 1,
    Brightness brightness = Brightness.light,
  }) {
    if (only.isNotEmpty && !only.split(' ').contains(name)) return;
    testWidgets(name, (tester) async {
      tester.view.physicalSize = size * ratio;
      tester.view.devicePixelRatio = ratio;
      tester.platformDispatcher.textScaleFactorTestValue = text;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final opened = file == 'kinds'
          ? kinds()
          : openCharts(File('$files/$file').readAsBytesSync()).first;
      final session = ChartSession(
        opened,
        title: opened.chart.title.isEmpty ? name : opened.chart.title,
      );
      await tester.pumpWidget(
        RepaintBoundary(
          key: const Key('shot'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: appTheme(brightness),
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            home: ChartScreen(session: session),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await steps(tester, session, (part) => shoot(tester, '${name}_$part'));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));
      session.dispose();
    });
  }

  const phone = Size(360, 740), desktop = Size(1280, 760);
  look('chart_a_phone', 'chart_a.oxs', phone, 2, (tester, session, shot) async {
    await shot('1_start');
    // A rare colour, light if possible.
    final palette = session.chart.palette;
    final pale =
        [
          for (var i = 0; i < palette.length; i++)
            if (session.counts[i].all.full < 60) i,
        ]..sort(
          (a, b) => (palette[b].color & 0xff00) - (palette[a].color & 0xff00),
        );
    session.toggleHighlight(pale.first + 1);
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    await shot('2_highlight');
    await tester.tap(find.byIcon(Icons.near_me_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 200));
    await shot('3_next');
    await tester.pump(const Duration(seconds: 4));
    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    await shot('4_view');
  });
  look('chart_a_desktop', 'chart_a.oxs', desktop, 1, (
    tester,
    session,
    shot,
  ) async {
    await shot('1_start');
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
    }
    await tester.tapAt(const Offset(800, 400));
    await tester.pumpAndSettle();
    await shot('2_zoom');
    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    await shot('3_view');
  });
  look('piggies_phone', 'other programs/Piggies.oxs', phone, 2, (
    tester,
    session,
    shot,
  ) async {
    await shot('1_start');
    for (final layers in LayerView.values) {
      session.look = session.look.copyWith(layers: layers);
      await tester.pumpAndSettle();
      await shot('2_${layers.name}');
    }
  });
  look('stitches_phone', 'stitches test.bizzilla', phone, 2, (
    tester,
    session,
    shot,
  ) async {
    await shot('1_start');
    for (final layers in LayerView.values) {
      session.look = session.look.copyWith(layers: layers);
      for (var i = 0; i < 1; i++) {
        await tester.tap(find.byIcon(Icons.add));
        await tester.pumpAndSettle();
      }
      final chart = session.chart;
      if (chart.partCells.isNotEmpty) {
        final cell = chart.partCells.first;
        session.selected = (cell % chart.width, cell ~/ chart.width);
      }
      await tester.pumpAndSettle();
      await shot('2_${layers.name}');
    }
    await tester.tap(find.byIcon(Icons.format_list_bulleted));
    await tester.pumpAndSettle();
    await shot('3_threads');
  });
  look('kinds', 'kinds', const Size(400, 640), 2, (
    tester,
    session,
    shot,
  ) async {
    Future<void> with_(String name, ChartLook look) async {
      session.look = look;
      await tester.pumpAndSettle();
      await shot(name);
    }

    const plain = ChartLook(showMap: false);
    await with_('1', plain);
    await with_('2_symbols', plain.copyWith(squares: SquareStyle.symbols));
    await with_('3_highlight', plain.copyWith(highlighted: {4}));
    await with_(
      '4_gray',
      plain.copyWith(
        highlighted: {1},
        rest: RestStyle.gray,
        highlightColor: 0x76ff03,
      ),
    );
    await with_(
      '5_hidden',
      plain.copyWith(highlighted: {2}, rest: RestStyle.hidden),
    );
    await with_(
      '6_over',
      plain.copyWith(
        layers: LayerView.linesOverCrosses,
        lineColors: LineColors.bright,
      ),
    );
  });
  look(
    'it_small',
    'other programs/Piggies.oxs',
    const Size(320, 480),
    2,
    locale: const Locale('it'),
    text: 2,
    brightness: Brightness.dark,
    (tester, session, shot) async {
      session.toggleHighlight(1);
      session.selected = (20, 20);
      await tester.pumpAndSettle(const Duration(milliseconds: 200));
      await shot('1');
      session.selected = null;
      await tester.pumpAndSettle();
      await shot('2');
      await tester.tap(find.byIcon(Icons.format_list_bulleted));
      await tester.pumpAndSettle();
      await shot('3');
      await tester.tap(find.byIcon(Icons.close).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.pin_drop_outlined));
      await tester.pumpAndSettle();
      await shot('4');
    },
  );
  look('side', 'other programs/Piggies.oxs', const Size(740, 340), 2, (
    tester,
    session,
    shot,
  ) async {
    session.toggleHighlight(1);
    session.selected = (20, 20);
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    await shot('1');
    await tester.tap(find.byIcon(Icons.format_list_bulleted));
    await tester.pumpAndSettle();
    await shot('2');
  });

  testWidgets('home', (tester) async {
    if (only.isNotEmpty && !only.split(' ').contains('home')) return;
    tester.view.physicalSize = phone * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const RepaintBoundary(key: Key('shot'), child: LabraApp()),
    );
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/icon.png'),
        tester.element(find.byType(Scaffold)),
      ),
    );
    await tester.pumpAndSettle();
    await shoot(tester, 'home');
  });
}
