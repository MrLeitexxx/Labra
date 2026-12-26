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
import 'package:labra/chart/chart_view.dart';
import 'package:labra/chart/tool.dart';
import 'package:labra/chart/view_position.dart';
import 'package:labra/chart/chart_look.dart';
import 'package:labra/chart/chart_session.dart';
import 'package:labra/l10n/app_localizations.dart';
import 'package:labra/screens/chart_screen.dart';
import 'package:labra/screens/check_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../tool/test_files.dart';
import '../test/helpers.dart';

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
      // The overview waits for quick changes to end.
      await tester.pump(const Duration(milliseconds: 120));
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
          : openCharts(testFile(files, file).readAsBytesSync()).first;
      final session = ChartSession(
        MarkHistory(opened.marks),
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

  ViewPosition position(WidgetTester tester) =>
      tester.widget<ChartView>(find.byType(ChartView)).position;

  /// Marks a few places around [x] and [y], as after some evenings.
  void stitchSome(ChartSession session, int x, int y) {
    final chart = session.chart;
    List<int> square(int x, int y, int width, int height) => [
      for (var row = y; row < y + height; row++)
        for (var column = x; column < x + width; column++)
          ...chart.stitchesIn(row * chart.width + column),
    ];
    session
      ..markAll(square(x - 6, y - 8, 9, 7), Mark.done)
      ..markAll(square(x - 6, y - 1, 4, 3), Mark.done)
      ..markAll(square(x + 1, y + 1, 1, 1), Mark.mistake)
      ..markAll(square(x + 3, y - 4, 1, 1), Mark.parkedTopLeft)
      ..markAll(square(x + 4, y + 2, 1, 1), Mark.parkedBottomRight);
  }

  look('marks_phone', 'chart_a.oxs', phone, 2, (tester, session, shot) async {
    final x = session.chart.width ~/ 2, y = session.chart.height ~/ 2;
    stitchSome(session, x, y);
    session.tool = Tool.mark;
    position(tester).animateTo(Offset(x + 0.5, y + 0.5), 22);
    await tester.pumpAndSettle();
    for (final done in DoneStyle.values) {
      session.look = session.look.copyWith(done: done);
      await tester.pumpAndSettle();
      await shot('1_${done.name}');
    }
    session
      ..look = session.look.copyWith(done: DoneStyle.faded)
      ..tool = Tool.connected
      ..tap(
        session.chart.stitchesIn((y + 4) * session.chart.width + x).first,
        Offset(x + 0.5, y + 4.5),
      );
    await tester.pumpAndSettle();
    await shot('2_connected');
    session
      ..tool = Tool.area
      ..selectArea(Rect.fromLTWH(x - 5, y - 3, 9, 8));
    await tester.pumpAndSettle();
    await shot('3_area');
    session.tool = Tool.move;
    await tester.tap(find.byTooltip('More tools'));
    await tester.pumpAndSettle();
    await shot('4_tools');
    await tester.tap(find.text('Protect done stitches'), warnIfMissed: false);
    await tester.pumpAndSettle();
    session.toggleHighlight(3);
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    await shot('5_highlight');
    session.clearHighlight();
    await tester.tap(find.byTooltip('Parked threads and mistakes'));
    await tester.pumpAndSettle();
    await shot('6_places');
  });
  look('picker', 'kinds', phone, 2, (tester, session, shot) async {
    session.tool = Tool.mark;
    final chart = session.chart;
    final cell = chart.partCells.firstWhere((cell) => cell ~/ chart.width == 7);
    session.markAll([chart.stitchesIn(cell).first], Mark.done);
    final at = Offset(cell % chart.width + 0.5, cell ~/ chart.width + 0.5);
    Offset onScreen() =>
        tester.getTopLeft(find.byType(ChartView)) +
        ChartView.rulerSize.bottomRight(Offset.zero) +
        position(tester).toView(at);
    await tester.tapAt(onScreen());
    await tester.pumpAndSettle();
    await shot('1');
    await tester.tap(find.text('Cancel'));
    session.tool = Tool.park;
    await tester.pumpAndSettle();
    await tester.tapAt(onScreen());
    await tester.pumpAndSettle();
    await shot('2');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });
  look('marks_desktop', 'chart_a.oxs', desktop, 1, (
    tester,
    session,
    shot,
  ) async {
    final x = session.chart.width ~/ 2, y = session.chart.height ~/ 2;
    stitchSome(session, x, y);
    session.tool = Tool.area;
    position(tester).animateTo(Offset(x + 0.5, y + 0.5), 30);
    session.selectBlock(Offset(x + 0.5, y + 0.5));
    await tester.pumpAndSettle();
    await shot('1');
    await tester.tap(find.byTooltip('Parked threads and mistakes'));
    await tester.pumpAndSettle();
    await shot('2');
  });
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
  look('flosscross', 'fcjson test.fcjson', const Size(700, 400), 2, (
    tester,
    session,
    shot,
  ) async {
    session.look = session.look.copyWith(showMap: false);
    for (final (name, center, scale) in const [
      ('1', Offset(53, 21), 30.0),
      ('2', Offset(92, 20), 30.0),
      ('3', Offset(20, 31), 30.0),
      ('4', Offset(17, 60), 14.0),
    ]) {
      position(tester).animateTo(center, scale);
      await tester.pumpAndSettle();
      await shot(name);
    }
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
    await with_('7_beads', plain.copyWith(layers: LayerView.beads));
    await with_(
      '8_beads_over',
      plain.copyWith(layers: LayerView.beadsOverCrosses),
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
      await tester.tap(find.text('Annulla'));
      session
        ..clearHighlight()
        ..tool = Tool.area
        ..markAll([for (var i = 0; i < 2000; i++) i], Mark.done)
        ..selectArea(const Rect.fromLTWH(0, 0, 60, 60));
      await tester.pumpAndSettle();
      await shot('5');
      await tester.tap(find.byTooltip('Altri strumenti'));
      await tester.pumpAndSettle();
      await shot('6');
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
    session.selected = null;
    await tester.pumpAndSettle();
    await shot('2');
    session
      ..clearHighlight()
      ..markAll([for (var i = 0; i < 2000; i++) i], Mark.done)
      ..tool = Tool.area
      ..selectArea(const Rect.fromLTWH(0, 0, 60, 60));
    await tester.pumpAndSettle();
    await shot('3');
    await tester.tap(find.byIcon(Icons.format_list_bulleted));
    await tester.pumpAndSettle();
    await shot('4');
  });

  for (final (name, file, size, locale, text) in [
    ('check_pat', 'PCStitch/5.pat', phone, 'en', 1.0),
    ('check_xsd', 'Вишивка.xsd', phone, 'en', 1.0),
    ('check_specials', 'other programs/specials.xsd', phone, 'en', 1.0),
    ('check_desktop', 'other programs/piggies.xsd', desktop, 'en', 1.0),
    ('check_it', 'other programs/specials.xsd', Size(320, 480), 'it', 2.0),
  ]) {
    testWidgets(name, (tester) async {
      if (only.isNotEmpty && !only.split(' ').contains(name)) return;
      tester.view.physicalSize = size * 2;
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = text;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final opened = openCharts(testFile(files, file).readAsBytesSync()).first;
      final title = opened.chart.title;
      await tester.pumpWidget(
        RepaintBoundary(
          key: const Key('shot'),
          child: inApp(
            CheckScreen(
              opened: opened,
              title: title.isEmpty ? name : title,
              onStart: () {},
            ),
            locale: Locale(locale),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await shoot(tester, '${name}_1');
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      await shoot(tester, '${name}_2');
    });
  }

  // Everything about a project: threads, what to buy, progress, corrections.
  for (final (name, size, locale, text, brightness) in const [
    ('project_phone', phone, 'en', 1.0, Brightness.light),
    ('project_desktop', desktop, 'en', 1.0, Brightness.dark),
    ('project_small', Size(320, 480), 'it', 2.0, Brightness.dark),
  ]) {
    look(
      name,
      'chart_a.oxs',
      size,
      2,
      locale: Locale(locale),
      text: text,
      brightness: brightness,
      (tester, session, shot) async {
        final texts = AppLocalizations.of(
          tester.element(find.byType(ChartScreen)),
        );
        final chart = session.chart;
        final stitches = [
          for (var i = 0; i < chart.numberCount; i++)
            if (chart.colorOf(i) > 0) i,
        ];
        var at = 0;
        for (final (day, count) in const [
          (40, 300), (24, 180), (20, 12), (17, 420), (11, 95), (10, 260), //
          (6, 1204), (3, 77), (1, 340), (0, 150),
        ]) {
          session.history
            ..begin(Mark.done, DateTime.now().subtract(Duration(days: day)))
            ..add(stitches.skip(at).take(count))
            ..end();
          at += count;
        }
        Future<void> menu(String text) async {
          await tester.tap(find.byTooltip(texts.moreForProject));
          await tester.pumpAndSettle();
          if (text == texts.whatToBuy) await shot('1_menu');
          await tester.tap(find.text(text));
          await tester.pumpAndSettle();
        }

        Future<void> back() async {
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
        }

        if (find.byTooltip(texts.threads).evaluate().isNotEmpty) {
          await tester.tap(find.byTooltip(texts.threads));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.byTooltip(texts.sortThreads));
        await tester.pumpAndSettle();
        await shot('2_order');
        await tester.tap(find.text(texts.orderNearlyDone));
        await tester.pumpAndSettle();
        await shot('3_threads');
        await tester.tap(find.byIcon(Icons.info_outline).first);
        await tester.pumpAndSettle();
        await shot('4_thread');
        await tester.ensureVisible(find.text(texts.replace));
        await tester.pumpAndSettle();
        await tester.tap(find.text(texts.replace));
        await tester.pumpAndSettle();
        await shot('5_replace');
        await tester.tap(find.byType(ListTile).first);
        await tester.pumpAndSettle();
        await shot('6_replaced');
        await tester.tap(find.text(texts.close));
        await tester.pumpAndSettle();
        if (find.byTooltip(texts.close).evaluate().isNotEmpty) {
          await tester.tap(find.byTooltip(texts.close));
          await tester.pumpAndSettle();
        }
        await menu(texts.whatToBuy);
        await shot('7_needs');
        await back();
        await menu(texts.progressTitle);
        await shot('8_progress');
        await tester.drag(find.byType(ListView), const Offset(0, -420));
        await tester.pumpAndSettle();
        await shot('9_calendar');
        await back();
        position(tester).animateTo(
          Offset(chart.width / 2, chart.height / 2),
          size.width < 600 ? 34 : 40,
        );
        await tester.pumpAndSettle();
        await menu(texts.correctChart);
        final middle = tester.getCenter(find.byType(ChartView));
        await tester.tapAt(middle);
        await tester.tap(find.byTooltip(texts.stitchThreeQuarter));
        await tester.tapAt(middle + const Offset(60, 10));
        await tester.tap(find.byTooltip(texts.stitchBack));
        await tester.pump();
        await tester.tapAt(middle + const Offset(-80, -40));
        await tester.pump();
        await tester.tapAt(middle + const Offset(80, -40));
        await tester.pumpAndSettle();
        await shot('a_correct');
        await back();
        await shot('b_after');
      },
    );
  }

  for (final (name, size, locale, text) in [
    ('home', phone, 'en', 1.0),
    ('home_it', const Size(320, 480), 'it', 2.0),
  ]) {
    testWidgets(name, (tester) async {
      if (only.isNotEmpty && !only.split(' ').contains(name)) return;
      tester.view.physicalSize = size * 2;
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.localesTestValue = [Locale(locale)];
      tester.platformDispatcher.textScaleFactorTestValue = text;
      if (locale == 'it') {
        tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      }
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final data = await newData(tester);
      Future<void> show(String part) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          RepaintBoundary(
            key: const Key('shot'),
            child: LabraApp(data: data),
          ),
        );
        await waitFor(tester, find.byIcon(Icons.folder_open));
        await tester.runAsync(
          () => precacheImage(
            const AssetImage('assets/icon.png'),
            tester.element(find.byType(Scaffold)),
          ),
        );
        await tester.pumpAndSettle();
        await shoot(tester, '${name}_$part');
      }

      await show('1');
      for (final (i, (title, part)) in [
        ('Cottage', 0.0),
        ('Three Little Piggies', 0.347),
        ('A very long name for a really large pattern of a cottage', 1.0),
      ].indexed) {
        final marks = Marks(smallChart());
        final all = marks.chart.numberCount;
        marks.put(
          [
            for (var i = 0; i < 40 * 40; i++)
              if (marks.chart.stitchesIn(i).isNotEmpty) i,
            for (var i = marks.chart.firstPart; i < all; i++) i,
          ].take((26 * part).round()),
          Mark.done,
          when: DateTime.now(),
        );
        await tester.runAsync(
          () => data.store.create(
            LabraProject(id: 'p$i', title: title, marks: marks),
          ),
        );
      }
      await tester.runAsync(
        () => data.store.setStatus('p1', ProjectStatus.paused),
      );
      await show('2');
      await tester.tap(find.byIcon(Icons.more_vert).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(locale == 'it' ? 'Stato' : 'Status'));
      await tester.pumpAndSettle();
      await shoot(tester, '${name}_4');
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.more_vert).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(locale == 'it' ? 'Elimina' : 'Delete'));
      await tester.pumpAndSettle();
      await shoot(tester, '${name}_3');
      await closeApp(tester, data);
    });
  }
}
