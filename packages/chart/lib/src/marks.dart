import 'dart:typed_data';

import 'chart.dart';
import 'stitches.dart';

/// What a stitch is marked with. It's always exactly one of these.
///
/// Files hold the position in this list, so the order can't change.
enum Mark {
  /// Not stitched yet.
  left,
  done,

  /// Stitched where or how it shouldn't be, so it has to be unpicked. The only
  /// one that a square without a stitch can have too.
  mistake,

  /// Not stitched yet, and its thread waits at this corner of the square.
  parkedTopLeft,
  parkedTopRight,
  parkedBottomLeft,
  parkedBottomRight;

  static Mark parkedAt(Corner corner) =>
      values[parkedTopLeft.index + corner.index];

  /// Where the thread waits, or null if it isn't parked.
  Corner? get corner => index < parkedTopLeft.index
      ? null
      : Corner.values[index - parkedTopLeft.index];
}

/// What is done of a [Chart].
///
/// Each stitch has its own mark, also if it shares a square with another one.
/// A mark remembers when it last changed. That gives the progress by day, and
/// tells which mark is newer if two devices have a different one.
class Marks {
  Marks(this.chart)
    : _marks = Uint8List(chart.numberCount),
      _changed = Uint32List(chart.numberCount);

  final Chart chart;

  /// The position of each in [Mark.values].
  final Uint8List _marks;

  /// In seconds since 1970, or 0.
  final Uint32List _changed;

  final _parked = <int>{}, _mistakes = <int>{};

  Mark operator [](int number) => Mark.values[_marks[number]];
  bool isDone(int number) => _marks[number] == _done;
  static final _done = Mark.done.index;

  /// The stitches where a thread waits, and those to unpick.
  Iterable<int> get parked => _parked;
  Iterable<int> get mistakes => _mistakes;

  /// How much there is of each colour, and how much of it is done now. The
  /// first item is for the first colour of the palette.
  late final List<ColorCount> counts = () {
    _isCounted = true;
    return chart.count(this);
  }();
  bool _isCounted = false;

  /// Null if it never changed, or was already done when the chart came from
  /// another program.
  DateTime? changedAt(int number) => _changed[number] == 0
      ? null
      : DateTime.fromMillisecondsSinceEpoch(
          _changed[number] * 1000,
          isUtc: true,
        );

  /// The same in seconds since 1970, or 0.
  int secondsAt(int number) => _changed[number];

  static int secondsOf(DateTime when) => when.millisecondsSinceEpoch ~/ 1000;

  /// What remains of [mark] on this stitch. A square without a stitch can't be
  /// done, and a thread can only be parked in a square.
  Mark? _allowed(int number, Mark mark) {
    if (chart.colorOf(number) == 0) {
      return mark.corner != null
          ? null
          : mark == Mark.mistake
          ? mark
          : Mark.left;
    }
    return mark.corner != null && number >= chart.firstPiece ? null : mark;
  }

  /// Marks stitches. [when] is null if nobody knows. Returns those that
  /// changed. Use a [MarkHistory] for what the user does.
  List<int> put(Iterable<int> numbers, Mark mark, {DateTime? when}) {
    final seconds = when == null ? 0 : secondsOf(when);
    return [
      for (final number in numbers)
        if (write(number, mark, seconds)) number,
    ];
  }

  /// Marks one stitch, and returns whether that changed anything. [seconds] is
  /// the time since 1970, or 0 if nobody knows.
  bool write(int number, Mark mark, int seconds) {
    final next = _allowed(number, mark)?.index;
    final last = _marks[number];
    if (next == null || next == last) return false;
    _marks[number] = next;
    _changed[number] = seconds;
    _remember(number, last, next);
    if (_isCounted && (last == _done || next == _done)) {
      final color = chart.colorOf(number);
      counts[color - 1].done.count(chart, number, next == _done ? 1 : -1);
    }
    return true;
  }

  void _remember(int number, int last, int next) {
    if (last == Mark.mistake.index) _mistakes.remove(number);
    if (last >= Mark.parkedTopLeft.index) _parked.remove(number);
    if (next == Mark.mistake.index) _mistakes.add(number);
    if (next >= Mark.parkedTopLeft.index) _parked.add(number);
  }

  /// Forgets when stitches were done, if that was from [from] up to before
  /// [to], in seconds since 1970. For those that were stitched earlier, and
  /// only marked then. Returns how many there were.
  int forgetTimes(int from, int to) {
    var count = 0;
    for (var i = 0; i < _marks.length; i++) {
      final time = _changed[i];
      if (_marks[i] != _done || time == 0 || time < from || time >= to) {
        continue;
      }
      _changed[i] = 0;
      count++;
    }
    return count;
  }

  /// The marks of the stitches that [chart] still has. [to] gives their new
  /// numbers, or null.
  Marks movedTo(Chart chart, int? Function(int number) to) {
    final result = Marks(chart);
    for (var i = 0; i < _marks.length; i++) {
      final mark = _marks[i], time = _changed[i];
      if (mark == 0 && time == 0) continue;
      final next = to(i);
      if (next == null || !result.accepts(next, Mark.values[mark])) continue;
      if (mark == 0 && chart.colorOf(next) == 0) continue;
      result._marks[next] = mark;
      result._changed[next] = time;
      result._remember(next, 0, mark);
    }
    return result;
  }

  /// When the user last marked something, or null if that is unknown.
  DateTime? get lastChange {
    var last = 0;
    for (final time in _changed) {
      if (time > last) last = time;
    }
    return last == 0
        ? null
        : DateTime.fromMillisecondsSinceEpoch(last * 1000, isUtc: true);
  }

  /// A copy of all marks and times, to save them while the user goes on.
  (Uint8List marks, Uint32List times) copy() =>
      (Uint8List.fromList(_marks), Uint32List.fromList(_changed));

  /// All marks as `[how many, mark, when]`, by the number of the stitch. What
  /// follows the last one never changed.
  List<List<int>> toRuns() => runsOf(_marks, _changed);

  static List<List<int>> runsOf(Uint8List marks, Uint32List times) {
    final runs = <List<int>>[];
    for (var i = 0; i < marks.length; i++) {
      final last = runs.lastOrNull;
      if (last != null && last[1] == marks[i] && last[2] == times[i]) {
        last[0]++;
      } else {
        runs.add([1, marks[i], times[i]]);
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
      if (run case [final int count, final int index, final int changed]
          when count > 0 &&
              count <= marks._marks.length - at &&
              isValid(index, changed)) {
        final mark = Mark.values[index];
        for (final end = at + count; at < end; at++) {
          if (index == 0 && changed == 0) {
            at = end;
            break;
          }
          if (marks._allowed(at, mark) != mark) {
            throw FormatException('Stitch $at can\'t be ${mark.name}');
          }
          marks._marks[at] = index;
          marks._changed[at] = changed;
          marks._remember(at, 0, index);
        }
      } else {
        throw FormatException('Bad marks', run);
      }
    }
    return marks;
  }

  /// Whether a file can have this mark and this time.
  static bool isValid(int mark, int seconds) =>
      mark >= 0 &&
      mark < Mark.values.length &&
      seconds >= 0 &&
      seconds <= 0xffffffff;

  /// Whether this stitch can have [mark].
  bool accepts(int number, Mark mark) => _allowed(number, mark) == mark;
}
