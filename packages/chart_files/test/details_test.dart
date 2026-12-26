import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:test/test.dart';

Chart _chart({int width = 4, int height = 2}) => Chart(
  width: width,
  height: height,
  palette: const [
    ChartColor(
      color: 0xff0000,
      threads: [Thread(brand: 'DMC', code: '321', strands: 2)],
      lineColor: 0x00ff00,
    ),
    ChartColor(color: 0x0000ff),
  ],
  full: Uint16List(width * height)..fillRange(0, width * height ~/ 2, 1),
  parts: {
    width * height - 1: const [
      PartStitch.threeQuarter(bare: Corner.topLeft, color: 2),
    ],
  },
  lines: [LineStitch(0, height - 0.5, 2, height - 0.5, 2)],
);

LabraProject _project(Chart chart, [ProjectDetails? details]) => LabraProject(
  id: 'a',
  title: 'Boat',
  marks: Marks(chart)..put([0, 1], Mark.done, when: DateTime.utc(2026, 5, 2)),
  details: details ?? const ProjectDetails(),
  original: OriginalFile('boat.oxs', utf8.encode('<chart/>')),
);

/// The pixels of a PNG file as [pictureOf] writes it.
(int width, int height, List<int> Function(int x, int y)) _read(Uint8List png) {
  final data = ByteData.sublistView(png);
  final width = data.getUint32(16), height = data.getUint32(20);
  final length = data.getUint32(33);
  final rows = const ZLibDecoder().decodeBytes(png.sublist(41, 41 + length));
  expect(rows, hasLength(height * (3 * width + 1)));
  return (
    width,
    height,
    (x, y) {
      final at = y * (3 * width + 1) + 1 + 3 * x;
      return rows.sublist(at, at + 3);
    },
  );
}

void main() {
  test('details stay in the project file, and damaged ones do no harm', () {
    const details = ProjectDetails(
      status: ProjectStatus.paused,
      countPerInch: 16,
      strands: 3,
      lineStrands: 1,
    );
    final bytes = _project(_chart(), details).encode();
    expect(LabraProject.decode(bytes).details, details);
    final next = LabraProject.update(
      bytes,
      details: details.withStatus(null),
      title: 'Ship',
    );
    expect(LabraProject.decode(next).details, details.withStatus(null));
    expect(
      ProjectDetails.fromJson({
        'status': 'lost',
        'countPerInch': 1e9,
        'strands': -2,
        'lineStrands': 'two',
      }),
      const ProjectDetails(),
    );
    expect(ProjectDetails.fromJson(5), const ProjectDetails());
  });

  test('the status follows from the marks, unless the user says it', () {
    const none = ProjectDetails();
    expect(none.statusFor(0, 9), ProjectStatus.planned);
    expect(none.statusFor(1, 9), ProjectStatus.active);
    expect(none.statusFor(9, 9), ProjectStatus.finished);
    expect(
      none.withStatus(ProjectStatus.paused).statusFor(1, 9),
      ProjectStatus.paused,
    );
  });

  test('a corrected chart goes into the project file with its marks', () {
    final project = _project(_chart());
    final bytes = project.encode();
    const green = Thread(brand: 'DMC', code: '905', name: 'Green', strands: 2);
    var history = Correction.cross(
      project.chart,
      1,
      2,
    ).applyTo(project.history)!;
    history = replaceThread(
      history,
      project.chart.palette.first.threads.single,
      green,
      0x628a28,
    );
    final next = LabraProject.decode(
      LabraProject.update(
        bytes,
        chart: history.marks.chart,
        marks: MarksCopy(history),
        revision: 1,
      ),
    );
    expect(next.chart.full.take(4), [1, 2, 1, 1]);
    expect(next.marks.isDone(1), isTrue);
    expect(next.original!.name, 'boat.oxs');
    final color = next.chart.palette.first;
    expect(color.code, 'DMC 905');
    expect(color.lineColor, isNull);
    final original = color.original!;
    expect((original.code, original.color), ('DMC 321', 0xff0000));
    expect(original.lineColor, 0x00ff00);
    expect(original.threads.single.strands, 2);
    // The thread of the pattern comes back from a file too.
    final back = restoreThread(next.history, green).marks.chart.palette.first;
    expect((back.code, back.lineColor), ('DMC 321', 0x00ff00));
  });

  test('stitches done earlier lose their day, also from the journal', () {
    MarkHistory history() => MarkHistory(Marks(_chart()));
    final live = history();
    final lines = [
      Journal.step(live.put([0, 1], Mark.done, DateTime.utc(2026, 5, 2, 9))!),
      Journal.step(live.put([2], Mark.done, DateTime.utc(2026, 5, 3, 9))!),
    ];
    final from = Marks.secondsOf(DateTime.utc(2026, 5, 2));
    final to = Marks.secondsOf(DateTime.utc(2026, 5, 3));
    expect(live.marks.forgetTimes(from, to), 2);
    lines.add(Journal.earlier(from, to));
    final again = history();
    final bytes = Uint8List.fromList([for (final line in lines) ...line]);
    expect(Journal.replay(bytes, again).count, 3);
    expect(again.marks.toRuns(), live.marks.toRuns());
    expect(again.marks.changedAt(0), isNull);
    expect(again.marks.isDone(0), isTrue);
    expect(again.marks.changedAt(2), isNotNull);
  });

  group('picture', () {
    test('small charts get large squares', () {
      final (width, height, at) = _read(pictureOf(_chart(), side: 40));
      expect((width, height), (40, 20));
      expect(at(0, 0), [255, 0, 0]);
      expect(at(39, 9), [255, 0, 0]);
      expect(at(25, 12), [255, 255, 255]);
      // The bare corner of the last square, and the opposite one.
      expect(at(31, 11), [255, 255, 255]);
      expect(at(39, 19), [0, 0, 255]);
      expect(at(5, 15)[2], 255);
      expect(at(5, 15)[0], lessThan(60));
    });

    test('large ones become smaller, whatever their shape', () {
      for (final (w, h) in [(1000, 700), (3, 900), (900, 1), (193, 192)]) {
        final (width, height, at) = _read(
          pictureOf(_chart(width: w, height: h)),
        );
        expect(width, inInclusiveRange(1, 192));
        expect(height, inInclusiveRange(1, 192));
        expect(width == 192 || height == 192, isTrue, reason: '$w × $h');
        // Away from the line.
        expect(at(width ~/ 4, 0), [255, 0, 0]);
      }
    });

    test('every pattern here has one', () {
      final folder = Directory('../../test_files');
      if (!folder.existsSync()) return;
      final out = Platform.environment['PICTURES'];
      for (final file in folder.listSync(recursive: true).whereType<File>()) {
        if (!RegExp(r'\.(oxs|xsd|pat|fcjson|labra)$').hasMatch(file.path)) {
          continue;
        }
        final chart = openCharts(file.readAsBytesSync()).first.chart;
        final clock = Stopwatch()..start();
        final png = pictureOf(chart);
        _read(png);
        if (out == null) continue;
        final name = file.uri.pathSegments.last;
        File('$out/$name.png').writeAsBytesSync(png);
        // For someone who looks at the pictures.
        // ignore: avoid_print
        print(
          '$name ${chart.width}x${chart.height} '
          '${clock.elapsedMilliseconds} ms ${png.length} bytes',
        );
      }
    });
  });
}
