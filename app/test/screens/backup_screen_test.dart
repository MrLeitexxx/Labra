import 'dart:io';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/app.dart';
import 'package:labra/app_data.dart';
import 'package:labra/backup/drive.dart';
import 'package:labra/chart/chart_session.dart';
import 'package:labra/screens/chart_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../backup/fake_google.dart';
import '../helpers.dart';

void main() {
  late FakeGoogle google;
  late FakeAuth auth;
  setUp(() {
    google = FakeGoogle()..today = DateTime.now();
    auth = FakeAuth();
  });

  /// Starts the app on a new device, with a project if there is a [chart].
  Future<AppData> start(
    WidgetTester tester, {
    Size size = const Size(360, 740),
    double textScale = 1,
    Chart? chart,
  }) async {
    useScreen(tester, size, textScale: textScale);
    final folder = Directory.systemTemp.createTempSync('labra_app');
    addTearDown(() => folder.deleteSync(recursive: true));
    final data = (await tester.runAsync(() async {
      final data = await AppData.load(
        folder.path,
        drive: Drive(google.client, auth),
      );
      if (chart != null) {
        await data.store.create(
          LabraProject(id: 'boat', title: 'Boat', marks: Marks(chart)),
        );
      }
      return data;
    }))!;
    await tester.pumpWidget(LabraApp(data: data, key: UniqueKey()));
    await waitFor(tester, find.byIcon(Icons.folder_open));
    return data;
  }

  /// Waits until [finder] is there and nothing is loading.
  Future<void> waitForList(WidgetTester tester, Finder finder) async {
    await waitUntil(
      tester,
      () =>
          finder.evaluate().isNotEmpty &&
          find
              .byWidgetPredicate(
                (widget) =>
                    widget is LinearProgressIndicator && widget.value == null,
              )
              .evaluate()
              .isEmpty,
    );
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester, AppData data) async {
    await waitUntil(tester, () => !data.backup!.isRunning);
    await closeApp(tester, data);
    await waitUntil(tester, () => !data.backup!.isRunning);
    data.backup!.dispose();
    await closeApp(tester, data);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
  }

  Future<void> connect(WidgetTester tester, AppData data) async {
    await tap(tester, find.text('Connect Google Drive'));
    await waitForList(tester, find.text('ash@example.com'));
    await waitUntil(tester, () => !data.backup!.isRunning);
    await tester.pumpAndSettle();
  }

  ChartSession session(WidgetTester tester) =>
      tester.widget<ChartScreen>(find.byType(ChartScreen)).session;

  Future<void> goBack(WidgetTester tester) async {
    await tester.pageBack();
    await waitUntil(tester, () => find.byType(ChartScreen).evaluate().isEmpty);
    await tester.pumpAndSettle();
  }

  for (final (name, size) in [
    ('PC', const Size(1200, 800)),
    ('phone', const Size(360, 740)),
    ('sideways phone', const Size(740, 360)),
  ]) {
    testWidgets('takes a project to another device and back, on a $name', (
      tester,
    ) async {
      final phone = await start(tester, size: size, chart: smallChart());
      await tester.tap(find.byTooltip('Backup'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Labra copies it to a folder'), findsOne);
      await connect(tester, phone);
      expect(find.text('Everything is backed up.'), findsOneWidget);
      await waitForList(tester, find.textContaining('0% done'));
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Boat'));
      await waitForChart(tester);
      session(tester).markAll([0, 1], Mark.done);
      await goBack(tester);
      await waitUntil(
        tester,
        () => google.backups.any((file) {
          final own = file['appProperties']! as Map;
          return own['done'] == '2';
        }),
      );
      await close(tester, phone);

      // The other device has nothing yet.
      final pc = await start(tester, size: size);
      await tap(tester, find.text('Get projects from Google Drive'));
      await tester.pumpAndSettle();
      await connect(tester, pc);
      await waitForList(tester, find.text('Boat'));
      await tap(tester, find.text('Boat'));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Open'));
      await waitForChart(tester);
      expect(session(tester).progress, (2, 26));
      session(tester).markAll([2, 3], Mark.done);
      await goBack(tester);

      // An older copy only comes back if the user says so.
      await waitUntil(tester, () => !pc.backup!.isRunning);
      await tester.tap(find.byTooltip('Backup'));
      await waitForList(tester, find.text('Boat'));
      await tap(tester, find.text('Boat'));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Open').last);
      await waitFor(tester, find.text('Which one do you want?'));
      expect(find.text('The one on this device (newer)'), findsOneWidget);
      await tester.tap(find.text('The copy you’re opening'));
      await waitForChart(tester);
      expect(session(tester).progress, (2, 26));
      await goBack(tester);
      await close(tester, pc);
    });
  }

  testWidgets('says what is wrong, and fits with large text', (tester) async {
    final data = await start(
      tester,
      size: const Size(320, 640),
      textScale: 2,
      chart: smallChart(),
    );
    await tester.tap(find.byTooltip('Backup'));
    await tester.pumpAndSettle();
    auth.isCancelled = true;
    await tap(tester, find.text('Connect Google Drive'));
    await tester.pumpAndSettle();
    expect(find.text('Connect Google Drive'), findsOneWidget);
    auth.isCancelled = false;

    google.isOffline = true;
    await tap(tester, find.text('Connect Google Drive'));
    await waitFor(tester, find.text('Google Drive isn’t connected'));
    expect(find.textContaining('Check your internet connection'), findsOne);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    google.isOffline = false;
    await connect(tester, data);
    google.isOffline = true;
    await tap(tester, find.byTooltip('Refresh'));
    await waitForList(tester, find.textContaining('can’t be reached'));
    google.isOffline = false;
    await tap(tester, find.byTooltip('Refresh'));
    await waitForList(tester, find.text('Boat'));

    await tap(tester, find.text('Disconnect'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Disconnect'));
    await waitFor(tester, find.text('Connect Google Drive'));
    expect(google.backups, hasLength(1));
    await close(tester, data);
  });

  testWidgets('without Google values there is no backup button', (
    tester,
  ) async {
    useScreen(tester, const Size(360, 740));
    final data = await newData(tester);
    await tester.pumpWidget(LabraApp(data: data));
    await waitFor(tester, find.byIcon(Icons.folder_open));
    expect(find.byTooltip('Backup'), findsNothing);
    expect(find.text('Get projects from Google Drive'), findsNothing);
    await closeApp(tester, data);
  });
}
