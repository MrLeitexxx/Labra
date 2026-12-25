import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:chart_files/chart_files.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../chart/chart_session.dart';
import '../l10n/app_localizations.dart';
import '../screens/chart_screen.dart';

/// Asks for a file and shows the chart in it.
Future<void> pickChart(BuildContext context) async {
  // Android doesn't know these types, and would show no files at all. All
  // kinds are offered, so that the app can explain about the others.
  final file = Platform.isAndroid
      ? await FilePicker.pickFile()
      : await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: const [
            projectFileExtension, 'bizzilla', 'oxs', 'xml', 'pdf', 'xsd', //
            'pat', 'fcjson', 'embproj', 'kxs', 'xst', 'chart', 'xsp',
          ],
        );
  if (file == null || !context.mounted) return;
  await showChart(context, file.name, file.readAsBytes);
}

/// Opens the chart called [name] that [read] gives, and shows it. If that
/// isn't possible, it tells the user why.
Future<void> showChart(
  BuildContext context,
  String name,
  Future<Uint8List> Function() read,
) async {
  final texts = AppLocalizations.of(context);
  final navigator = Navigator.of(context);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          spacing: 24,
          children: [
            const CircularProgressIndicator(),
            Expanded(child: Text(texts.opening)),
          ],
        ),
      ),
    ),
  );
  List<OpenedChart>? charts;
  String? problem;
  try {
    charts = await _openInBackground(await read());
  } on UnsupportedFileException catch (e) {
    problem = _adviceFor(texts, e.kind);
  } on NewerFileException {
    problem = texts.newerFile;
  } catch (_) {
    problem = texts.damagedFile;
  }
  navigator.pop();
  if (!context.mounted) return;
  if (charts == null || charts.isEmpty) {
    return _tell(context, texts.cantOpen, [problem ?? texts.damagedFile]);
  }
  final chart = charts.length == 1
      ? charts.single
      : await _chooseChart(context, charts);
  if (chart == null || !context.mounted) return;
  final notes = describeProblems(context, chart);
  final session = ChartSession(chart, title: _titleOf(chart, name));
  final shown = navigator.push(
    MaterialPageRoute<void>(builder: (_) => ChartScreen(session: session)),
  );
  if (notes.isNotEmpty) await _tell(context, texts.notEverything, notes);
  await shown;
  // The screen still shows it while it moves away.
  await Future<void>.delayed(const Duration(seconds: 1));
  session.dispose();
}

/// Large files take a while, and the screen shouldn't stand still.
///
/// This is apart from [showChart], because the background can't have anything
/// that belongs to the screen, not even by accident.
Future<List<OpenedChart>> _openInBackground(Uint8List bytes) =>
    Isolate.run(() => openCharts(bytes));

String _titleOf(OpenedChart chart, String fileName) {
  final title = chart.chart.title.trim();
  if (title.isNotEmpty) return title;
  final dot = fileName.lastIndexOf('.');
  return dot > 0 ? fileName.substring(0, dot) : fileName;
}

String _adviceFor(AppLocalizations texts, FileKind kind) => switch (kind) {
  FileKind.pdf => texts.pdfNotYet,
  FileKind.patternMaker => texts.notYet('Pattern Maker'),
  FileKind.pcStitch => texts.notYet('PCStitch'),
  FileKind.flossCross => texts.notYet('FlossCross'),
  FileKind.embroiderly => texts.notYet('Embroiderly'),
  FileKind.kxStitch => texts.notYet('KXStitch'),
  FileKind.winStitch => texts.useOxs('WinStitch / MacStitch'),
  FileKind.crossStitchProfessional => texts.useOxs('Cross Stitch Professional'),
  FileKind.cstitch => texts.cstitchFile,
  FileKind.picture => texts.pictureFile,
  _ => texts.damagedFile,
};

/// What the user should know before stitching from [opened].
List<String> describeProblems(BuildContext context, OpenedChart opened) {
  final texts = AppLocalizations.of(context);
  final numbers = NumberFormat.decimalPattern(texts.localeName);
  return [
    for (final Problem(:kind, :count, :detail) in opened.problems)
      switch (kind) {
        ProblemKind.unknownStitch => texts.problemUnknownStitch(
          count,
          numbers.format(count),
          detail,
        ),
        ProblemKind.outside => texts.problemOutside(
          count,
          numbers.format(count),
        ),
        ProblemKind.unknownColor => texts.problemUnknownColor(
          count,
          numbers.format(count),
        ),
        ProblemKind.twice => texts.problemTwice(count, numbers.format(count)),
        ProblemKind.unclearPart => texts.problemUnclear(
          count,
          numbers.format(count),
        ),
        ProblemKind.other => texts.problemOther,
      },
    if (opened.chart.palette.any((color) => color.symbol == null))
      texts.ownSymbols,
  ];
}

Future<void> _tell(BuildContext context, String title, List<String> texts) =>
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        scrollable: true,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [for (final text in texts) Text(text)],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context).ok),
          ),
        ],
      ),
    );

Future<OpenedChart?> _chooseChart(
  BuildContext context,
  List<OpenedChart> charts,
) {
  final texts = AppLocalizations.of(context);
  return showDialog(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(texts.chooseChart),
      children: [
        for (final (i, opened) in charts.indexed)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, opened),
            child: ListTile(
              title: Text(
                opened.chart.title.trim().isEmpty && opened.name == null
                    ? texts.chartNumber(i + 1)
                    : [
                        if (opened.chart.title.trim() case final title
                            when title.isNotEmpty)
                          title,
                        ?opened.name,
                      ].join(' · '),
              ),
              subtitle: Text(
                '${opened.chart.width} × ${opened.chart.height} · '
                '${texts.threadCount(opened.chart.palette.length)}',
              ),
            ),
          ),
      ],
    ),
  );
}
