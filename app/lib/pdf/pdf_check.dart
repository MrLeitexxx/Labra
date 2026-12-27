import 'package:chart/chart.dart' hide Area;
import 'package:chart_files/chart_files.dart';
import 'package:chart_pdf/chart_pdf.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../chart/chart_session.dart';
import '../chart/stitch_colors.dart';
import '../chart/symbol_shapes.dart';
import '../l10n/app_localizations.dart';
import '../widgets/symbol_box.dart';
import '../widgets/thread_list.dart';
import 'page_view.dart';
import 'pdf_import.dart';
import 'thread_picker.dart';

/// What the user should check in a chart from a PDF, and what else is good to
/// know.
({List<String> leftOut, List<String> notes}) describePdf(
  AppLocalizations texts,
  PdfImport pdf,
) {
  final draft = pdf.draft;
  final leftOut = <String>[], notes = <String>[];
  final open = [
    for (final symbol in draft.symbols)
      if (symbol.count > 0 &&
          symbol.thread == null &&
          symbol.use != SymbolUse.nothing)
        symbol,
  ].length;
  final openLines = [
    for (final look in draft.lineLooks)
      if (look.isStitch && look.thread == null) look,
  ].length;
  if (open > 0) leftOut.add(texts.symbolsWithoutThread(open));
  if (openLines > 0) leftOut.add(texts.linesWithoutThread(openLines));
  if (draft.unusedThreads case final unused when unused.isNotEmpty) {
    leftOut.add(
      texts.threadsNotOnChart(
        unused
            .map((t) => t.threads.map((thread) => thread.fullCode).join(' + '))
            .join(', '),
      ),
    );
  }
  final numbers = NumberFormat.decimalPattern(texts.localeName);
  for (final Problem(:kind, :count) in pdf.opened.problems) {
    final number = numbers.format(count);
    if (kind == ProblemKind.unclearSquare) {
      leftOut.add(texts.problemUnclearSquare(count, number));
    } else if (kind == ProblemKind.outside) {
      leftOut.add(texts.problemOutside(count, number));
    } else if (kind != ProblemKind.unclearPart) {
      // The question about the corners says the rest.
      leftOut.add(texts.problemOther);
    }
  }
  final counts = pdf.printedCounts.values;
  final different = counts.where((c) => !c.$2).length;
  if (different > 0) {
    leftOut.add(texts.countsDiffer(different, counts.length));
  }
  final guessed =
      draft.symbols
          .where((s) => s.count > 0 && s.isGuess && s.use != SymbolUse.nothing)
          .length +
      draft.lineLooks.where((l) => l.isGuess && l.isStitch).length;
  if (guessed > 0) leftOut.add(texts.guessedThreads(guessed));

  if (counts.isNotEmpty && different == 0) {
    notes.add(texts.countsMatch(counts.length));
  }
  if (draft.splitCells.length case final split when split > 0) {
    notes.add(texts.problemUnclear(split, numbers.format(split)));
  }
  if (draft.symbols.any((s) => s.use == SymbolUse.half && s.count > 0)) {
    notes.add(texts.halvesNote);
  }
  final symbols = draft.symbols.where((s) => s.count > 0);
  final without = symbols.where((s) => s.path == null).length;
  // A chart with only colours has none, so there is nothing to explain.
  if (without > 0 && without < symbols.length) {
    notes.add(texts.someOwnSymbols(without));
  }
  notes.add(texts.pdfNote);
  return (leftOut: leftOut, notes: notes);
}

/// Everything that a chart from a PDF has to correct as a whole.
class PdfTools extends StatelessWidget {
  const PdfTools({
    super.key,
    required this.pdf,
    required this.onChanged,
    required this.onShowPlace,
  });

