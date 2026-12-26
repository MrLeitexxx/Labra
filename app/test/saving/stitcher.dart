/// Marks stitches as fast as it can, until something stops it. For
/// `kill_test.dart`, which does just that.
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:labra/saving/project_store.dart';

/// Change number [i], always the same one.
Uint8List? change(MarkHistory history, int i) {
  final count = history.marks.chart.numberCount;
  if (i % 11 == 3) return history.undo() == null ? null : Journal.undo();
  if (i % 11 == 4) return history.redo() == null ? null : Journal.redo();
  final step = history.put(
    [for (var j = 0; j <= i % 5; j++) (i * 7919 + j * j * 31) % count],
    Mark.values[(i * 5) % Mark.values.length],
    DateTime.fromMillisecondsSinceEpoch(i * 1000),
  );
  return step == null ? null : Journal.step(step);
}

Future<void> main(List<String> args) async {
  final [folder, id, start] = args;
  final project = await ProjectStore(folder).open(id);
  for (var i = int.parse(start); ; i++) {
    if (change(project.history, i) case final line?) {
      project.record(line);
    }
    // From here on it has to stay, whatever happens.
    stdout.writeln(i);
    if (i % 37 == 0) unawaited(project.save());
    if (i % 5 == 0) await Future<void>.delayed(const Duration(milliseconds: 1));
  }
}
