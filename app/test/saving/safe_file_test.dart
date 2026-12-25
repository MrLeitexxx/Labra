import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/saving/safe_file.dart';

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('labra'));
  tearDown(() => folder.deleteSync(recursive: true));
  Uint8List text(String text) => Uint8List.fromList(text.codeUnits);
  List<String> names() =>
      [for (final f in folder.listSync()) f.path.split(RegExp(r'[/\\]')).last]
        ..sort();

  test('creates and replaces a file, and leaves nothing else', () async {
    final path = '${folder.path}/a.labra';
    await writeSafely(path, text('one'));
    await writeSafely(path, text('two'));
    expect(File(path).readAsStringSync(), 'two');
    expect(names(), ['a.labra']);
  });

  test('keeps the old file if writing fails', () async {
    final path = '${folder.path}/a.labra';
    File(path).writeAsStringSync('old');
    // A folder with this name makes writing the temporary file impossible.
    Directory('$path.saving').createSync();
    File('$path.saving/x').createSync();
    await expectLater(
      writeSafely(path, text('new')),
      throwsA(isA<FileSystemException>()),
    );
    expect(File(path).readAsStringSync(), 'old');
  });

  test('cleans up if the file cannot be put in place', () async {
    final path = '${folder.path}/a.labra';
    Directory(path).createSync();
    File('$path/x').createSync();
    await expectLater(
      writeSafely(path, text('new')),
      throwsA(isA<FileSystemException>()),
    );
    expect(names(), ['a.labra']);
  });

  test('waits while another program reads the file', () async {
    final file = File('${folder.path}/a.labra')..writeAsStringSync('old');
    final reader = file.openSync();
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 300), reader.closeSync),
    );
    await writeSafely(file.path, text('new'));
    expect(file.readAsStringSync(), 'new');
    expect(names(), ['a.labra']);
  });

  test('two ¾ stitches in a square stay apart in a saved project', () async {
    final chart = Chart(
      width: 1,
      height: 1,
      palette: const [
        ChartColor(color: 0xff0000, threads: []),
        ChartColor(color: 0x0000ff, threads: []),
      ],
      full: Uint16List(1),
      parts: const {
        0: [
          PartStitch.threeQuarter(bare: Corner.bottomRight, color: 1),
          PartStitch.threeQuarter(bare: Corner.topLeft, color: 2),
        ],
      },
    );
    final [first, second] = chart.stitchesIn(0);
    final project = LabraProject(
      id: LabraProject.newId(),
      title: 'Two in one',
      marks: Marks(chart)..set([second], done: true),
    );
    final path = '${folder.path}/two.labra';
    await writeSafely(path, project.encode());

    final opened = LabraProject.decode(await File(path).readAsBytes());
    expect(opened.chart.parts, chart.parts);
    expect(opened.marks.isDone(first), isFalse);
    expect(opened.marks.isDone(second), isTrue);
  });
}
