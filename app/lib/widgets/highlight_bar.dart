import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../chart/chart_session.dart';
import '../l10n/app_localizations.dart';
import 'symbol_box.dart';
import 'thread_list.dart';

/// Which colour is highlighted, how much of it there is, and a way to go to
/// the next stitch.
class HighlightBar extends StatelessWidget {
  const HighlightBar({
    super.key,
    required this.session,
    required this.onNext,
    this.isFlat = false,
  });

  final ChartSession session;
  final VoidCallback onNext;

  /// Takes less height, if there is enough width.
  final bool isFlat;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final numbers = NumberFormat.decimalPattern(texts.localeName);
    final number = session.highlightedColor!;
    final color = session.chart.palette[number - 1];
    final styles = Theme.of(context).textTheme;
    final all = session.highlightedCount;
    final next = Tooltip(
      message: texts.nextHint,
      child: FilledButton.icon(
        onPressed: all == 0 ? null : onNext,
        icon: const Icon(Icons.near_me_outlined),
        label: Text(texts.next),
      ),
    );
    return Card(
      margin: EdgeInsets.zero,
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Row(
              spacing: 12,
              children: [
                SymbolBox(
                  symbol: session.drawing.symbols[number - 1],
                  color: color.color,
                  size: 36,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        [
                          color.title(texts, number),
                          if (color.names.isNotEmpty) color.names,
                        ].join(' · '),
                        style: styles.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      ValueListenableBuilder(
                        valueListenable: session.onScreen,
                        builder: (context, here, _) => Text(
                          all == 0
                              ? _nothing(texts)
                              : session.look.onlyLeft
                              ? texts.highlightedLeft(
                                  numbers.format(all),
                                  numbers.format(here),
                                )
                              : texts.highlightedAll(
                                  numbers.format(all),
                                  numbers.format(here),
                                ),
                          style: styles.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isFlat) next,
                IconButton(
                  tooltip: texts.stopHighlighting,
                  icon: const Icon(Icons.close),
                  onPressed: session.clearHighlight,
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (!isFlat) next,
                if (session.hasOtherSymbols)
                  FilterChip(
                    label: Text(texts.wholeThread),
                    selected: session.highlightsWholeThread,
                    onSelected: session.highlightWholeThread,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _nothing(AppLocalizations texts) {
    final left = session.look.highlighted.fold(0, (sum, color) {
      final count = session.counts[color - 1];
      return sum + count.all.total - count.done.total;
    });
    return left == 0 ? texts.allDone : texts.notInView;
  }
}
