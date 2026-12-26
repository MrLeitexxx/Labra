import 'dart:typed_data';

import 'chart.dart';
import 'marks.dart';

/// One change that the user can undo: stitches that all got the same mark.
class MarkStep {
  MarkStep._(this.mark, this.seconds, this.numbers, this._before, this._times);

  /// What they were marked with, and when, in seconds since 1970.
  final Mark mark;
  final int seconds;

  /// Only those that changed.
  final Uint32List numbers;

  /// What each was before, and since when.
  final Uint8List _before;
  final Uint32List _times;

  /// The [numbers] as `[first, how many]`.
  List<List<int>> toRuns() {
    final sorted = Uint32List.fromList(numbers)..sort();
    final runs = <List<int>>[];
    for (final number in sorted) {
      final last = runs.lastOrNull;
      if (last != null && last[0] + last[1] == number) {
        last[1]++;
      } else {
        runs.add([number, 1]);
      }
    }
    return runs;
  }

  /// Everything about it, as `[mark, when, [[first, how many, mark before,
  /// when], ...]]`.
  List<Object> toJson() {
    final runs = <List<int>>[];
    for (var i = 0; i < numbers.length; i++) {
      final last = runs.lastOrNull;
      if (last != null &&
          last[0] + last[1] == numbers[i] &&
          last[2] == _before[i] &&
          last[3] == _times[i]) {
        last[1]++;
      } else {
        runs.add([numbers[i], 1, _before[i], _times[i]]);
      }
    }
    return [mark.index, seconds, runs];
  }

  /// Throws a [FormatException] if it doesn't belong to [marks].
  factory MarkStep.fromJson(Marks marks, Object? json) {
    if (json case [final int mark, final int seconds, final List<Object?> runs]
        when Marks.isValid(mark, seconds)) {
      final numbers = <int>[], before = <int>[], times = <int>[];
      final last = marks.chart.numberCount;
      for (final run in runs) {
        if (run
            case [
              final int first,
              final int count,
              final int old,
              final int time,
            ]
            when first >= 0 &&
                count > 0 &&
                count <= last - first &&
                numbers.length + count <= last &&
                Marks.isValid(old, time)) {
          for (var number = first; number < first + count; number++) {
            if (!marks.accepts(number, Mark.values[old])) {
              throw FormatException('Bad step', run);
            }
            numbers.add(number);
            before.add(old);
            times.add(time);
          }
        } else {
          throw FormatException('Bad step', run);
        }
      }
      return MarkStep._(
        Mark.values[mark],
        seconds,
        Uint32List.fromList(numbers),
        Uint8List.fromList(before),
        Uint32List.fromList(times),
      );
    }
    throw FormatException('Bad step', json);
  }
}

extension on MarkStep {
  /// The same step for another chart, or null if nothing of it is left.
  MarkStep? movedTo(Marks marks, int? Function(int number) to) {
    final numbers = <int>[], before = <int>[], times = <int>[];
    for (var i = 0; i < this.numbers.length; i++) {
      final next = to(this.numbers[i]);
      if (next == null ||
          !marks.accepts(next, mark) ||
          !marks.accepts(next, Mark.values[_before[i]])) {
        continue;
      }
      numbers.add(next);
      before.add(_before[i]);
      times.add(_times[i]);
    }
    if (numbers.isEmpty) return null;
    return MarkStep._(
      mark,
      seconds,
      Uint32List.fromList(numbers),
      Uint8List.fromList(before),
      Uint32List.fromList(times),
    );
  }
}

/// Stitches whose mark changed.
class MarkChange {
  final numbers = <int>[];

  /// Those of [numbers] that became done, or no longer are.
  final flipped = <int>[];
}

/// Changes marks step by step, so that every step can be undone. This stays
/// possible after closing the app: see [toJson].
class MarkHistory {
  MarkHistory(this.marks);

  final Marks marks;
  final _undo = <MarkStep>[], _redo = <MarkStep>[];

  /// The oldest steps go if there are more than this, or if all together have
  /// more stitches. The last step always stays.
  static const maxSteps = 1000, maxStitches = 200000;
  int _stitches = 0;

  /// The step that is still growing, as long as a finger is on the screen.
  _OpenStep? _open;

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  /// Starts a step that [add] can add to, until [end] or [cancel].
  void begin(Mark mark, DateTime when) {
    end();
    _open = _OpenStep(mark, Marks.secondsOf(when));
  }

