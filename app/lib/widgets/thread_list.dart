import 'package:chart/chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../chart/chart_session.dart';
import '../l10n/app_localizations.dart';
import 'symbol_box.dart';

/// How a thread is called on screen.
extension ThreadTexts on ChartColor {
  String title(AppLocalizations texts, int number) =>
      code.isEmpty ? texts.unnamedColor(number) : code;

  String get names => threads
      .map((thread) => thread.name)
      .where((name) => name.isNotEmpty)
      .toSet()
      .join(' + ');

  /// Such as `Black · 2 strands`.
  String subtitle(AppLocalizations texts) => [
    if (names.isNotEmpty) names,
    if (threads.length == 1)
      if (threads.single.strands case final strands?) texts.strands(strands),
  ].join(' · ');
}

/// How much there is of each kind of stitch, and how much of it is left. Such
/// as `120 full` and `8 of 30 left part`.
List<String> amountsOf(AppLocalizations texts, Tally all, Tally done) {
  final numbers = NumberFormat.decimalPattern(texts.localeName);
  String count(int all, int done) => done == 0
      ? numbers.format(all)
      : done == all
      ? texts.allDone
      : texts.leftOf(numbers.format(all - done), numbers.format(all));
  return [
    if (all.total == 0) texts.noStitches,
    if (all.full > 0) '${count(all.full, done.full)} ${texts.fullStitches}',
    if (all.parts > 0) '${count(all.parts, done.parts)} ${texts.partStitches}',
    if (all.lines > 0)
      done.lines == all.lines
          ? '${texts.allDone} ${texts.backstitches}'
          : done.lines == 0
          ? texts.backstitchLength(numbers.format(all.length.round()))
          : texts.backstitchLeft(
              numbers.format((all.length - done.length).round()),
              numbers.format(all.length.round()),
            ),
    if (all.knots > 0) '${count(all.knots, done.knots)} ${texts.knotStitches}',
    if (all.beads > 0) '${count(all.beads, done.beads)} ${texts.beadStitches}',
  ];
}

/// All threads of a chart. Tap one to highlight it.
class ThreadList extends StatefulWidget {
  const ThreadList({super.key, required this.session, this.onChosen});

  final ChartSession session;

  /// Called after the user chose a thread to highlight.
  final VoidCallback? onChosen;

  @override
  State<ThreadList> createState() => _ThreadListState();
}

class _ThreadListState extends State<ThreadList> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final session = widget.session;
    final palette = session.chart.palette;
    final wanted = _search.trim().toLowerCase();
    final shown = [
      for (final (i, color) in palette.indexed)
        if (wanted.isEmpty ||
            color.code.toLowerCase().contains(wanted) ||
            color.names.toLowerCase().contains(wanted))
          i,
    ];
    return Column(
      children: [
        // A short list doesn't need searching.
        if (palette.length > 12)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              onChanged: (text) => setState(() => _search = text),
              decoration: InputDecoration(
                hintText: texts.findThread,
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border: const OutlineInputBorder(),
              ),
            ),
          ),
        Expanded(
          child: shown.isEmpty
              ? Center(child: Text(texts.noThreadFound))
              : ListenableBuilder(
                  listenable: session,
                  builder: (context, _) => ListView.builder(
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.paddingOf(context).bottom + 8,
                    ),
                    itemCount: shown.length,
                    itemBuilder: (context, at) => _item(texts, shown[at]),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _item(AppLocalizations texts, int index) {
    final session = widget.session;
    final color = session.chart.palette[index];
    final subtitle = color.subtitle(texts);
    final ColorCount(:all, :done) = session.counts[index];
    return ListTile(
      selected: session.look.highlighted.contains(index + 1),
      selectedTileColor: Theme.of(context).colorScheme.secondaryContainer,
      selectedColor: Theme.of(context).colorScheme.onSecondaryContainer,
      leading: SymbolBox(
        symbol: session.drawing.symbols[index],
        color: color.color,
        size: 36,
      ),
      title: Text(color.title(texts, index + 1)),
      subtitle: Text(
        [
          if (subtitle.isNotEmpty) subtitle,
          amountsOf(texts, all, done).join(', '),
        ].join('\n'),
      ),
      onTap: () {
        session.toggleHighlight(index + 1);
        if (session.look.isHighlighting) widget.onChosen?.call();
      },
    );
  }
}
