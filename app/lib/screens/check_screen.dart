import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../chart/chart_session.dart';
import '../chart/small_chart.dart';
import '../l10n/app_localizations.dart';
import '../pdf/pdf_check.dart';
import '../pdf/pdf_import.dart';
import '../widgets/symbol_box.dart';
import '../widgets/thread_list.dart';

/// Shows what Labra read from a file, before the user starts to stitch from
/// it: the size, how much there is of each thread, and what is missing.
class CheckScreen extends StatefulWidget {
  const CheckScreen({
    super.key,
    required this.opened,
    required this.title,
    required this.onStart,
    this.pdf,
  });

  final OpenedChart opened;
  final String title;

  /// Where the chart comes from, if it's a PDF. The user can correct it then,
  /// and [PdfImport.opened] is the chart.
  final PdfImport? pdf;

  /// Called when the user wants to use this chart. Going back means that they
  /// don't.
  final VoidCallback onStart;

  @override
  State<CheckScreen> createState() => _CheckScreenState();
}

class _CheckScreenState extends State<CheckScreen> {
  late var _session = _newSession();

  OpenedChart get _opened => widget.pdf?.opened ?? widget.opened;

  ChartSession _newSession() =>
      ChartSession(MarkHistory(_opened.marks), title: widget.title);

