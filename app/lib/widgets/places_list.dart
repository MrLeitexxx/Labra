import 'package:chart/chart.dart';
import 'package:material_ui/material_ui.dart';

import '../chart/chart_drawing.dart';
import '../chart/chart_session.dart';
import '../l10n/app_localizations.dart';
import 'square_card.dart';
import 'symbol_box.dart';
import 'thread_list.dart';

/// Parked threads, and mistakes to unpick. Tap one to go there.
class PlacesList extends StatelessWidget {
  const PlacesList({super.key, required this.session, required this.onGo});

  final ChartSession session;
  final void Function(int number) onGo;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) {
      final texts = AppLocalizations.of(context);
      // By thread, so that several needles with the same one are together.
      final parked = session.marks.parked.toList()
        ..sort((a, b) {
          final byColor = session.chart
              .colorOf(a)
              .compareTo(session.chart.colorOf(b));
          return byColor != 0 ? byColor : a.compareTo(b);
        });
      final mistakes = session.marks.mistakes.toList()..sort();
      return CustomScrollView(
        slivers: [
          _title(context, texts.parkedThreads, parked.length),
          if (parked.isEmpty) _hint(texts.noParked),
          _items(texts, parked),
          _title(context, texts.mistakes, mistakes.length),
          if (mistakes.isEmpty) _hint(texts.noMistakes),
          _items(texts, mistakes),
          SliverPadding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom + 12,
            ),
          ),
        ],
      );
    },
  );

  static Widget _title(BuildContext context, String title, int count) =>
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
          child: Semantics(
            header: true,
            child: Text(
              count == 0 ? title : '$title ($count)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
      );

  static Widget _hint(String text) => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: Text(text),
    ),
  );

  Widget _items(AppLocalizations texts, List<int> numbers) =>
      SliverList.builder(
        itemCount: numbers.length,
        itemBuilder: (context, i) => _item(context, texts, numbers[i]),
      );

  Widget _item(BuildContext context, AppLocalizations texts, int number) {
    final chart = session.chart;
    final place = chart.colorOf(number);
    final (:x, :y) = chart.middleOf(number);
    final isParked = session.marks[number].corner != null;
    // Nothing should be stitched in a bare square, so it has no thread.
    final color = place == 0 ? null : chart.palette[place - 1];
    return ListTile(
      leading: color == null
          ? const SizedBox(
              width: 32,
              child: Icon(Icons.close, color: ChartDrawing.mistakeColor),
            )
          : SymbolBox(
              symbol: session.drawing.symbols[place - 1],
              color: color.color,
            ),
      title: Text(color?.title(texts, place) ?? texts.bareSquare),
      subtitle: Text(
        [
          texts.place(
            x.floor().clamp(0, chart.width - 1) + 1,
            y.floor().clamp(0, chart.height - 1) + 1,
          ),
          if (session.marks[number].corner case final corner?)
            SquareCard.cornerName(texts, corner),
        ].join(' · '),
      ),
      trailing: IconButton(
        tooltip: isParked ? texts.removeParked : texts.removeMistake,
        icon: const Icon(Icons.check),
        onPressed: () => session.markAll([number], Mark.left),
      ),
      onTap: () => onGo(number),
    );
  }
}