  MarkChange add(Iterable<int> numbers) {
    final change = MarkChange();
    final open = _open!;
    for (final number in numbers) {
      final before = marks[number], time = marks.secondsAt(number);
      if (!marks.write(number, open.mark, open.seconds)) continue;
      open.numbers.add(number);
      open.before.add(before.index);
      open.times.add(time);
      _note(change, number, before);
    }
    return change;
  }

  void _note(MarkChange change, int number, Mark before) {
    change.numbers.add(number);
    if ((before == Mark.done) != marks.isDone(number)) {
      change.flipped.add(number);
    }
  }

  MarkStep? _close() {
    final open = _open;
    _open = null;
    if (open == null || open.numbers.isEmpty) return null;
    return MarkStep._(
      open.mark,
      open.seconds,
      Uint32List.fromList(open.numbers),
      Uint8List.fromList(open.before),
      Uint32List.fromList(open.times),
    );
  }

  /// Ends the step. Null if it changed nothing.
  MarkStep? end() {
    final step = _close();
    if (step == null) return null;
    _redo.clear();
    _push(step);
    return step;
  }

  /// Forgets the step, as if it never happened.
  MarkChange cancel() {
    final step = _close();
    return step == null ? MarkChange() : _revert(step);
  }

  /// A step in one go.
  MarkStep? put(Iterable<int> numbers, Mark mark, DateTime when) {
    begin(mark, when);
    add(numbers);
    return end();
  }

  void _push(MarkStep step) {
    _undo.add(step);
    _stitches += step.numbers.length;
    var tooMany = 0;
    while (tooMany < _undo.length - 1 &&
        (_undo.length - tooMany > maxSteps || _stitches > maxStitches)) {
      _stitches -= _undo[tooMany++].numbers.length;
    }
    _undo.removeRange(0, tooMany);
  }

  MarkChange _revert(MarkStep step) {
    final change = MarkChange();
    for (var i = 0; i < step.numbers.length; i++) {
      final number = step.numbers[i], before = marks[number];
      marks.write(number, Mark.values[step._before[i]], step._times[i]);
      _note(change, number, before);
    }
    return change;
  }

  /// Null if there is nothing to undo.
  MarkChange? undo() {
    end();
    if (_undo.isEmpty) return null;
    final step = _undo.removeLast();
    _stitches -= step.numbers.length;
    _redo.add(step);
    return _revert(step);
  }

  MarkChange? redo() {
    end();
    if (_redo.isEmpty) return null;
    final step = _redo.removeLast();
    final change = MarkChange();
    for (final number in step.numbers) {
      final before = marks[number];
      if (marks.write(number, step.mark, step.seconds)) {
        _note(change, number, before);
      }
    }
    _push(step);
    return change;
  }

  /// The same marks and steps for [chart], which differs in some stitches.
  /// [to] gives the new number of a stitch, or null if it's gone.
  MarkHistory movedTo(Chart chart, int? Function(int number) to) {
    end();
    final result = MarkHistory(marks.movedTo(chart, to));
    for (final step in _undo) {
      if (step.movedTo(result.marks, to) case final moved?) {
        result._push(moved);
      }
    }
    for (final step in _redo) {
      if (step.movedTo(result.marks, to) case final moved?) {
        result._redo.add(moved);
      }
    }
    return result;
  }

  /// The steps to undo and to do again. They never change, so this is also a
  /// copy to save while the user goes on.
  (List<MarkStep> undo, List<MarkStep> redo) get steps =>
      ([..._undo], [..._redo]);

  static Map<String, Object?> toJson(
    List<MarkStep> undo,
    List<MarkStep> redo,
  ) => {
    'undo': [for (final step in undo) step.toJson()],
    'redo': [for (final step in redo) step.toJson()],
  };

  /// Throws a [FormatException] if [undo] or [redo] don't belong to [marks].
  factory MarkHistory.fromJson(
    Marks marks, {
    required Iterable<Object?> undo,
    required Iterable<Object?> redo,
  }) {
    final result = MarkHistory(marks);
    for (final json in undo) {
      result._push(MarkStep.fromJson(marks, json));
    }
    for (final json in redo) {
      result._redo.add(MarkStep.fromJson(marks, json));
    }
    return result;
  }
}

class _OpenStep {
  _OpenStep(this.mark, this.seconds);

  final Mark mark;
  final int seconds;
  final numbers = <int>[], before = <int>[], times = <int>[];
}