  final PdfImport pdf;
  final VoidCallback onChanged, onShowPlace;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final draft = pdf.draft;
    final corners = draft.isCornerSure ? 0 : draft.singleCorners;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          if (corners > 0) ...[
            Text(
              texts.cornerQuestion(
                corners,
                NumberFormat.decimalPattern(texts.localeName).format(corners),
              ),
            ),
            SegmentedButton<CornerMeaning>(
              segments: [
                ButtonSegment(
                  value: CornerMeaning.threeQuarter,
                  label: Text(texts.stitchThreeQuarter),
                ),
                ButtonSegment(
                  value: CornerMeaning.quarter,
                  label: Text(texts.stitchQuarter),
                ),
              ],
              selected: {draft.cornerMeaning},
              onSelectionChanged: (chosen) {
                pdf.change((draft) => draft.cornerMeaning = chosen.single);
                onChanged();
              },
            ),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => PdfScreen(
                      reader: pdf.reader,
                      page: draft.places.firstOrNull?.page ?? 0,
                    ),
                  ),
                ),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(texts.seePdf),
              ),
              OutlinedButton.icon(
                onPressed: onShowPlace,
                icon: const Icon(Icons.crop_free),
                label: Text(texts.chartWrong),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Something with a thread of its own: a symbol, or a kind of line.
typedef PdfRowAt = ({int? symbol, int? line});

/// Everything on the chart, with what still needs the user first.
List<PdfRowAt> rowsOf(PdfImport pdf) {
  final PdfDraft(:symbols, :lineLooks) = pdf.draft;
  final counts = pdf.printedCounts;
  int rank(DraftThread? thread, bool isUsed, bool isGuess) => !isUsed
      ? 3
      : thread == null
      ? 0
      : isGuess || counts[thread.key]?.$2 == false
      ? 1
      : 2;
  final all = [
    for (final (i, s) in symbols.indexed)
      if (s.count > 0)
        (
          rank(s.thread, s.use != SymbolUse.nothing, s.isGuess),
          (symbol: i, line: null as int?),
        ),
    for (final (i, l) in lineLooks.indexed)
      (rank(l.thread, l.isStitch, l.isGuess), (symbol: null as int?, line: i)),
  ];
  return [
    for (var r = 0; r < 4; r++)
      for (final (own, row) in all)
        if (own == r) row,
  ];
}

/// One symbol or kind of line, with its thread. Tap it to choose another one.
class PdfRow extends StatelessWidget {
  const PdfRow({
    super.key,
    required this.pdf,
    required this.row,
    required this.session,
    required this.onOpen,
  });

  final PdfImport pdf;
  final PdfRowAt row;

  /// Shows the chart as it is now.
  final ChartSession session;

  /// Shows the screen to correct this one.
  final ValueChanged<Widget> onOpen;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final numbers = NumberFormat.decimalPattern(texts.localeName);
    final Widget picture, picker;
    final DraftThread? thread;
    final bool isUsed, isGuess;
    final String amount;
    final int number;
    if (row.symbol case final index?) {
      final symbol = pdf.draft.symbols[index];
      number = pdf.built.symbolColors[index];
      thread = symbol.thread;
      isUsed = symbol.use != SymbolUse.nothing;
      isGuess = symbol.isGuess;
      picker = ThreadPicker.symbol(pdf, symbol);
      final color = number > 0
          ? session.chart.palette[number - 1].color
          : thread?.color ?? symbol.color;
      picture = SymbolBox(
        symbol: number > 0
            ? session.drawing.symbols[number - 1]
            : readSymbol(symbol.path ?? '') ?? Path(),
        color: color,
        size: 36,
      );
      if (number > 0) {
        // Its backstitch has a line of its own.
        final tally = Tally()
          ..add(session.counts[number - 1].all)
          ..lines = 0
          ..length = 0;
        amount = amountsOf(texts, tally, Tally()).join(', ');
      } else {
        amount = numbers.format(symbol.count);
      }
    } else {
      final index = row.line!, look = pdf.draft.lineLooks[index];
      number = pdf.built.lineColors[index];
      thread = look.thread;
      isUsed = look.isStitch;
      isGuess = look.isGuess;
      picker = ThreadPicker.line(pdf, look);
      picture = _LineBox(look.color, isDashed: look.isDashed);
      amount = texts.backstitchLength(
        numbers.format(pdf.lengthOf(index).round()),
      );
    }
    final printed = thread == null || row.symbol == null
        ? null
        : pdf.printedCounts[thread.key];
    final names = {
      for (final t in thread?.threads ?? const <Thread>[])
        if (t.name.isNotEmpty) t.name,
    }.join(' + ');
    final warning = !isUsed
        ? null
        : thread == null
        ? texts.noThreadYet
        : isGuess
        ? texts.chosenByColor
        : printed != null && !printed.$2
        ? texts.listSays(numbers.format(printed.$1))
        : null;
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      leading: picture,
      title: Text(
        !isUsed
            ? texts.notAStitch
            : thread == null
            ? texts.unnamedColor(number)
            : thread.threads.map((t) => t.fullCode).join(' + '),
      ),
      subtitle: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: [if (isUsed && names.isNotEmpty) names, amount].join('\n'),
            ),
            if (warning != null)
              TextSpan(
                text: '\n$warning',
                style: TextStyle(
                  color: colors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
      trailing: const Icon(Icons.edit_outlined),
      onTap: () => onOpen(picker),
    );
  }
}

/// A line as the PDF draws it.
class _LineBox extends StatelessWidget {
  const _LineBox(this.color, {required this.isDashed});

  final int color;
  final bool isDashed;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 36,
      height: 36,
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(4),
      ),
      child: CustomPaint(painter: _LinePainter(color, isDashed)),
    ),
  );
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.color, this.isDashed);

  final int color;
  final bool isDashed;

  @override
  void paint(Canvas canvas, Size size) {
    // On the paper of the PDF, or on grey if it's as light as that.
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(4)),
      Paint()
        ..color = lightness(color) > 215
            ? const Color(0xff808080)
            : const Color(0xffffffff),
    );
    final line = Paint()
      ..color = Color(opaque(color))
      ..strokeWidth = 4;
    final from = Offset(6, size.height - 6), to = Offset(size.width - 6, 6);
    final pieces = isDashed
        ? const [(0.0, .25), (.4, .6), (.75, 1.0)]
        : const [(0.0, 1.0)];
    for (final (a, b) in pieces) {
      canvas.drawLine(
        Offset.lerp(from, to, a)!,
        Offset.lerp(from, to, b)!,
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.color != color || old.isDashed != isDashed;
}
