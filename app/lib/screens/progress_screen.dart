import 'dart:math';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart' show ProjectDetails;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../chart/chart_session.dart';
import '../l10n/app_localizations.dart';
import '../percent.dart';
import '../widgets/thread_card.dart' show skeinsText;

/// How far a project is, and what was done on which day.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({
    super.key,
    required this.session,
    this.details = const ProjectDetails(),
    this.now,
  });

  final ChartSession session;

  /// How the user stitches it.
  final ProjectDetails details;

  /// For tests. Usually the present time.
  final DateTime? now;

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  late Progress _progress = _count();

  /// The first day of the month that shows.
  late DateTime _month = DateTime(_progress.today.year, _progress.today.month);

  Progress _count() =>
      Progress.of(widget.session.marks, widget.now ?? DateTime.now());

  Future<void> _openDay(DateTime day, int count) async {
    final texts = AppLocalizations.of(context);
    final isEarlier = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(DateFormat.yMMMMd(texts.localeName).format(day)),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Text(texts.stitchCount(count, _format(texts, count))),
            Text(texts.earlierText),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(texts.stitchedEarlier),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(texts.close),
          ),
        ],
      ),
    );
    if (isEarlier != true || !mounted) return;
    widget.session.forgetTimes(day, DateTime(day.year, day.month, day.day + 1));
    setState(() => _progress = _count());
  }

  static String _format(AppLocalizations texts, int number) =>
      NumberFormat.decimalPattern(texts.localeName).format(number);

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final styles = Theme.of(context).textTheme;
    final Progress(:done, :all, :withoutDay) = _progress;
    return Scaffold(
      appBar: AppBar(title: Text(texts.progressTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Text(widget.session.title, style: styles.titleMedium),
                const SizedBox(height: 4),
                Text(
                  texts.percentDone(percentOf(texts.localeName, done, all)),
                  style: styles.headlineMedium,
                ),
                const SizedBox(height: 8),
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: all == 0 ? 0 : done / all,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                const SizedBox(height: 16),
                _figures(texts),
                const SizedBox(height: 24),
                _heading(texts.byKind),
                _kinds(texts),
                const SizedBox(height: 24),
                _heading(texts.stitchesPerDay),
                _calendar(texts),
                if (withoutDay > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      texts.withoutDay(withoutDay, _format(texts, withoutDay)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _heading(String text) => Semantics(
    header: true,
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );

  // Figures ------------------------------------------------------------------

  Widget _figures(AppLocalizations texts) {
    final Progress(:doneToday, :left, :pace, :expectedEnd, :today) = _progress;
    final String end, endNote;
    if (left == 0) {
      (end, endNote) = (texts.allFinished, '');
    } else if (expectedEnd != null) {
      // Far away, a day would only seem exact.
      final isNear = expectedEnd.difference(today).inDays < 180;
      end = (isNear ? DateFormat.yMMMd : DateFormat.yMMM)(texts.localeName)
          .format(expectedEnd);
      final daily = max(1, pace!.round());
      endNote = texts.atThisPace(daily, _format(texts, daily));
    } else {
      (end, endNote) = (texts.notKnownYet, texts.needsDays);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Expanded(child: _figure(texts.today, _format(texts, doneToday))),
              Expanded(
                child: _figure(texts.stitchesLeft, _format(texts, left)),
              ),
            ],
          ),
        ),
        _figure(texts.expectedEnd, end, endNote),
      ],
    );
  }

  Widget _figure(String label, String value, [String note = '']) {
    final styles = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: styles.bodyMedium),
              // A number is hard to read in two lines.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, style: styles.titleLarge),
              ),
              if (note.isNotEmpty) Text(note, style: styles.bodySmall),
            ],
          ),
        ),
      ),
    );
  }

  // Kinds --------------------------------------------------------------------

  /// Steps of backstitch can be long or short, so their number says little.
  Widget _linesLeft(AppLocalizations texts) {
    final session = widget.session;
    final (:squares, :skeins) = linesLeftOf(
      session.marks,
      widget.details.styleFor(session.chart),
    );
    final format = NumberFormat.decimalPattern(texts.localeName)
      ..maximumFractionDigits = 1;
    return Text(
      texts.linesLeft(format.format(squares), skeinsText(texts, skeins)),
      style: Theme.of(context).textTheme.bodySmall,
    );
  }

  Widget _kinds(AppLocalizations texts) {
    final done = <StitchKind, int>{}, all = <StitchKind, int>{};
    for (final kind in StitchKind.values) {
      for (final count in widget.session.counts) {
        all[kind] = (all[kind] ?? 0) + count.all.of(kind);
        done[kind] = (done[kind] ?? 0) + count.done.of(kind);
      }
    }
    return Column(
      children: [
        for (final kind in StitchKind.values)
          if (all[kind]! > 0)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 4,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 12,
                      children: [
                        Text(switch (kind) {
                          StitchKind.full => texts.crosses,
                          StitchKind.part => texts.showParts,
                          StitchKind.line => texts.backstitchSteps,
                          StitchKind.knot => texts.knots,
                          StitchKind.bead => texts.beads,
                        }),
                        Text(
                          texts.doneOfAll(
                            _format(texts, done[kind]!),
                            _format(texts, all[kind]!),
                          ),
                        ),
                      ],
                    ),
                    ExcludeSemantics(
                      child: LinearProgressIndicator(
                        value: done[kind]! / all[kind]!,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    if (kind == StitchKind.line && done[kind]! < all[kind]!)
                      _linesLeft(texts),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  // Calendar -----------------------------------------------------------------

  Widget _calendar(AppLocalizations texts) {
    final names = MaterialLocalizations.of(context);
    final days = _progress.days, today = _progress.today;
    final firstDay = names.firstDayOfWeekIndex;
    // Sunday is 7 in dates, and 0 here.
    final empty = (_month.weekday % 7 - firstDay + 7) % 7;
    final length = DateTime(_month.year, _month.month + 1, 0).day;
    final counts = [
      for (var i = 1; i <= length; i++)
        days[DateTime(_month.year, _month.month, i)] ?? 0,
    ];
    final most = counts.reduce(max), sum = counts.fold(0, (a, b) => a + b);
    final first = days.keys.fold(today, (a, b) => a.isBefore(b) ? a : b);
    final styles = Theme.of(context).textTheme;
    void go(int months) =>
        setState(() => _month = DateTime(_month.year, _month.month + months));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              tooltip: names.previousMonthTooltip,
              icon: const Icon(Icons.chevron_left),
              onPressed: _month.isAfter(first) ? () => go(-1) : null,
            ),
            Expanded(
              child: Text(
                DateFormat.yMMMM(texts.localeName).format(_month),
                style: styles.titleSmall,
                textAlign: TextAlign.center,
              ),
            ),
            IconButton(
              tooltip: names.nextMonthTooltip,
              icon: const Icon(Icons.chevron_right),
              onPressed: _month.isBefore(DateTime(today.year, today.month))
                  ? () => go(1)
                  : null,
            ),
          ],
        ),
        Text(
          texts.inThisMonth(texts.stitchCount(sum, _format(texts, sum))),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        ExcludeSemantics(
          child: Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Text(
                    names.narrowWeekdays[(firstDay + i) % 7],
                    style: styles.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        for (var week = 0; week * 7 < empty + length; week++)
          Row(
            children: [
              for (var i = week * 7 - empty + 1; i <= week * 7 - empty + 7; i++)
                Expanded(
                  child: i < 1 || i > length
                      ? const SizedBox()
                      : _day(texts, i, counts[i - 1], most),
                ),
            ],
          ),
      ],
    );
  }

  Widget _day(AppLocalizations texts, int number, int count, int most) {
    final day = DateTime(_month.year, _month.month, number);
    final colors = Theme.of(context).colorScheme;
    final styles = Theme.of(context).textTheme;
    final isToday = day == _progress.today;
    final color = count == 0
        ? null
        : Color.lerp(
            colors.surface,
            colors.primaryContainer,
            // Also a day with few stitches has to look different from none.
            0.35 + 0.65 * count / most,
          );
    return Semantics(
      container: true,
      button: count > 0,
      excludeSemantics: true,
      label:
          '${DateFormat.MMMMd(texts.localeName).format(day)}: '
          '${texts.stitchCount(count, _format(texts, count))}',
      onTap: count == 0 ? null : () => _openDay(day, count),
      child: Padding(
        padding: const EdgeInsets.all(1.5),
        child: Material(
          color: color ?? Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: isToday
                ? BorderSide(color: colors.primary, width: 2)
                : BorderSide(color: colors.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: count == 0 ? null : () => _openDay(day, count),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
                child: Column(
                  children: [
                    Text(
                      '$number',
                      style: styles.labelSmall!.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    if (count > 0)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _format(texts, count),
                          style: styles.titleSmall!.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
