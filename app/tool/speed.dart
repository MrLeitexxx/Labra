/// Moves and zooms a chart by itself, and measures how long each frame takes.
/// `packages/chart_files/tool/make_big_chart.dart` makes a chart for this.
/// From the folder `app`:
///
///     LABRA_CHART=<chart> LABRA_REPORT=<text file> \
///       flutter run --profile -d windows -t tool/speed.dart
///
/// With `LABRA_PARTS=1`, it measures crosses, lines and others apart. With
/// `LABRA_PICTURES=<folder>`, it makes pictures instead.
library;

import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:labra/app.dart';
import 'package:labra/chart/chart_editor.dart';
import 'package:labra/chart/chart_look.dart';
import 'package:labra/chart/chart_session.dart';
import 'package:labra/chart/chart_view.dart';
import 'package:labra/chart/tool.dart';
import 'package:labra/chart/view_position.dart';
import 'package:labra/l10n/app_localizations.dart';
import 'package:labra/saving/project_store.dart';
import 'package:labra/screens/chart_screen.dart';
import 'package:labra/widgets/thread_list.dart' show ThreadOrder;
import 'package:material_ui/material_ui.dart';

final _report = StringBuffer();
final _timings = <FrameTiming>[];

void save() =>
    File(Platform.environment['LABRA_REPORT']!)
        .writeAsStringSync(_report.toString());

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    _report.writeln('$details');
    save();
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    _report.writeln('$error\n$stack');
    save();
    exit(1);
  };
  final watch = Stopwatch()..start();
  final bytes = File(Platform.environment['LABRA_CHART']!).readAsBytesSync();
  final opened = openCharts(bytes).first;
  _report.writeln('Opened in ${watch.elapsedMilliseconds} ms');
  watch.reset();
  // Saves as the app does, but in a folder of its own.
  final folder = Directory.systemTemp.createTempSync('labra_speed');
  final store = ProjectStore(folder.path);
  await store.create(
    LabraProject(id: 'speed', title: 'Speed', marks: opened.marks),
  );
  _report.writeln('Created in ${watch.elapsedMilliseconds} ms');
  watch.reset();
  final project = await store.open('speed');
  _report.writeln('Opened as a project in ${watch.elapsedMilliseconds} ms');
  watch.reset();
  final session = ChartSession(
    project.history,
    title: 'Speed',
    record: project.record,
  );
  _report.writeln('Prepared in ${watch.elapsedMilliseconds} ms');
  SchedulerBinding.instance.addTimingsCallback(_timings.addAll);
  final shot = GlobalKey();
  runApp(
    RepaintBoundary(
      key: shot,
      child: MaterialApp(
        theme: appTheme(Brightness.light),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: ChartScreen(session: session),
      ),
    ),
  );
  await Future<void>.delayed(const Duration(seconds: 2));
  save();
  late final ViewPosition position;
  void find(Element element) {
    if (element.widget case final ChartView view) {
      position = view.position;
    } else {
      element.visitChildren(find);
    }
  }

  WidgetsBinding.instance.rootElement!.visitChildren(find);
  final size = position.chartSize;
  _report.writeln(
    '${size.width.toInt()} x ${size.height.toInt()}, view '
    '${position.viewSize}, ${PlatformDispatcher.instance.views.first.devicePixelRatio} '
    'pixels per point',
  );

  /// Calls [move] for each frame, with a time from 0 to 1.
  Future<void> scene(String name, void Function(double t) move) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _timings.clear();
    final clock = Stopwatch()..start();
    while (clock.elapsedMilliseconds < 2000) {
      move(clock.elapsedMilliseconds / 2000);
      await SchedulerBinding.instance.endOfFrame;
    }
    // Timings come in groups, up to a second later.
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    String times(Duration Function(FrameTiming) of) {
      final all = [for (final t in _timings) of(t).inMicroseconds / 1000]
        ..sort();
      String at(double part) =>
          all[((all.length - 1) * part).round()].toStringAsFixed(1);
      return '${at(0.5)} / ${at(0.9)} / ${at(1)}'.padRight(22);
    }

    _report.writeln(
      '${name.padRight(34)} ${times((t) => t.buildDuration)} '
      '${times((t) => t.rasterDuration)} ${_timings.length} frames',
    );
    save();
  }

  Offset around(double t) => Offset(
    size.width * (0.5 + 0.35 * cos(2 * pi * t)),
    size.height * (0.5 + 0.35 * sin(2 * pi * t)),
  );
  final middle = position.viewSize.center(Offset.zero);
  void goAround(double t, double scale) =>
      position.hold(around(t), middle, scale);

  _report.writeln(
    '${'Median / 90% / slowest, in ms'.padRight(34)} '
    '${'preparing'.padRight(22)} drawing',
  );
  // Pictures instead of times.
  if (Platform.environment['LABRA_PICTURES'] case final folder?) {
    for (final (i, scale) in [
      position.fitted,
      3.0,
      7.0,
      9.0,
      20.0,
      80.0,
    ].indexed) {
      position.hold(size.center(Offset.zero), middle, scale);
      session.look = session.look.copyWith(highlighted: i.isEven ? {} : {1});
      await Future<void>.delayed(const Duration(milliseconds: 600));
      final boundary =
          shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.5);
      final bytes = await image.toByteData(format: ImageByteFormat.png);
      File('$folder/real_$i.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    }
    exit(0);
  }
  if (Platform.environment['LABRA_PARTS'] != null) {
    const none = ChartLook(showMap: false, showOrnaments: false);
    for (final scale in [2.0, 9.0]) {
      void go(double t) => goAround(t, scale);
      session.look = none.copyWith(layers: LayerView.crosses, showParts: false);
      await scene('Crosses', go);
      session.look = none.copyWith(layers: LayerView.crosses);
      await scene('+ parts', go);
      session.look = none.copyWith(
        layers: LayerView.crosses,
        showOrnaments: true,
      );
      await scene('+ parts and knots', go);
      session.look = none;
      await scene('+ parts and lines', go);
      session.look = none.copyWith(layers: LayerView.lines);
      await scene('Only lines', go);
      session.look = none.copyWith(layers: LayerView.crosses, showMap: true);
      await scene('Crosses and map without lines', go);
    }
    exit(0);
  }
  await scene('Move, far (2)', (t) => goAround(t, 2));
  await scene('Move, half way (6)', (t) => goAround(t, 6));
  await scene('Move, smallest symbols (9)', (t) => goAround(t, 9));
  await scene('Move, close (24)', (t) => goAround(t, 24));
  await scene('Move, very close (80)', (t) => goAround(t, 80));
  await scene('Slow move, smallest symbols (9)', (t) => goAround(t / 40, 9));
  await scene(
    'Zoom in and out',
    (t) => position.hold(around(0.1), middle, 0.6 * pow(150, sin(pi * t))),
  );
  session.look = session.look.copyWith(highlighted: {40});
  await scene('Highlight, all on screen', (t) {
    position.hold(size.center(Offset.zero), middle, 0.6 + t / 20);
  });
  await scene('Highlight, move, far (2)', (t) => goAround(t, 2));
  await scene('Highlight, move (9)', (t) => goAround(t, 9));
  await scene('Fading slider', (t) {
    session.look = session.look.copyWith(fading: 0.2 + 0.7 * t);
  });
  session.look = const ChartLook(layers: LayerView.lines);
  await scene('Backstitch only, far (2)', (t) => goAround(t, 2));

  session.look = const ChartLook(highlighted: {40});
  watch.reset();
  final from = size.center(Offset.zero);
  for (var i = 0; i < 10; i++) {
    session.finder!.next((
      x: from.dx,
      y: from.dy,
    ), visible: const Area(400, 400, 440, 440));
  }
  _report.writeln('Next takes ${watch.elapsedMilliseconds / 10} ms');

  // Marking. A finger that draws lines over everything.
  session.look = const ChartLook();
  Future<void> marking(String name, double scale) async {
    position.hold(size.center(Offset.zero), middle, scale);
    final view = position.visible;
    Offset at(double t) => Offset(
      view.left + view.width * (0.5 + 0.45 * sin(40 * t)),
      view.top + view.height * (0.05 + 0.9 * t),
    );
    session
      ..tool = Tool.mark
      ..startDrag(at(0), scale: scale);
    await scene(name, (t) => session.dragTo(at(t)));
    session.endDrag();
  }

  await marking('Mark, close (24)', 24);
  await marking('Mark, smallest symbols (9)', 9);
  await marking('Mark, far (2)', 2);
  session.look = const ChartLook(highlighted: {40});
  await marking('Mark a highlighted colour (9)', 9);
  session.look = const ChartLook();
  void time(String name, void Function() action) {
    watch.reset();
    action();
    _report.writeln('$name takes ${watch.elapsedMicroseconds / 1000} ms');
  }

  final number = session.chart.full.indexWhere((color) => color > 0);
  session.tool = Tool.mark;
  time('One tap', () => session.tap(number, Offset.zero));
  time('Undo', session.undo);
  final all = [for (var i = 0; i < session.chart.numberCount; i++) i];
  time('Marking everything', () => session.markAll(all, Mark.done));
  await scene('After marking everything', (t) => goAround(t, 9));
  time('Undoing that', session.undo);
  final editor = ChartEditor(session);
  final corner = Offset(size.width / 2 + 0.3, size.height / 2 + 0.3);
  time('Correcting a cross', () => editor.place(corner));
  editor.tool = EditTool.threeQuarter;
  time('Correcting a part', () => editor.place(corner));
  await scene('After a correction', (t) => goAround(t, 9));
  time('Undoing a correction', editor.undo);
  watch.reset();
  await project.changeChart(session.history);
  _report.writeln('Saving a correction takes ${watch.elapsedMilliseconds} ms');
  time('What to buy', () {
    needsOf(session.marks, const StitchingStyle(countPerInch: 14));
  });
  time('Progress', () => Progress.of(session.marks, DateTime.now()));
  for (final order in ThreadOrder.values) {
    time('Threads, ${order.name}', () => order.of(session));
  }
  time('Starting to save', project.save);
  watch.reset();
  await project.save();
  _report.writeln('Saving takes ${watch.elapsedMilliseconds} ms');
  await project.close();
  await store.finish();
  folder.deleteSync(recursive: true);
  save();
  exit(0);
}
