import 'package:chart/chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../chart/chart_session.dart';
import '../l10n/app_localizations.dart';
import '../saving/settings.dart';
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
/// as `120 full` and `30 part, 8 left`.
List<String> amountsOf(AppLocalizations texts, Tally all, Tally done) {
  final numbers = NumberFormat.decimalPattern(texts.localeName);
  String kind(int all, int done, String name) => [
    '${numbers.format(all)} $name',
    if (done == all)
      texts.allDone
    else if (done > 0)
      texts.amountLeft(numbers.format(all - done)),
  ].join(', ');
  return [
    if (all.total == 0) texts.noStitches,
    if (all.full > 0) kind(all.full, done.full, texts.fullStitches),
    if (all.parts > 0) kind(all.parts, done.parts, texts.partStitches),
    if (all.lines > 0)
      [
        texts.backstitchLength(numbers.format(all.length.round())),
        if (done.lines == all.lines)
          texts.allDone
        else if (done.lines > 0)
          texts.amountLeft(numbers.format((all.length - done.length).ceil())),
      ].join(', '),
    if (all.knots > 0) kind(all.knots, done.knots, texts.knotStitches),
    if (all.beads > 0) kind(all.beads, done.beads, texts.beadStitches),
  ];
}

enum ThreadOrder {
  /// As in the file.
  pattern,
  number,
  mostLeft,

  /// To finish a colour and put it away. Those that are done come last.
  nearlyDone;

  String title(AppLocalizations texts) => switch (this) {
    pattern => texts.orderPattern,
    number => texts.orderNumber,
    mostLeft => texts.orderMostLeft,
    nearlyDone => texts.orderNearlyDone,
  };

  /// The places in the palette, counted from 0.
  List<int> of(ChartSession session) {
    final palette = session.chart.palette, counts = session.counts;
    int left(int i) => counts[i].all.total - counts[i].done.total;
    final compare = switch (this) {
      pattern => (int a, int b) => 0,
      number => (int a, int b) => switch ((
        palette[a].threads.firstOrNull,
        palette[b].threads.firstOrNull,
      )) {
        (final a?, final b?) => compareThreads(a, b),
        (null, null) => 0,
        (null, _) => 1,
        _ => -1,
      },
      mostLeft => (int a, int b) => left(b).compareTo(left(a)),
      nearlyDone =>
        (int a, int b) => (left(a) == 0) == (left(b) == 0)
            ? left(a).compareTo(left(b))
            : left(a) == 0
            ? 1
            : -1,
    };
    // Those that are equal stay as in the pattern.
    return List.generate(palette.length, (i) => i)..sort((a, b) {
      final result = compare(a, b);
      return result != 0 ? result : a.compareTo(b);
    });
  }
}

/// All threads of a chart. Tap one to highlight it.
class ThreadList extends StatefulWidget {
  const ThreadList({
    super.key,
    required this.session,
    this.settings,
    this.onChosen,
    this.onDetails,
  });

  final ChartSession session;

  /// Remembers the order.
  final Settings? settings;

  /// Shows everything about one thread, by its place counted from 1.
  final ValueChanged<int>? onDetails;

  /// Called after the user chose a thread to highlight.
  final VoidCallback? onChosen;

  @override
  State<ThreadList> createState() => _ThreadListState();
}

class _ThreadListState extends State<ThreadList> {
  String _search = '';
  late var _order =
      ThreadOrder.values.asNameMap()[widget.settings?['threadOrder']] ??
      ThreadOrder.pattern;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session,
    builder: (context, _) {
      final texts = AppLocalizations.of(context);
      final palette = widget.session.chart.palette;
      final wanted = _search.trim().toLowerCase();
      final shown = [
        for (final i in _order.of(widget.session))
          if (wanted.isEmpty ||
              palette[i].code.toLowerCase().contains(wanted) ||
              palette[i].names.toLowerCase().contains(wanted))
            i,
      ];
      return Column(
        children: [
          // A short list doesn't need these.
          if (palette.length > 3)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 4, 4),
              child: Row(
                children: [
                  Expanded(
                    child: palette.length > 12
                        ? _searchField(texts)
                        : Text(
                            _order.title(texts),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                  ),
                  _orderMenu(texts),
                ],
              ),
            ),
          Expanded(
            child: shown.isEmpty
                ? Center(child: Text(texts.noThreadFound))
                : ListView.builder(
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.paddingOf(context).bottom + 8,
                    ),
                    itemCount: shown.length,
                    itemBuilder: (context, at) => _item(texts, shown[at]),
                  ),
          ),
        ],
      );
    },
  );

  Widget _searchField(AppLocalizations texts) => TextField(
    onChanged: (text) => setState(() => _search = text),
    decoration: InputDecoration(
      hintText: texts.findThread,
      prefixIcon: const Icon(Icons.search),
      isDense: true,
      border: const OutlineInputBorder(),
    ),
  );

  Widget _orderMenu(AppLocalizations texts) => PopupMenuButton<ThreadOrder>(
    tooltip: texts.sortThreads,
    icon: const Icon(Icons.sort),
    onSelected: (order) {
      setState(() => _order = order);
      widget.settings?.set('threadOrder', order.name);
    },
    itemBuilder: (_) => [
      for (final order in ThreadOrder.values)
        CheckedPopupMenuItem(
          value: order,
          checked: order == _order,
          child: Text(order.title(texts)),
        ),
    ],
  );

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
          amountsOf(texts, all, done).join(' · '),
        ].join('\n'),
      ),
      contentPadding: const EdgeInsets.only(left: 12, right: 4),
      trailing: widget.onDetails == null
          ? null
          : IconButton(
              tooltip: texts.aboutThread(color.title(texts, index + 1)),
              icon: const Icon(Icons.info_outline),
              onPressed: () => widget.onDetails!(index + 1),
            ),
      onTap: () {
        session.toggleHighlight(index + 1);
        if (session.look.isHighlighting) widget.onChosen?.call();
      },
    );
  }
}
