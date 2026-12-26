import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/app.dart';
import 'package:labra/app_data.dart';
import 'package:labra/chart/chart_look.dart';
import 'package:labra/chart/tool.dart';
import 'package:labra/chart/view_position.dart';
import 'package:labra/chart/chart_view.dart';
import 'package:labra/files/incoming_files.dart';
import 'package:labra/screens/chart_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

final class _File extends PlatformFile {
  _File(this.name, this._bytes);

  @override
  final String name;
  final Uint8List _bytes;

  @override
  Future<Uint8List> readAsBytes() async => _bytes;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Stands in for the windows of the system.
class _Windows extends FilePickerPlatform {
  _File? chosen;

  /// The name and the content of what was saved last.
  (String, Uint8List)? saved;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => chosen;

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileSaving,
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    saved = (fileName, bytes);
    return Uri.file('/somewhere/$fileName');
  }
}

/// Ten red stitches above ten blue ones.
final _boat = _File(
  'boat.oxs',
  utf8.encode('''
<chart>
  <properties charttitle="Boat" chartwidth="10" chartheight="2"/>
  <palette>
    <palette_item index="0" number="cloth" color="FFFFFF"/>
    <palette_item index="1" number="DMC 321" name="Red" color="C72B3B" symbol="1"/>
    <palette_item index="2" number="DMC 820" name="Blue" color="0E365C" symbol="2"/>
  </palette>
  <fullstitches>
    ${[for (var x = 0; x < 20; x++) '<stitch x="${x % 10}" y="${x ~/ 10}" palindex="${x ~/ 10 + 1}"/>'].join('\n')}
  </fullstitches>
</chart>'''),
);

