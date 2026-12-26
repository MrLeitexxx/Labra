import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../chart/chart_session.dart';
import '../l10n/app_localizations.dart';
import '../percent.dart';
import 'symbol_box.dart';
import 'thread_list.dart';
import 'thread_search.dart';

/// Such as `about 0.4`, because nobody can know it exactly.
String skeinsText(AppLocalizations texts, double skeins) {
  final format = NumberFormat.decimalPattern(texts.localeName)
    ..maximumFractionDigits = 1;
  return skeins < 0.1
      ? texts.lessSkeins(format.format(0.1))
      : texts.aboutSkeins(format.format(skeins));
}

/// Everything about one line of the thread list, and a way to use another
/// thread for it.
class ThreadCard extends StatelessWidget {
  const ThreadCard({
    super.key,
    required this.session,
    required this.number,
    required this.details,
    required this.onChange,
  });

  final ChartSession session;

  /// The place in the palette, counted from 1.
  final int number;
  final ProjectDetails details;

  /// Gets the chart with other threads.
  final ValueChanged<MarkHistory> onChange;

  ChartColor get _color => session.chart.palette[number - 1];

  Future<void> _replace(BuildContext context) async {
    final texts = AppLocalizations.of(context);
    final color = _color;
    Thread? old = color.threads.firstOrNull;
    if (color.threads.length > 1) {
      old = await showDialog<Thread>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(texts.whichThread),
          children: [
            for (final thread in color.threads)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, thread),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text('${thread.fullCode} ${thread.name}'.trim()),
                ),
              ),
          ],
        ),
      );
      if (old == null || !context.mounted) return;
    }
    // A mix of two says little about one of them.
    final look = color.threads.length > 1
        ? _known(old!) ?? color.color
        : color.color;
    final choice = await chooseThread(
      context,
      title: old == null
          ? texts.chooseThread
          : texts.replaceTitle(old.fullCode),
      color: look,
      without: old,
    );
    if (choice == null) return;
    final next = choice.threads.single;
    if (old != null && old.isSameAs(next)) return;
    onChange(
      old == null
          ? setThread(session.history, number, next, choice.color ?? look)
          : replaceThread(
              session.history,
              old,
              next,
              choice.color ?? look,
              colorOf: _known,
            ),
    );
  }

  static int? _known(Thread thread) =>
      ThreadBrand.named(thread.brand)?.find(thread.code)?.color;

  void _restore() {
    final color = _color;
    // Of a blend, maybe only one thread was replaced.
    final changed = color.threads.firstWhere(
      (thread) => !color.original!.threads.any(thread.isSameAs),
      orElse: () => color.threads.first,
    );
    onChange(restoreThread(session.history, changed));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) {
      final texts = AppLocalizations.of(context);
      final styles = Theme.of(context).textTheme;
      final color = _color;
      final ColorCount(:all, :done) = session.counts[number - 1];
      final original = color.original;
      final needs = needsOf(session.marks, details.styleFor(session.chart));
      return AlertDialog(
        scrollable: true,
        title: Row(
          spacing: 12,
          children: [
            SymbolBox(
              symbol: session.drawing.symbols[number - 1],
              color: color.color,
              size: 40,
            ),
            Expanded(child: Text(color.title(texts, number))),
          ],
        ),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            if (color.subtitle(texts) case final text when text.isNotEmpty)
              Text(text, style: styles.titleSmall),
            for (final amount in amountsOf(texts, all, done)) Text(amount),
            if (all.total > 0)
              Text(
                texts.percentDone(
                  percentOf(texts.localeName, done.total, all.total),
                ),
              ),
            for (final need in needs)
              if (color.threads.any(
                (thread) => need.thread?.isSameAs(thread) ?? false,
              ))
                if (need.beads == 0)
                  Text(
                    texts.needsOf(
                      need.thread!.fullCode,
                      skeinsText(texts, need.exactSkeins),
                    ),
                  ),
            if (original != null)
              Text(
                original.threads.isEmpty
                    ? texts.originalNone
                    : texts.originalThread(original.code),
              ),
            const SizedBox(height: 4),
            FilledButton.tonalIcon(
              onPressed: () => _replace(context),
              icon: const Icon(Icons.swap_horiz),
              label: Text(
                color.threads.isEmpty ? texts.chooseThread : texts.replace,
              ),
            ),
            if (original != null)
              TextButton.icon(
                onPressed: _restore,
                icon: const Icon(Icons.settings_backup_restore),
                label: Text(texts.restoreThread),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(texts.close),
          ),
        ],
      );
    },
  );
}