  /// Shows the chart after the user has corrected something.
  void _update() {
    if (!mounted) return;
    final old = _session;
    setState(() => _session = _newSession());
    // The picture of the chart still listens to it until then.
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  /// Opens [screen], where the user can change the PDF's chart.
  Future<void> _correct(Widget screen) async {
    final before = _opened;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    if (!identical(before, _opened)) _update();
  }

  Future<void> _showPlace() async {
    if (await showWhereChartIs(context, widget.pdf!)) _update();
  }

  @override
  void dispose() {
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final styles = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final palette = _session.chart.palette;
    final pdf = widget.pdf;
    final (:leftOut, :notes) = pdf == null
        ? describeProblems(texts, _opened)
        : describePdf(texts, pdf);
    final above = [
      _summary(texts, styles),
      if (leftOut.isEmpty)
        _Note(
          icon: Icons.check_circle_outline,
          title: texts.nothingLeftOut,
          color: colors.secondaryContainer,
          onColor: colors.onSecondaryContainer,
        )
      else
        _Note(
          icon: Icons.warning_amber,
          title: pdf == null ? texts.leftOut : texts.checkThis,
          lines: leftOut,
          color: colors.errorContainer,
          onColor: colors.onErrorContainer,
        ),
      if (notes.isNotEmpty)
        _Note(
          icon: Icons.info_outline,
          title: texts.goodToKnow,
          lines: notes,
          color: colors.surfaceContainerHighest,
          onColor: colors.onSurface,
        ),
      if (pdf != null)
        PdfTools(pdf: pdf, onChanged: _update, onShowPlace: _showPlace),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Semantics(
              header: true,
              child: Text(
                texts.threadCount(palette.length),
                style: styles.titleMedium,
              ),
            ),
            Text(pdf == null ? texts.compareCounts : texts.tapToCorrect),
          ],
        ),
      ),
    ];
    final rows = pdf == null
        ? [for (var i = 0; i < palette.length; i++) () => _thread(texts, i)]
        : [
            for (final row in rowsOf(pdf))
              () => PdfRow(
                pdf: pdf,
                row: row,
                session: _session,
                onOpen: _correct,
              ),
          ];
    return Scaffold(
      appBar: AppBar(title: Text(texts.checkChart)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 700),
                  child: ListView.builder(
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: above.length + rows.length,
                    itemBuilder: (context, i) =>
                        i < above.length ? above[i] : rows[i - above.length](),
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: OverflowBar(
                spacing: 8,
                overflowAlignment: OverflowBarAlignment.center,
                children: [
                  TextButton(
                    onPressed: () => Navigator.maybePop(context),
                    child: Text(texts.cancel),
                  ),
                  FilledButton(
                    onPressed: widget.onStart,
                    child: Text(texts.startStitching),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summary(AppLocalizations texts, TextTheme styles) {
    final chart = _session.chart;
    final all = Tally();
    for (final count in _session.counts) {
      all.add(count.all);
    }
    final amounts = amountsOf(texts, all, Tally());
    // Very long charts still need something to see.
    final scale =
        110 / (chart.width > chart.height ? chart.width : chart.height);
    final picture = ExcludeSemantics(
      child: SizedBox(
        width: (chart.width * scale).clamp(24, 110),
        height: (chart.height * scale).clamp(24, 110),
        child: SmallChart(_session),
      ),
    );
    final about = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(
          widget.title,
          style: styles.titleLarge,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        Text(texts.chartSize(chart.width, chart.height)),
        for (final amount in amounts) Text(amount),
      ],
    );
    // Large text needs the whole width.
    final isNarrow =
        MediaQuery.sizeOf(context).width <
        MediaQuery.textScalerOf(context).scale(280);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Flex(
        direction: isNarrow ? Axis.vertical : Axis.horizontal,
        mainAxisSize: isNarrow ? MainAxisSize.min : MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          picture,
          if (isNarrow) about else Expanded(child: about),
        ],
      ),
    );
  }

  Widget _thread(AppLocalizations texts, int index) {
    final color = _session.chart.palette[index];
    return ListTile(
      leading: SymbolBox(
        symbol: _session.drawing.symbols[index],
        color: color.color,
        size: 36,
      ),
      title: Text(color.title(texts, index + 1)),
      subtitle: Text(
        [
          if (color.subtitle(texts) case final text when text.isNotEmpty) text,
          amountsOf(texts, _session.counts[index].all, Tally()).join(', '),
        ].join('\n'),
      ),
    );
  }
}

/// A coloured box with something to know about the chart.
class _Note extends StatelessWidget {
  const _Note({
    required this.icon,
    required this.title,
    required this.color,
    required this.onColor,
    this.lines = const [],
  });

  final IconData icon;
  final String title;
  final List<String> lines;
  final Color color, onColor;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Card.filled(
      color: color,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Icon(icon, color: onColor),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Text(
                    title,
                    style:
                        (lines.isEmpty ? styles.bodyMedium : styles.titleMedium)
                            ?.copyWith(color: onColor),
                  ),
                  for (final line in lines)
                    Text(line, style: TextStyle(color: onColor)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What the user should know before stitching from [opened]: what is missing
/// in the chart, and what else may surprise them.
({List<String> leftOut, List<String> notes}) describeProblems(
  AppLocalizations texts,
  OpenedChart opened,
) {
  final numbers = NumberFormat.decimalPattern(texts.localeName);
  final leftOut = <String>[], notes = <String>[];
  for (final Problem(:kind, :count, :detail) in opened.problems) {
    final number = numbers.format(count);
    switch (kind) {
      case ProblemKind.unknownStitch:
        leftOut.add(
          texts.problemUnknownStitch(count, number, _stitchName(texts, detail)),
        );
      case ProblemKind.outside:
        leftOut.add(texts.problemOutside(count, number));
      case ProblemKind.unknownColor:
        leftOut.add(texts.problemUnknownColor(count, number));
      case ProblemKind.twice:
        leftOut.add(texts.problemTwice(count, number));
      case ProblemKind.unclearSquare:
        leftOut.add(texts.problemUnclearSquare(count, number));
      case ProblemKind.other:
        leftOut.add(texts.problemOther);
      case ProblemKind.unclearPart:
        notes.add(texts.problemUnclear(count, number));
      case ProblemKind.untested:
        notes.add(
          detail == 'FlossCross'
              ? texts.problemUntestedOxs(detail)
              : texts.problemUntested(detail),
        );
    }
  }
  if (opened.chart.palette.any((color) => color.symbol == null)) {
    notes.add(texts.ownSymbols);
  }
  return (leftOut: leftOut, notes: notes);
}

/// The readers give names from the file, or their own for a few kinds.
String _stitchName(AppLocalizations texts, String name) => switch (name) {
  'special' => texts.specialStitches,
  'curve' => texts.curvedLines,
  'backstitch' => texts.backstitches,
  'bead' => texts.beadStitches,
  '' => '?',
  _ => name,
};
