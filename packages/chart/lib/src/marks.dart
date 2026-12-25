import 'dart:typed_data';

import 'chart.dart';

/// What is done of a [Chart].
///
/// Each stitch has its own mark, also if it shares a square with another one.
/// A mark remembers when it last changed. That gives the progress by day, and
/// tells which mark is newer if two devices have a different one.
class Marks {
  Marks(this.chart)
    : _done = Uint8List(chart.numberCount),
      _changed = Uint32List(chart.numberCount);

  final Chart chart;
  final Uint8List _done;

  /// In seconds since 1970, or 0.
  final Uint32List _changed;

  bool isDone(int number) => _done[number] != 0;

  /// Null if it never changed, or was already done when the chart came from
  /// another program.
  DateTime? changedAt(int number) => _changed[number] == 0
      ? null
      : DateTime.fromMillisecondsSinceEpoch(
          _changed[number] * 1000,
          isUtc: true,
        );

  /// Marks stitches as done, or as not done. [when] is null if nobody knows.
  /// Returns those that changed. Bare squares and stitches that are already
  /// like this stay as they are.
  List<int> set(Iterable<int> numbers, {required bool done, DateTime? when}) {
    final seconds = when == null ? 0 : when.millisecondsSinceEpoch ~/ 1000;
    final result = <int>[];
    for (final number in numbers) {
      if (isDone(number) == done || chart.colorOf(number) == 0) continue;
      _done[number] = done ? 1 : 0;
      _changed[number] = seconds;
      result.add(number);
    }
    return result;
  }

  /// All marks as `[how many, 1 if done, when]`, by the number of the stitch.
  /// What follows the last one never changed.
  List<List<int>> toRuns() {
    final runs = <List<int>>[];
    for (var i = 0; i < _done.length; i++) {
      final last = runs.lastOrNull;
      if (last != null && last[1] == _done[i] && last[2] == _changed[i]) {
        last[0]++;
      } else {
        runs.add([1, _done[i], _changed[i]]);
      }
    }
    if (runs.lastOrNull case [_, 0, 0]) runs.removeLast();
    return runs;
  }

  /// Throws a [FormatException] if [runs] don't belong to [chart].
  factory Marks.fromRuns(Chart chart, Iterable<Object?> runs) {
    final marks = Marks(chart);
    var at = 0;
    for (final run in runs) {
      if (run case [final int count, final int done, final int changed]
          when count > 0 &&
              count <= marks._done.length - at &&
              (done == 0 || done == 1) &&
              changed >= 0 &&
              changed <= 0xffffffff) {
        for (final end = at + count; at < end; at++) {
          if (chart.colorOf(at) == 0) {
            if (done == 1) throw const FormatException('A bare square is done');
            continue;
          }
          marks._done[at] = done;
          marks._changed[at] = changed;
        }
      } else {
        throw FormatException('Bad marks', run);
      }
    }
    return marks;
  }
}
