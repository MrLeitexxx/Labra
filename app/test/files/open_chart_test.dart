import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/files/open_chart.dart';
import 'package:labra/screens/chart_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

void main() {
  Future<void> open(WidgetTester tester, String name, List<int> bytes) async {
    useScreen(tester, const Size(360, 740));
    await tester.pumpWidget(
      inApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                showChart(context, name, () async => Uint8List.fromList(bytes)),
            child: const Text('Start'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Start'));
    // Reading happens in the background.
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  }

  List<int> project(Chart chart) => LabraProject(
    id: LabraProject.newId(),
    title: chart.title,
    marks: Marks(chart),
  ).encode();

  testWidgets('opens a chart, and says that Labra chose the symbols', (
    tester,
  ) async {
    await open(tester, 'my file.labra', project(smallChart()));
    expect(find.text('Please check this chart'), findsOneWidget);
    expect(find.textContaining('Labra chose some'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(ChartScreen), findsOneWidget);
    expect(find.text('Small'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(ChartScreen), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    await close(tester);
  });

  testWidgets('a chart without a title gets the name of the file', (
    tester,
  ) async {
    final chart = Chart(
      width: 1,
      height: 1,
      palette: const [ChartColor(color: 0, symbol: 'M1 1H9V9H1Z')],
      full: Uint16List.fromList([1]),
    );
    await open(tester, 'my.first.labra', project(chart));
    expect(find.text('Please check this chart'), findsNothing);
    expect(find.text('my.first'), findsOneWidget);
    await close(tester);
  });

  testWidgets('asks which one, if a file has more charts', (tester) async {
    Object chart(int width) => {
      'title': 'Boat',
      'width': width,
      'height': 1,
      'stage': 'pattern',
      'fabric': {'name': '', 'countPerInch': 14, 'color': '#FFFFFF'},
      'palette': [
        {'color': '#000000', 'threads': <Object>[]},
      ],
      'fullStitches': [
        [
          [width, 1],
        ],
      ],
    };
    final bytes = ZipEncoder().encodeBytes(
      Archive()
        ..add(
          ArchiveFile.string(
            'manifest.json',
            jsonEncode({
              'format': 'bizzilla',
              'version': {'major': 1, 'minor': 0},
              'charts': [
                {'id': 'a', 'file': 'charts/a.json'},
                {'id': 'b', 'file': 'charts/b.json'},
              ],
            }),
          ),
        )
        ..add(ArchiveFile.string('charts/a.json', jsonEncode(chart(5))))
        ..add(ArchiveFile.string('charts/b.json', jsonEncode(chart(7)))),
    );
    await open(tester, 'boat.bizzilla', bytes);
    expect(find.text('Which chart?'), findsOneWidget);
    await tester.tap(find.text('Boat · 2'));
    await tester.pumpAndSettle();
    // Bizzilla's own symbols, so there is nothing to tell about those.
    expect(find.text('Please check this chart'), findsNothing);
    expect(
      tester.widget<ChartScreen>(find.byType(ChartScreen)).session.chart.width,
      7,
    );
    await close(tester);
  });

  testWidgets('lists what is wrong with a chart', (tester) async {
    const oxs = '''
<chart>
  <properties chartwidth="2" chartheight="1" palettecount="1"/>
  <palette>
    <palette_item index="0" number="cloth" color="FFFFFF"/>
    <palette_item index="1" number="DMC 310" name="Black" color="000000"/>
  </palette>
  <fullstitches>
    <stitch x="0" y="0" palindex="1"/>
    <stitch x="7" y="0" palindex="1"/>
    <stitch x="1" y="0" palindex="9"/>
  </fullstitches>
</chart>''';
    await open(tester, 'a.oxs', utf8.encode(oxs));
    expect(find.text('1 stitch outside the chart'), findsOneWidget);
    expect(find.text('1 stitch without a known colour'), findsOneWidget);
    await close(tester);
  });

  for (final (name, bytes, message) in [
    ('a.pdf', utf8.encode('%PDF-1.7 and so on'), 'PDF charts in a later'),
    ('a.txt', utf8.encode('hello'), 'isn’t a chart that Labra knows'),
    ('empty', <int>[], 'isn’t a chart that Labra knows'),
    (
      'a.png',
      [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0, 0, 0, 0],
      'This is a picture',
    ),
  ]) {
    testWidgets('explains why $name can’t be opened', (tester) async {
      await open(tester, name, bytes);
      expect(find.text('This file can’t be opened'), findsOneWidget);
      expect(find.textContaining(message), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Start'), findsOneWidget);
      await close(tester);
    });
  }
}
