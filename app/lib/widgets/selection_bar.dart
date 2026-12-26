import 'package:chart/chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../chart/chart_session.dart';
import '../chart/tool.dart';
import '../l10n/app_localizations.dart';

/// How many stitches are chosen, and what to do with them.
class SelectionBar extends StatelessWidget {
  const SelectionBar({super.key, required this.session});

  final ChartSession session;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final numbers = NumberFormat.decimalPattern(texts.localeName);
    final styles = Theme.of(context).textTheme;
    final selection = session.selection!;
    var all = 0, done = 0;
    for (final number in selection.numbers) {
      all++;
      if (session.marks.isDone(number)) done++;
    }
    return Card(
      margin: EdgeInsets.zero,
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    all == 0
                        ? texts.nothingChosen
                        : [
                            texts.stitchCount(all, numbers.format(all)),
                            if (done > 0) texts.doneOf(numbers.format(done)),
                          ].join(' · '),
                    style: styles.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: texts.cancel,
                  icon: const Icon(Icons.close),
                  onPressed: () => session.selection = null,
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                // First, so that they are in reach on a small phone too.
                if (all > done)
                  FilledButton.icon(
                    onPressed: () => session.markSelection(Mark.done),
                    icon: const Icon(Icons.check),
                    label: Text(texts.markDone),
                  ),
                if (done > 0)
                  OutlinedButton(
                    onPressed: session.isLocked
                        ? null
                        : () => session.markSelection(Mark.left),
                    child: Text(texts.markLeft),
                  ),
              ],
            ),
            if (selection.byGroup.length > 1)
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final group in selection.byGroup.keys)
                    FilterChip(
                      label: Text(switch (group) {
                        StitchGroup.crosses => texts.crosses,
                        StitchGroup.lines => texts.stitchBack,
                        StitchGroup.knots => texts.knots,
                        StitchGroup.beads => texts.beads,
                      }),
                      selected: selection.groups.contains(group),
                      onSelected: (isChosen) {
                        isChosen
                            ? selection.groups.add(group)
                            : selection.groups.remove(group);
                        session.selection = selection;
                      },
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