void main() {
  late _Windows windows;
  setUp(() => FilePickerPlatform.instance = windows = _Windows());

  /// Starts the app. With [data], it's not the first time.
  Future<AppData> start(
    WidgetTester tester, {
    AppData? data,
    Size size = const Size(360, 740),
    double textScale = 1,
  }) async {
    useScreen(tester, size, textScale: textScale);
    final app = data ?? await newData(tester);
    await tester.pumpWidget(LabraApp(data: app));
    await waitFor(tester, find.byIcon(Icons.folder_open));
    return app;
  }

  /// Opens a new chart from the first screen.
  Future<void> openBoat(WidgetTester tester) async {
    windows.chosen = _boat;
    await tester.tap(find.byIcon(Icons.folder_open));
    await waitForChart(tester);
  }

  ChartScreen screen(WidgetTester tester) =>
      tester.widget(find.byType(ChartScreen));

  /// Goes to the list, and waits until it shows [expected].
  Future<void> goBack(WidgetTester tester, Finder expected, [int n = 1]) async {
    await tester.pageBack();
    await waitUntil(
      tester,
      () =>
          find.byType(ChartScreen).evaluate().isEmpty &&
          expected.evaluate().length == n,
    );
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String action) async {
    await tester.tap(find.byTooltip('Options for Boat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(action));
    await tester.pumpAndSettle();
  }

  testWidgets('starts, and shows the licence', (tester) async {
    final data = await start(tester);
    expect(find.text(appName), findsOneWidget);
    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pumpAndSettle();
    expect(find.textContaining('General Public License'), findsOneWidget);
    await closeApp(tester, data);
  });

  testWidgets('goes on where the user stopped, also after a new start', (
    tester,
  ) async {
    var data = await start(tester);
    await openBoat(tester);
    var session = screen(tester).session;
    session
      ..tool = Tool.mark
      ..markAll([0, 1, 2], Mark.done)
      ..look = session.look.copyWith(
        layers: LayerView.crosses,
        highlighted: {2},
        done: DoneStyle.crossed,
      )
      ..isLocked = true;
    final position = tester.widget<ChartView>(find.byType(ChartView)).position;
    position.animateTo(const Offset(7, 1), 50);
    await tester.pumpAndSettle();
    await goBack(tester, find.textContaining('15% done'));
    expect(find.text('Boat'), findsOneWidget);
    await closeApp(tester, data);

    data = await start(
      tester,
      data: await tester.runAsync(() => AppData.load(data.store.folder)),
    );
    await tester.tap(find.text('Boat'));
    await waitForChart(tester);
    session = screen(tester).session;
    expect(session.progress, (3, 20));
    expect(session.canUndo, isTrue);
    expect(session.tool, Tool.mark);
    expect(session.isLocked, isTrue);
    expect(session.look.layers, LayerView.crosses);
    expect(session.look.highlighted, {2});
    expect(session.look.done, DoneStyle.crossed);
    final ViewPosition(:center, :scale) = tester
        .widget<ChartView>(find.byType(ChartView))
        .position;
    expect((center, scale), (const Offset(7, 1), 50.0));
    session.undo();
    await goBack(tester, find.textContaining('0% done'));
    await closeApp(tester, data);
  });

  testWidgets('the look goes to other charts too, but not the colour', (
    tester,
  ) async {
    final data = await start(tester);
    await openBoat(tester);
    final session = screen(tester).session;
    session.look = session.look.copyWith(
      squares: SquareStyle.symbols,
      highlighted: {1},
    );
    await goBack(tester, find.text('Boat'));
    windows.chosen = _File(
      'small.labra',
      LabraProject(
        id: LabraProject.newId(),
        title: 'Small',
        marks: Marks(smallChart()),
      ).encode(),
    );
    await tester.tap(find.byIcon(Icons.folder_open));
    await waitForChart(tester);
    final look = screen(tester).session.look;
    expect(look.squares, SquareStyle.symbols);
    expect(look.highlighted, isEmpty);
    await goBack(tester, find.byType(LinearProgressIndicator), 2);
    await closeApp(tester, data);
  });

  testWidgets('notices a chart that the user has already', (tester) async {
    final data = await start(tester);
    await openBoat(tester);
    screen(tester).session.markAll([0, 1], Mark.done);
    await goBack(tester, find.text('Boat'));

    await tester.tap(find.byIcon(Icons.folder_open));
    await waitFor(tester, find.text('You already have this chart'));
    expect(find.textContaining('“Boat”, with 10% done'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await waitForChart(tester);
    expect(screen(tester).session.progress, (2, 20));
    await goBack(tester, find.text('Boat'));

    await tester.tap(find.byIcon(Icons.folder_open));
    await waitFor(tester, find.text('You already have this chart'));
    await tester.tap(find.text('New project'));
    await waitForChart(tester);
    expect(screen(tester).session.progress, (0, 20));
    await goBack(tester, find.text('Boat'), 2);
    await closeApp(tester, data);
  });

  testWidgets('keeps corrections, other threads and what the user says', (
    tester,
  ) async {
    final data = await start(tester);
    await openBoat(tester);
    Future<void> menu(String name) async {
      await tester.tap(find.byTooltip('More for this project'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
    }

    // A stitch that the file has in the wrong colour.
    screen(tester).session.markAll([0, 19], Mark.done);
    await menu('Correct the chart');
    final view = tester.widget<ChartView>(find.byType(ChartView));
    await tester.tapAt(
      tester.getTopLeft(find.byType(ChartView)) +
          ChartView.rulerSize.bottomRight(Offset.zero) +
          view.position.toView(const Offset(9.5, 1.5)),
    );
    await tester.pump();
    expect(view.session.chart.full[19], 1);
    await tester.binding.handlePopRoute();
    await waitFor(tester, find.byType(ChartScreen));
    expect(screen(tester).session.chart.full[19], 1);
    await tester.pumpAndSettle();
    screen(tester).session.markAll([5], Mark.done);

    await tester.tap(find.byTooltip('Threads'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('About DMC 820'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use another thread'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '824');
    await tester.pumpAndSettle();
    await tester.tap(find.text('DMC 824'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    screen(tester).session.markAll([6], Mark.done);

    await menu('What to buy');
    await tester.tap(find.byType(DropdownButtonFormField<double>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('18').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await goBack(tester, find.textContaining('In progress · 20% done'));

    await choose(tester, 'Status');
    await tester.tap(find.text('Paused'));
    await waitFor(tester, find.textContaining('Paused · 20% done'));
    await waitFor(tester, find.byType(Image));
    await closeApp(tester, data);

    await start(tester, data: data);
    await tester.tap(find.text('Boat'));
    await waitForChart(tester);
    final session = screen(tester).session;
    expect(session.chart.full[19], 1);
    expect(session.chart.palette[1].code, 'DMC 824');
    expect(session.chart.palette[1].original!.code, 'DMC 820');
    for (final number in [0, 5, 6, 19]) {
      expect(session.marks.isDone(number), isTrue);
    }
    expect(screen(tester).project!.details.countPerInch, 18);
    await goBack(tester, find.textContaining('Paused'));
    await closeApp(tester, data);
  });

  testWidgets('saves a copy that opens again with all marks', (tester) async {
    final data = await start(tester);
    await openBoat(tester);
    screen(tester).session.markAll([0, 1], Mark.done);
    await goBack(tester, find.text('Boat'));
    await choose(tester, 'Save a copy');
    await waitFor(tester, find.text('The copy is saved, with all your marks.'));
    final (name, bytes) = windows.saved!;
    expect(name, 'Boat.labra');
    final copy = LabraProject.decode(bytes);
    expect(copy.marks.isDone(1), isTrue);
    expect(copy.original!.name, 'boat.oxs');

    // As long as nothing changed, there is nothing to ask.
    windows.chosen = _File(name, bytes);
    Future<void> openCopy() async {
      await tester.tap(find.byIcon(Icons.folder_open));
      await tester.pump();
    }

    await openCopy();
    await waitForChart(tester);
    screen(tester).session.markAll([2, 3, 4], Mark.done);
    await goBack(tester, find.textContaining('25% done'));

    Future<void> chooseCopy(String which) async {
      await openCopy();
      await waitFor(tester, find.text('Which one do you want?'));
      await tester.ensureVisible(find.textContaining(which));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining(which));
    }

    await chooseCopy('Cancel');
    await tester.pumpAndSettle();
    expect(find.text('Which one do you want?'), findsNothing);
    expect(find.textContaining('25% done'), findsOneWidget);

    await chooseCopy('The one on this device');
    await waitForChart(tester);
    expect(screen(tester).session.progress, (5, 20));
    await goBack(tester, find.textContaining('25% done'));

    await chooseCopy('Keep both');
    await waitForChart(tester);
    expect(screen(tester).session.progress, (2, 20));
    await goBack(tester, find.text('Boat'), 2);
    expect(find.textContaining('25% done'), findsOneWidget);

    await chooseCopy('The copy you’re opening');
    await waitForChart(tester);
    expect(screen(tester).session.progress, (2, 20));
    expect(screen(tester).session.canUndo, isTrue);
    await goBack(tester, find.textContaining('10% done'), 2);
    await closeApp(tester, data);
  });

  testWidgets('saves the chart as OXS, with or without what is done', (
    tester,
  ) async {
    final data = await start(tester);
    await openBoat(tester);
    screen(tester).session.markAll([0, 1], Mark.done);
    await goBack(tester, find.text('Boat'));
    for (final (choice, done) in const [
      ('With what is done', 2),
      ('Only the chart', 0),
    ]) {
      windows.saved = null;
      await choose(tester, 'Save as OXS');
      await tester.tap(find.text(choice));
      await waitUntil(tester, () => windows.saved != null);
      final (name, bytes) = windows.saved!;
      expect(name, 'Boat.oxs');
      final opened = openCharts(bytes).single;
      expect(opened.chart.title, 'Boat');
      expect(
        [opened.marks.isDone(0), opened.marks.isDone(1)],
        [done > 0, done > 0],
      );
      expect(opened.marks.isDone(2), isFalse);
      await tester.pumpAndSettle();
    }
    await closeApp(tester, data);
  });

  testWidgets('has a pattern to practise on, only once', (tester) async {
    final data = await start(tester);
    await tester.tap(find.text('Open the sample pattern'));
    await waitForChart(tester);
    // No need to check it.
    screen(tester).session.markAll([25 * 46], Mark.done);
    await goBack(tester, find.text('Luzzu, to practise on'));
    await tester.tap(find.byTooltip('Help'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open the sample pattern'));
    await waitForChart(tester);
    expect(screen(tester).session.progress.$1, 1);
    await goBack(tester, find.text('Luzzu, to practise on'));
    await closeApp(tester, data);
  });

  group('a file from outside', () {
    /// As Windows and Android tell it.
    Future<void> send(WidgetTester tester, String method, [Object? value]) =>
        tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          'labra/files',
          const StandardMethodCodec().encodeMethodCall(
            MethodCall(method, value),
          ),
          (_) {},
        );

    testWidgets('opens at the start, and in place of another one', (
      tester,
    ) async {
      final folder = Directory.systemTemp.createTempSync('labra_files');
      addTearDown(() => folder.deleteSync(recursive: true));
      final path = '${folder.path}${Platform.pathSeparator}boat.oxs';
      File(path).writeAsBytesSync(await _boat.readAsBytes());
      final small = '${folder.path}${Platform.pathSeparator}small.labra';
      File(small).writeAsBytesSync(
        LabraProject(
          id: LabraProject.newId(),
          title: 'Small',
          marks: Marks(smallChart()),
        ).encode(),
      );

      useScreen(tester, const Size(360, 740));
      final data = await newData(tester);
      final files = IncomingFiles([path]);
      addTearDown(files.dispose);
      await tester.pumpWidget(LabraApp(data: data, files: files));
      await waitForChart(tester);
      expect(screen(tester).session.title, 'Boat');
      screen(tester).session.markAll([0], Mark.done);

      // With a panel open, and while the user corrects the chart.
      await tester.tap(find.byTooltip('More for this project'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Correct the chart'));
      await tester.pumpAndSettle();
      await send(tester, 'open', small);
      await waitUntil(
        tester,
        () =>
            find.byType(ChartScreen).evaluate().isNotEmpty &&
            screen(tester).session.title == 'Small',
      );
      await tester.pumpAndSettle();
      await goBack(tester, find.text('Small'));
      expect(find.text('Boat'), findsOneWidget);
      expect(find.textContaining(' 5% done'), findsOneWidget);
      expect(files.value, isNull);
      await closeApp(tester, data);
    });

    testWidgets('opens even if a screen is only about to come', (tester) async {
      useScreen(tester, const Size(360, 740));
      final data = await newData(tester);
      final files = IncomingFiles();
      addTearDown(files.dispose);
      await tester.pumpWidget(LabraApp(data: data, files: files));
      await waitFor(tester, find.byIcon(Icons.folder_open));
      Navigator.push(
        tester.element(find.byIcon(Icons.folder_open)),
        MaterialPageRoute<void>(builder: (_) => const Text('New')),
      ).ignore();
      files.value = IncomingFile('boat.oxs', _boat.readAsBytes);
      await waitForChart(tester);
      expect(screen(tester).session.title, 'Boat');
      expect(find.text('New', skipOffstage: false), findsNothing);
      await goBack(tester, find.text('Boat'));
      await closeApp(tester, data);
    });

    testWidgets('opens after one that is still being read', (tester) async {
      useScreen(tester, const Size(360, 740));
      final data = await newData(tester);
      final files = IncomingFiles();
      addTearDown(files.dispose);
      await tester.pumpWidget(LabraApp(data: data, files: files));
      await waitFor(tester, find.byIcon(Icons.folder_open));
      final small = LabraProject(
        id: LabraProject.newId(),
        title: 'Small',
        marks: Marks(smallChart()),
      ).encode();
      final slow = Completer<Uint8List>();
      files.value = IncomingFile('boat.oxs', () => slow.future);
      await tester.pump();
      files.value = IncomingFile('small.labra', () async => small);
      await tester.pump();
      slow.complete(await _boat.readAsBytes());
      await waitUntil(
        tester,
        () =>
            find.byType(ChartScreen).evaluate().isNotEmpty &&
            screen(tester).session.title == 'Small',
      );
      expect(files.value, isNull);
      await goBack(tester, find.text('Small'));
      await closeApp(tester, data);
    });

    testWidgets('that can’t be read says what to do', (tester) async {
      useScreen(tester, const Size(360, 740));
      final data = await newData(tester);
      final files = IncomingFiles();
      addTearDown(files.dispose);
      await tester.pumpWidget(LabraApp(data: data, files: files));
      await waitFor(tester, find.byIcon(Icons.folder_open));
      await send(tester, 'open', 'C:/nothing/here.oxs');
      await waitFor(tester, find.textContaining('save it on this device'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Open a chart'), findsOneWidget);
      await closeApp(tester, data);
    });

    testWidgets('from Android has its name and content', (tester) async {
      final bytes = await _boat.readAsBytes();
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('labra/files'),
        (call) async => {'name': 'shared.oxs', 'bytes': bytes},
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('labra/files'),
          null,
        ),
      );
      final files = IncomingFiles();
      addTearDown(files.dispose);
      await send(tester, 'ready');
      await tester.pump();
      expect(files.value!.name, 'shared.oxs');
      expect(await files.take()!.read(), bytes);
      expect(files.take(), isNull);
    });

    test('is only one of the arguments, and only a file', () {
      TestWidgetsFlutterBinding.ensureInitialized();
      expect(IncomingFiles().value, isNull);
      expect(IncomingFiles(['a', 'b']).value, isNull);
      expect(IncomingFiles([r'C:\a b\ċaqċaqa.oxs']).value!.name, 'ċaqċaqa.oxs');
    });
  });

  testWidgets('changes the name, and deletes after asking', (tester) async {
    final data = await start(tester);
    await openBoat(tester);
    await goBack(tester, find.text('Boat'));
    await choose(tester, 'Change the name');
    await tester.enterText(find.byType(TextField), '  A ship/boat ');
    await tester.tap(find.text('Save'));
    await waitFor(tester, find.text('A ship/boat'));
    expect(find.text('Boat'), findsNothing);

    await tester.tap(find.byTooltip('Options for A ship/boat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save a copy'));
    await waitUntil(tester, () => windows.saved != null);
    expect(windows.saved!.$1, 'A ship-boat.labra');

    for (final answer in ['Cancel', 'Delete']) {
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Options for A ship/boat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.textContaining('This also deletes your marks'), findsOne);
      await tester.tap(find.text(answer));
      await tester.pumpAndSettle();
      if (answer == 'Cancel') expect(find.text('A ship/boat'), findsOne);
    }
    await waitFor(tester, find.text(appName));
    expect(find.text('A ship/boat'), findsNothing);
    await closeApp(tester, data);
  });

  testWidgets('tells if a project was damaged', (tester) async {
    final data = await start(tester);
    await openBoat(tester);
    screen(tester).session.markAll([0, 1], Mark.done);
    await goBack(tester, find.text('Boat'));
    await waitUntil(
      tester,
      () =>
          Directory('${data.store.folder}/projects')
              .listSync(recursive: true)
              .any((file) => file.path.contains('copies')),
    );
    var isDone = false;
    data.store.finish().then((_) => isDone = true).ignore();
    await waitUntil(tester, () => isDone);
    final folder = Directory('${data.store.folder}/projects').listSync().single;
    final file = File('${folder.path}/project.labra');
    file.writeAsStringSync('nothing');
    await tester.tap(find.text('Boat'));
    await waitFor(tester, find.textContaining('so Labra opened its copy from'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await goBack(tester, find.text('Boat'));
    isDone = false;
    data.store.finish().then((_) => isDone = true).ignore();
    await waitUntil(tester, () => isDone);

    // Now without any good copy.
    file.writeAsStringSync('nothing');
    for (final copy in Directory('${folder.path}/copies').listSync()) {
      (copy as File).writeAsStringSync('nothing');
    }
    await tester.tap(find.text('Boat'));
    await waitFor(tester, find.text('This project can’t be opened'));
    expect(find.textContaining('Nothing was deleted'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Boat'), findsOneWidget);
    await closeApp(tester, data);
  });

  testWidgets('warns while marks can’t be saved, and saves the view before '
      'another app comes', (tester) async {
    final data = await start(tester);
    await openBoat(tester);
    final ChartScreen(:project, :session) = screen(tester);
    project!.onTrouble!(true);
    await tester.pumpAndSettle();
    expect(find.textContaining('couldn’t be saved'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    project.onTrouble!(false);
    await tester.pumpAndSettle();
    expect(find.textContaining('couldn’t be saved'), findsNothing);

    session.tool = Tool.park;
    for (final state in [
      AppLifecycleState.inactive, AppLifecycleState.hidden, //
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    final view = File('${data.store.folder}/projects/${project.id}/view.json');
    // Without any more time for the app itself, so timers don't end.
    await waitUntil(tester, view.existsSync, step: Duration.zero);
    expect(view.readAsStringSync(), contains('"tool":"park"'));
    for (final state in [
      AppLifecycleState.inactive, AppLifecycleState.resumed, //
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    await goBack(tester, find.text('Boat'));
    await closeApp(tester, data);
  });

  testWidgets('speaks Italian on a small phone with large text', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('it')];
    final data = await start(tester, size: const Size(320, 480), textScale: 2);
    expect(find.textContaining('versione iniziale'), findsOneWidget);
    await tester.runAsync(
      () => data.store.create(
        LabraProject(
          id: 'a',
          title: 'Un titolo molto lungo per un ricamo grandissimo',
          marks: Marks(smallChart()),
        ),
      ),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(LabraApp(data: data));
    await waitFor(tester, find.byType(LinearProgressIndicator));
    for (final action in ['Cambia il nome', 'Elimina']) {
      await tester.tap(find.byTooltip(RegExp('^Opzioni')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Annulla'));
      await tester.pumpAndSettle();
    }
    await closeApp(tester, data);
  });
}
