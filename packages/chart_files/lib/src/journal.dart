import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:chart/chart.dart';

/// What the user did, one line for each change, in the order it happened.
///
/// The app adds a line right after every change, because writing the whole
/// project each time would take too long. If the app stops, a [replay] of
/// these lines gives back everything since the project was written.
///
/// Each line starts with a checksum. The app can stop in the middle of one, and
/// then that line must not count.
abstract final class Journal {
  static Uint8List step(MarkStep step) =>
      _line(['mark', step.mark.index, step.seconds, step.toRuns()]);
  static Uint8List undo() => _line(['undo']);
  static Uint8List redo() => _line(['redo']);

  /// Stitches that were marked as done from [from] up to before [to] were
  /// stitched earlier. In seconds since 1970. See [Marks.forgetTimes].
  static Uint8List earlier(int from, int to) => _line(['earlier', from, to]);

  static Uint8List _line(List<Object> json) {
    final text = utf8.encode(jsonEncode(json));
    return Uint8List.fromList([
      ...ascii.encode(checksumOf(text)),
      0x20,
      ...text,
      0x0a,
    ]);
  }

  static String checksumOf(List<int> bytes) =>
      getCrc32(bytes).toRadixString(16).padLeft(8, '0');

  /// Does everything in [bytes] again. Stops at a line that is damaged or
  /// incomplete, since what follows may depend on it.
  ///
  /// Returns how many changes there were, and the length of the good part. New
  /// lines have to come right after that.
  static ({int count, int length}) replay(
    Uint8List bytes,
    MarkHistory history,
  ) {
    var count = 0, start = 0;
    while (true) {
      final end = bytes.indexOf(0x0a, start);
      if (end < 0) break;
      final line = Uint8List.sublistView(bytes, start, end);
      if (!_replayLine(line, history)) break;
      count++;
      start = end + 1;
    }
    return (count: count, length: start);
  }

  static bool _replayLine(Uint8List line, MarkHistory history) {
    if (line.length < 10) return false;
    final text = Uint8List.sublistView(line, 9);
    if (latin1.decode(line.sublist(0, 9)) != '${checksumOf(text)} ') {
      return false;
    }
    try {
      switch (jsonDecode(utf8.decode(text))) {
        case [
              'mark',
              final int mark,
              final int seconds,
              final List<Object?> runs,
            ]
            when Marks.isValid(mark, seconds):
          final last = history.marks.chart.numberCount;
          final numbers = <int>[];
          for (final run in runs) {
            if (run case [final int first, final int count]
                when first >= 0 && count > 0 && count <= last - first) {
              for (var i = 0; i < count; i++) {
                numbers.add(first + i);
              }
            } else {
              return false;
            }
          }
          history.put(
            numbers,
            Mark.values[mark],
            DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true),
          );
        case ['undo']:
          history.undo();
        case ['redo']:
          history.redo();
        case ['earlier', final int from, final int to]:
          history.marks.forgetTimes(from, to);
        default:
          return false;
      }
    } on FormatException {
      return false;
    }
    return true;
  }
}
