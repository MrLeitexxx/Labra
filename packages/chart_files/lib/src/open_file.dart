import 'dart:typed_data';

import 'bizzilla.dart';
import 'file_kind.dart';
import 'floss_cross.dart';
import 'labra_project.dart';
import 'opened_chart.dart';
import 'oxs.dart';
import 'pattern_maker.dart';
import 'pc_stitch.dart';

/// Labra knows what this file is, but can't open it (yet).
class UnsupportedFileException implements Exception {
  const UnsupportedFileException(this.kind);

  final FileKind kind;

  @override
  String toString() => 'Unsupported file: ${kind.name}';
}

/// A later version of the program changed the format too much to read it here.
class NewerFileException extends FormatException {
  const NewerFileException() : super('Made by a newer version');
}

/// Reads every chart in a file. The best one to stitch from comes first.
///
/// Throws an [UnsupportedFileException] if it's of another kind, and a
/// [FormatException] if it's damaged.
List<OpenedChart> openCharts(Uint8List bytes) {
  final kind = FileKind.of(bytes);
  return switch (kind) {
    FileKind.labra => [LabraProject.decode(bytes).opened],
    FileKind.bizzilla => readBizzilla(bytes),
    FileKind.oxs => [readOxs(bytes)],
    FileKind.patternMaker => [readPatternMaker(bytes)],
    FileKind.pcStitch => [readPcStitch(bytes)],
    FileKind.flossCross => readFlossCross(bytes),
    _ => throw UnsupportedFileException(kind),
  };
}
