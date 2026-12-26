import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/app_data.dart';
import 'package:labra/files/open_chart.dart';
import 'package:labra/screens/chart_screen.dart';
import 'package:labra/screens/check_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

void main() {
  late AppData data;

  /// Opens the file [name] as the app does, until it shows something.
  Future<void> open(WidgetTester tester, String name, List<int> bytes) async {
    useScreen(tester, const Size(360, 740));
    data = await newData(tester);
    await tester.pumpWidget(
      inApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showChart(
              context,
              data,
              name,
              () async => Uint8List.fromList(bytes),
            ),
            child: const Text('Start'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Start'));
    await waitUntil(
      tester,
      () =>
          find.byType(CircularProgressIndicator).evaluate().isEmpty &&
          (find.byType(ChartScreen).evaluate().isNotEmpty ||
              find.byType(CheckScreen).evaluate().isNotEmpty ||
              find.bySubtype<Dialog>().evaluate().isNotEmpty),
    );
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    if (find.byType(ChartScreen).evaluate().isNotEmpty ||
        find.byType(CheckScreen).evaluate().isNotEmpty) {
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
    await closeApp(tester, data);
  }

  List<int> project(Chart chart) => LabraProject(
    id: LabraProject.newId(),
    title: chart.title,
    marks: Marks(chart),
  ).encode();

  /// Two squares, with stitches outside and without a colour.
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

  testWidgets('shows what is in a new chart before it opens', (tester) async {
    await open(tester, 'a.oxs', utf8.encode(oxs));
    expect(find.text('Check the chart'), findsOneWidget);
    expect(find.text('2 × 1 squares'), findsOneWidget);
    expect(find.text('1 colour'), findsOneWidget);
    expect(find.text('Labra left something out'), findsOneWidget);
    expect(find.text('1 stitch outside the chart'), findsOneWidget);
    expect(find.text('1 stitch without a known colour'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('DMC 310'), 100);
    expect(find.textContaining('it chose its own'), findsOneWidget);
    expect(find.text('Black\n1 full'), findsOneWidget);

    await tester.tap(find.text('Start stitching'));
    await waitFor(tester, find.byType(ChartScreen));
    // Back goes to where the user came from, not to the check again.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(CheckScreen), findsNothing);
    expect(find.text('Start'), findsOneWidget);
    expect(await tester.runAsync(data.store.list), hasLength(1));
    await close(tester);
  });

  testWidgets('a chart that the user doesn’t want makes no project', (
    tester,
  ) async {
    await open(tester, 'a.oxs', utf8.encode(oxs));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(CheckScreen), findsNothing);
    expect(find.byType(ChartScreen), findsNothing);
    expect(await tester.runAsync(data.store.list), isEmpty);
    await close(tester);
  });

  testWidgets('says so if nothing is missing', (tester) async {
    await open(
      tester,
      'a.oxs',
      utf8.encode(
        oxs
            .replaceFirst('<stitch x="7" y="0" palindex="1"/>', '')
            .replaceFirst('<stitch x="1" y="0" palindex="9"/>', ''),
      ),
    );
    expect(find.textContaining('found nothing in this file'), findsOneWidget);
    expect(find.text('Labra left something out'), findsNothing);
    await close(tester);
  });

  testWidgets('says what to do if Labra hardly knows this kind of file', (
    tester,
  ) async {
    const image = {
      'name': 'dot',
      'width': 1,
      'height': 1,
      'flossIndexes': [
        {
          'id': '310',
          'name': 'Black',
          'rgb': [0, 0, 0],
          'sys': 'DMC',
        },
      ],
      'crossIndexes': [
        {'tp': 'cr', 'fi': 0},
      ],
      'layers': [
        {
          'width': 1,
          'height': 1,
          'cross': [0],
          'backstitch': [1, 2],
        },
        // Labra hasn't been tested with a file that has two layers.
        {
          'width': 1,
          'height': 1,
          'cross': [0],
        },
      ],
    };
    const file = {
      'software': 'FlossCross',
      'model': {
        'images': [image],
      },
    };
    await open(tester, 'a.fcjson', utf8.encode(jsonEncode(file)));
    expect(find.textContaining('save it as OXS there'), findsOneWidget);
    expect(
      find.text('2 stitches of a kind that Labra can’t show (backstitch)'),
      findsOneWidget,
    );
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
    // Labra's own file was checked when it was new.
    expect(find.byType(CheckScreen), findsNothing);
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
    await waitForChart(tester);
    expect(
      tester.widget<ChartScreen>(find.byType(ChartScreen)).session.chart.width,
      7,
    );
    await close(tester);
  });

  for (final (name, bytes, message) in [
    ('a.pdf', utf8.encode('%PDF-1.7 and so on'), 'PDF charts in a later'),
    ('a.txt', utf8.encode('hello'), 'isn’t a chart that Labra knows'),
    ('empty', <int>[], 'isn’t a chart that Labra knows'),
    (
      'old.pat',
      ascii.encode('PCStitch 4 Pattern File${' ' * 300}'),
      'PCStitch 4, in a version that Labra doesn’t know',
    ),
    (
      'half.pat',
      ascii.encode('PCStitch 7 Pattern File'),
      'from PCStitch, but it’s damaged',
    ),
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
