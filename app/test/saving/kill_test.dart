import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/saving/project_store.dart';

import 'stitcher.dart' as stitcher;

Chart _chart() => Chart(
  width: 120,
  height: 90,
  palette: const [ChartColor(color: 0), ChartColor(color: 1)],
  full: Uint16List.fromList([for (var i = 0; i < 120 * 90; i++) i % 3]),
);

void main() {
  // A real program that is really stopped, because only that shows what stays.
  test('stopping the app at any moment loses nothing', () async {
    final folder = Directory.systemTemp.createTempSync('labra_kill');
    addTearDown(() => folder.deleteSync(recursive: true));
    final dart =
        '${Platform.environment['FLUTTER_ROOT']}/bin/cache/dart-sdk/bin/dart';
    // Compiled once, because it starts many times.
    final program = '${folder.path}/stitcher.dill';
    final compiled = await Process.run(dart, [
      'compile',
      'kernel',
      'test/saving/stitcher.dart',
      '-o',
      program,
    ]);
    expect(compiled.exitCode, 0, reason: '${compiled.stderr}');

    Future<void> stopOften(int seed) async {
      final random = Random(seed);
      final chart = _chart();
      final id = 'project-$seed';
      await ProjectStore(folder.path)
          .create(LabraProject(id: id, title: 'Test', marks: Marks(chart)));
      // What it should be, one change after the other.
      final expected = MarkHistory(Marks(chart));
      var next = 0;
      for (var round = 0; round < 5; round++) {
        final process = await Process.start(dart, [
          program,
          folder.path,
          id,
          '$next',
        ]);
        var last = next - 1;
        final errors = process.stderr.transform(utf8.decoder).join();
        final reading = process.stdout
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .forEach((line) => last = int.tryParse(line) ?? last);
        while (last < next + 20) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        await Future<void>.delayed(Duration(milliseconds: random.nextInt(400)));
        process.kill(ProcessSignal.sigkill);
        await process.exitCode;
        await reading;
        expect(await errors, isEmpty);

        final store = ProjectStore(folder.path);
        final project = await store.open(id);
        expect(project.restoredFrom, isNull);
        final found = '${project.history.marks.toRuns()}';
        while (next <= last) {
          stitcher.change(expected, next++);
        }
        // It may have saved a little more than it could tell.
        for (var i = 0; i < 50 && '${expected.marks.toRuns()}' != found; i++) {
          stitcher.change(expected, next++);
        }
        expect('${expected.marks.toRuns()}', found, reason: 'round $round');
        await project.close();
        await store.finish();
      }
    }

    await Future.wait([for (var seed = 0; seed < 4; seed++) stopOften(seed)]);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
