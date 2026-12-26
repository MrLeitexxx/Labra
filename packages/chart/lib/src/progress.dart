import 'marks.dart';

/// How many stitches were done on which day.
class Progress {
  Progress._(this.days, this.withoutDay, this.done, this.all, this.today);

  /// Counts what is done now, by the day on which it was marked. [now] is in
  /// the time zone of the user.
  factory Progress.of(Marks marks, DateTime now) {
    final chart = marks.chart;
    final days = <DateTime, int>{};
    // Many stitches have the same time, and dates take long to work out.
    final known = <int, DateTime>{};
    var withoutDay = 0, done = 0, all = 0;
    for (var i = 0; i < chart.numberCount; i++) {
      if (i < chart.firstPart && chart.full[i] == 0) continue;
      all++;
      if (!marks.isDone(i)) continue;
      done++;
      final seconds = marks.secondsAt(i);
      if (seconds == 0) {
        withoutDay++;
        continue;
      }
      final day = known[seconds] ??= dayOf(
        DateTime.fromMillisecondsSinceEpoch(seconds * 1000),
      );
      days.update(day, (count) => count + 1, ifAbsent: () => 1);
    }
    return Progress._(days, withoutDay, done, all, dayOf(now));
  }

  /// Midnight at the start of the day.
  static DateTime dayOf(DateTime time) =>
      DateTime(time.year, time.month, time.day);

  final Map<DateTime, int> days;

  /// Those that were done before the chart came into the app, for example.
  final int withoutDay;
  final int done, all;
  final DateTime today;

  int get left => all - done;
  int get doneToday => days[today] ?? 0;

  /// How far back the pace looks, and how many days with stitches it needs.
  static const paceDays = 28, neededDays = 3;

  static int _daysBetween(DateTime from, DateTime to) =>
      // In summer, a day can have 23 or 25 hours.
      (to.difference(from).inHours / 24).round();

  /// Stitches for each day in the last four weeks, with the days without any.
  /// Null if there is too little to tell.
  double? get pace {
    final recent = [
      for (final day in days.keys)
        if (_daysBetween(day, today) case >= 0 && < paceDays) day,
    ];
    if (recent.length < neededDays) return null;
    final first = recent.reduce((a, b) => a.isBefore(b) ? a : b);
    // What was before doesn't matter if the user began earlier than that.
    final beganBefore = days.keys.any((day) => day.isBefore(first));
    final length = beganBefore ? paceDays : _daysBetween(first, today) + 1;
    return recent.fold(0, (sum, day) => sum + days[day]!) / length;
  }

  /// The day on which everything will be done at this [pace]. Null if that
  /// isn't known, or too far away to mean anything.
  DateTime? get expectedEnd {
    final pace = this.pace;
    if (pace == null || left == 0) return null;
    final days = (left / pace).ceil();
    if (days > 36500) return null;
    return DateTime(today.year, today.month, today.day + days);
  }
}
