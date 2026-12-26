import 'package:chart/chart.dart';
import 'package:material_ui/material_ui.dart';

import '../chart/chart_look.dart';
import '../chart/chart_session.dart';
import '../chart/stitch_colors.dart';
import '../l10n/app_localizations.dart';

/// How to show the chart. Every change can be seen at once.
class LookSettings extends StatelessWidget {
  const LookSettings({
    super.key,
    required this.session,
    required this.onChange,
  });

  final ChartSession session;

  /// Gets the marks with a chart that is stitched in another way.
  final ValueChanged<MarkHistory> onChange;

  static const highlightColors = [
    0xffe600, 0xff9100, 0xff3d9a, 0x00e5ff, 0x76ff03, 0xb388ff, //
  ];

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final look = session.look, chart = session.chart;
        Widget toggle(
          String title,
          bool value,
          ChartLook Function(bool value) change,
        ) => SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(title),
          value: value,
          onChanged: (value) => session.look = change(value),
        );

        return ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            20 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            _Title(texts.squares),
            _Choice(
              selected: look.squares,
              names: {
                SquareStyle.colorsAndSymbols: texts.colorsAndSymbols,
                SquareStyle.symbols: texts.symbolsOnly,
                SquareStyle.colors: texts.colorsOnly,
              },
              onSelected: (squares) =>
                  session.look = look.copyWith(squares: squares),
            ),
            toggle(
              texts.darkFabric,
              look.isDark,
              (value) => look.copyWith(isDark: value),
            ),
            _Title(texts.highlighting),
            Text(texts.highlightColor),
            Wrap(
              children: [
                for (final (i, color) in highlightColors.indexed)
                  Semantics(
                    selected: look.highlightColor == color,
                    child: IconButton(
                      tooltip: texts.highlightColorNumber(i + 1),
                      icon: CircleAvatar(
                        radius: 15,
                        backgroundColor: Color(opaque(color)),
                        child: look.highlightColor == color
                            ? const Icon(Icons.check, color: Colors.black)
                            : null,
                      ),
                      onPressed: () =>
                          session.look = look.copyWith(highlightColor: color),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(texts.otherStitches),
            const SizedBox(height: 8),
            _Choice(
              selected: look.rest,
              names: {
                RestStyle.faded: texts.restFaded,
                RestStyle.gray: texts.restGray,
                RestStyle.hidden: texts.restHidden,
              },
              onSelected: (rest) => session.look = look.copyWith(rest: rest),
            ),
            // Backstitch or beads over faded crosses use it too.
            if (look.rest != RestStyle.hidden || look.layers.isOverCrosses) ...[
              const SizedBox(height: 12),
              Text(texts.fading),
              Slider(
                value: look.fading,
                min: 0.2,
                max: 0.95,
                divisions: 15,
                label: '${(look.fading * 100).round()}%',
                onChanged: (fading) =>
                    session.look = look.copyWith(fading: fading),
              ),
            ],
            toggle(
              texts.onlyLeft,
              look.onlyLeft,
              (value) => look.copyWith(onlyLeft: value),
            ),
            _Title(texts.doneStitches),
            _Choice(
              selected: look.done,
              names: {
                DoneStyle.faded: texts.doneFaded,
                DoneStyle.filled: texts.doneFilled,
                DoneStyle.crossed: texts.doneCrossed,
                DoneStyle.hidden: texts.doneHidden,
              },
              onSelected: (done) => session.look = look.copyWith(done: done),
            ),
            if (chart.lines.isNotEmpty) ...[
              _Title(texts.backstitchColors),
              _Choice(
                selected: look.lineColors,
                names: {
                  LineColors.thread: texts.linesThread,
                  if (chart.palette.any((color) => color.lineColor != null))
                    LineColors.file: texts.linesFile,
                  LineColors.bright: texts.linesBright,
                },
                onSelected: (colors) =>
                    session.look = look.copyWith(lineColors: colors),
              ),
            ],
            if (chart.unclear.isNotEmpty) ...[
              _Title(texts.pairs),
              Text(texts.pairsText),
              const SizedBox(height: 8),
              _Choice(
                selected: PairStyle.of(chart),
                names: {
                  PairStyle.same: texts.pairsSame,
                  PairStyle.darkLarge: texts.pairsDark,
                  PairStyle.lightLarge: texts.pairsLight,
                },
                onSelected: (style) =>
                    onChange(style!.applyTo(session.history)),
              ),
            ],
            _Title(texts.alsoShow),
            if (chart.parts.isNotEmpty)
              toggle(
                texts.showParts,
                look.showParts,
                (value) => look.copyWith(showParts: value),
              ),
            if (chart.ornaments.isNotEmpty)
              toggle(
                texts.showOrnaments,
                look.showOrnaments,
                (value) => look.copyWith(showOrnaments: value),
              ),
            toggle(
              texts.showCenter,
              look.showCenter,
              (value) => look.copyWith(showCenter: value),
            ),
            toggle(
              texts.overview,
              look.showMap,
              (value) => look.copyWith(showMap: value),
            ),
            _Title(texts.buttonSide),
            _Choice(
              selected: look.buttonsOnLeft,
              names: {true: texts.sideLeft, false: texts.sideRight},
              onSelected: (left) =>
                  session.look = look.copyWith(buttonsOnLeft: left),
            ),
          ],
        );
      },
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}

/// One of a few options. Goes on to the next line if the texts are large.
class _Choice<T> extends StatelessWidget {
  const _Choice({
    required this.selected,
    required this.names,
    required this.onSelected,
  });

  final T selected;
  final Map<T, String> names;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final MapEntry(key: option, value: name) in names.entries)
        ChoiceChip(
          label: Text(name),
          selected: option == selected,
          onSelected: (_) => onSelected(option),
        ),
    ],
  );
}
