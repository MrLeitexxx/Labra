import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:chart_files/chart_files.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../chart/chart_look.dart';
import '../chart/chart_session.dart';
import '../chart/tool.dart';
import '../l10n/app_localizations.dart';
import '../percent.dart';
import '../saving/project_store.dart';
import '../saving/settings.dart';
import '../screens/chart_screen.dart';

/// Asks for a file, and opens the chart in it as a project.
Future<void> pickChart(BuildContext context, AppData data) async {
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
  await showChart(context, data, file.name, file.readAsBytes);
}

/// Makes a project from the chart called [name] that [read] gives, and shows
/// it. If that isn't possible, it tells the user why.
Future<void> showChart(
  BuildContext context,
  AppData data,
  String name,
  Future<Uint8List> Function() read,
) async {
  final texts = AppLocalizations.of(context);
  Uint8List? bytes;
  _File? file;
  String? problem;
  await _wait(context, texts.opening, () async {
    try {
      bytes = await read();
      file = await _openInBackground(bytes!);
    } on UnsupportedFileException catch (e) {
      problem = _adviceFor(texts, e.kind);
    } on NewerFileException {
      problem = texts.newerFile;
    } catch (_) {
      problem = texts.damagedFile;
    }
  });
  if (!context.mounted) return;
  if (file == null || file!.charts.isEmpty) {
    return tell(context, texts.cantOpen, [problem ?? texts.damagedFile]);
  }
  final _File(:charts, :project) = file!;
  final chart = charts.length == 1
      ? charts.single
      : await _chooseChart(context, charts);
  if (chart == null || !context.mounted) return;

  // Someone who opens the same file again usually wants to go on.
  final source = ProjectStore.sourceOf(bytes!, charts.indexOf(chart));
  final known = (await data.store.list())
      .where((info) => info.source == source || info.id == project?.id)
      .firstOrNull;
  if (!context.mounted) return;
  if (known != null) {
    final goesOn = await _askToContinue(context, known);
    if (goesOn == null || !context.mounted) return;
    if (goesOn) return openProject(context, data, known.id);
  }

  final notes = describeProblems(context, chart);
  final next = project == null
      ? LabraProject(
          id: LabraProject.newId(),
          title: _titleOf(chart, name),
          marks: chart.marks,
          original: OriginalFile(name, bytes!),
        )
      : project.copyWith(
          id: known?.id == project.id ? LabraProject.newId() : null,
          title: project.title.trim().isEmpty ? _titleOf(chart, name) : null,
        );
  var isSaved = false;
  await _wait(context, texts.opening, () async {
    try {
      await data.store.create(next, source: source);
      isSaved = true;
    } on FileSystemException {
      // Without a project, nothing that the user marks would stay.
    }
  });
  if (!context.mounted) return;
  if (!isSaved) return tell(context, texts.cantOpen, [texts.cantSaveProject]);
  await openProject(context, data, next.id, notes: notes);
}

/// Shows a project, with [notes] about its chart. Ends when the user comes
/// back.
Future<void> openProject(
  BuildContext context,
  AppData data,
  String id, {
  List<String> notes = const [],
}) async {
  final texts = AppLocalizations.of(context);
  final navigator = Navigator.of(context);
  SavedProject? project;
  String? problem;
  await _wait(context, texts.opening, () async {
    try {
      project = await data.store.open(id);
    } on ProjectInUseException {
      problem = texts.inUse;
    } on NewerFileException {
      problem = texts.newerFile;
    } on Exception {
      problem = texts.damagedProject;
    }
  });
  final opened = project;
  if (!context.mounted) return opened?.close();
  if (opened == null) return tell(context, texts.cantOpenProject, [problem!]);

  final session = _sessionOf(opened, data.settings);
  final shown = navigator.push(
    MaterialPageRoute<void>(
      builder: (_) => ChartScreen(
        session: session,
        project: opened,
        settings: data.settings,
      ),
    ),
  );
  final day = opened.restoredFrom;
  if (day != null) {
    await tell(context, opened.title, [
      texts.restored(
        DateFormat.yMMMMd(texts.localeName).format(DateTime.parse(day)),
      ),
    ]);
  }
  if (notes.isNotEmpty && context.mounted) {
    await tell(context, texts.notEverything, notes);
  }
  await shown;
  session.endDrag();
  await opened.close();
  // The screen still shows it while it moves away.
  Timer(const Duration(seconds: 1), session.dispose);
}

/// Looks as the user left it, or as they like it if this is a new project.
ChartSession _sessionOf(SavedProject project, Settings settings) {
  final chart = project.history.marks.chart;
  var look = ChartSession.firstLook(chart).withTaste(settings['look']);
  // An older or newer version of the app may have written it.
  final view = project.view ?? const {};
  bool? flag(String key) => view[key] is bool ? view[key]! as bool : null;
  look = look.copyWith(
    layers: LayerView.values.asNameMap()[view['layers']],
    highlighted: switch (view['highlighted']) {
      final List<Object?> colors => {
        for (final color in colors)
          if (color is int && color > 0 && color <= chart.palette.length) color,
      },
      _ => null,
    },
    showParts: flag('showParts'),
    showOrnaments: flag('showOrnaments'),
  );
  return ChartSession(
    project.history,
    title: project.title,
    look: look,
    tool: Tool.values.asNameMap()[view['tool']] ?? Tool.move,
    isLocked: settings['locked'] == true,
    record: project.record,
  );
}

/// Shows [text] while [work] goes on.
Future<void> _wait(
  BuildContext context,
  String text,
  Future<void> Function() work,
) async {
  final navigator = Navigator.of(context);
  final dialog = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          spacing: 24,
          children: [
            const CircularProgressIndicator(),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    ),
  );
  navigator.push(dialog).ignore();
  try {
    await work();
  } finally {
    if (dialog.isActive) navigator.removeRoute(dialog);
  }
}

/// What a file has in it. Only Labra's own files are a [project] already.
class _File {
  const _File(this.charts, this.project);

  final List<OpenedChart> charts;
  final LabraProject? project;
}

/// Large files take a while, and the screen shouldn't stand still.
///
/// This is apart from [showChart], because the background can't have anything
/// that belongs to the screen, not even by accident.
Future<_File> _openInBackground(Uint8List bytes) => Isolate.run(() {
  if (FileKind.of(bytes) != FileKind.labra) {
    return _File(openCharts(bytes), null);
  }
  final project = LabraProject.decode(bytes);
  return _File([project.opened], project);
});

/// Whether to go on with a project that has the same chart. Null for neither.
Future<bool?> _askToContinue(BuildContext context, ProjectInfo known) {
  final texts = AppLocalizations.of(context);
  return showDialog(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(texts.alreadyStarted),
      content: Text(
        texts.alreadyStartedText(
          known.title,
          percentOf(texts.localeName, known.done, known.total),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(texts.newProject),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(texts.continueProject),
        ),
      ],
    ),
  );
}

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

/// Tells the user something, and waits until they have read it.
Future<void> tell(BuildContext context, String title, List<String> texts) =>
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
