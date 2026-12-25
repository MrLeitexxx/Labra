import 'package:chart/chart.dart';
import 'package:material_ui/material_ui.dart';

import '../chart/chart_session.dart';
import '../l10n/app_localizations.dart';
import 'symbol_box.dart';
import 'thread_list.dart';

/// Where the chosen square is, and every stitch in it.
class SquareCard extends StatelessWidget {
  const SquareCard({super.key, required this.session});

  final ChartSession session;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final (x, y) = session.selected!;
    final stitches = session.selectedStitches;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 3,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 12, right: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    texts.place(x + 1, y + 1),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: texts.close,
                  icon: const Icon(Icons.close),
                  onPressed: () => session.selected = null,
                ),
              ],
            ),
          ),
          if (stitches.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Text(texts.emptySquare),
            ),
          for (final number in stitches) _stitch(texts, number),
        ],
      ),
    );
  }

  Widget _stitch(AppLocalizations texts, int number) {
    final chart = session.chart;
    final place = chart.colorOf(number);
    final color = chart.palette[place - 1];
    final isHighlighted = session.look.highlighted.contains(place);
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.only(left: 12, right: 4),
      leading: SymbolBox(
        symbol: session.drawing.symbols[place - 1],
        color: color.color,
      ),
      title: Text(
        [
          color.title(texts, place),
          if (color.names.isNotEmpty) color.names,
        ].join(' · '),
      ),
      subtitle: Text(_kindOf(texts, chart, number)),
      trailing: IconButton(
        tooltip: isHighlighted ? texts.stopHighlighting : texts.highlight,
        isSelected: isHighlighted,
        icon: const Icon(Icons.border_color_outlined),
        selectedIcon: const Icon(Icons.border_color),
        onPressed: () => isHighlighted
            ? session.clearHighlight()
            : session.toggleHighlight(place),
      ),
    );
  }

  static String _kindOf(AppLocalizations texts, Chart chart, int number) =>
      switch (chart.kindOf(number)) {
        StitchKind.full => texts.stitchFull,
        StitchKind.part => switch (chart.parts[number - chart.firstPart].kind) {
          PartKind.quarter => texts.stitchQuarter,
          PartKind.half => texts.stitchHalf,
          PartKind.threeQuarter => texts.stitchThreeQuarter,
          PartKind.petite => texts.stitchPetite,
        },
        StitchKind.line =>
          switch (chart.pieces[number - chart.firstPiece].line.kind) {
            LineKind.backstitch => texts.stitchBack,
            LineKind.straight => texts.stitchStraight,
          },
        StitchKind.ornament =>
          switch (chart.ornaments[number - chart.firstOrnament].kind) {
            OrnamentKind.knot => texts.stitchKnot,
            OrnamentKind.bead => texts.stitchBead,
            OrnamentKind.sequin => texts.stitchSequin,
            OrnamentKind.button => texts.stitchButton,
          },
      };
}
