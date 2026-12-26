import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:chart/chart.dart' show Marks;
import 'package:chart_files/chart_files.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app_data.dart';
import '../busy.dart';
import '../chart/chart_look.dart';
import '../chart/chart_session.dart';
import '../chart/tool.dart';
import '../l10n/app_localizations.dart';
import '../pdf/pdf_import.dart';
import '../percent.dart';
import '../saving/project_store.dart';
import '../saving/settings.dart';
import '../screens/chart_screen.dart';
import '../screens/check_screen.dart';
import 'sample_chart.dart';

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
  var isPdf = false;
  String? problem;
  await _wait(context, texts.opening, () async {
    try {
      bytes = await read();
      isPdf = FileKind.of(bytes!) == FileKind.pdf;
      if (isPdf) return;
      file = await _openInBackground(bytes!);
    } on UnsupportedFileException catch (e) {
      problem = _adviceFor(texts, e.kind);
    } on NewerFileException {
      problem = texts.newerFile;
    } on UnknownVersionException catch (e) {
      final program = _programOf(FileKind.of(bytes!)) ?? '';
      problem = texts.unknownVersion('$program ${e.version}'.trim());
    } catch (_) {
      final program = bytes == null ? null : _programOf(FileKind.of(bytes!));
      problem = bytes == null
          ? texts.cantReadFile
          : program == null
          ? texts.damagedFile
          : texts.damagedFrom(program);
    }
  });
  if (!context.mounted) return;
  PdfImport? pdf;
  if (isPdf) {
    pdf = await openPdf(context, bytes!);
    if (pdf == null) return;
    file = _File([
      if (pdf.drafts.isEmpty)
        pdf.opened
      else
        for (final draft in pdf.drafts) draft.build(),
    ], null);
  }
  try {
    if (!context.mounted) return;
    if (file == null || file!.charts.isEmpty) {
      return await tell(context, texts.cantOpen, [
        problem ?? texts.damagedFile,
      ]);
    }
    await _useFile(context, data, name, bytes!, file!, pdf);
  } finally {
    pdf?.reader.close();
  }
}

/// Makes a project from a [file] with at least one chart.
Future<void> _useFile(
  BuildContext context,
  AppData data,
  String name,
  Uint8List bytes,
  _File file,
  PdfImport? pdf,
) async {
  final texts = AppLocalizations.of(context);
  final _File(:charts, :project) = file;
  final chosen = charts.length == 1
      ? charts.single
      : await _chooseChart(context, charts);
  if (chosen == null || !context.mounted) return;
  final number = charts.indexOf(chosen);
  if (pdf != null && pdf.drafts.isNotEmpty) pdf.draft = pdf.drafts[number];

  final source = ProjectStore.sourceOf(bytes, number);
  final all = await data.store.list();
  if (!context.mounted) return;
  final same = all.where((info) => info.id == project?.id).firstOrNull;
  if (same != null) {
    // The same project, perhaps from another device.
    final choice = await _chooseCopy(context, data, same, bytes);
    if (choice == null || !context.mounted) return;
    switch (choice) {
      case _Copy.here:
        return openProject(context, data, same.id);
      case _Copy.there:
        return _replace(context, data, project!);
      case _Copy.both:
    }
  } else if (all.where((info) => info.source == source).firstOrNull
      case final known?) {
    // Someone who opens the same file again usually wants to go on.
    final goesOn = await _askToContinue(context, known);
    if (goesOn == null || !context.mounted) return;
    if (goesOn) return openProject(context, data, known.id);
  }

  // Labra's own files were checked when their chart was new.
  final title = _titleOf(chosen, name);
  final check = project == null
      ? await _check(Navigator.of(context), chosen, title, pdf)
      : null;
  if (!context.mounted || check == null && project == null) return;
  // The user may have corrected it.
  final chart = pdf?.opened ?? chosen;
  pdf?.reader.close();

  final next = project == null
      ? LabraProject(
          id: LabraProject.newId(),
          title: title,
          marks: chart.marks,
          original: OriginalFile(name, bytes),
        )
      : project.copyWith(
          id: same != null ? LabraProject.newId() : null,
          title: project.title.trim().isEmpty ? title : null,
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
  if (!isSaved) {
    _remove(check);
    return tell(context, texts.cantOpen, [texts.cantSaveProject]);
  }
  await openProject(context, data, next.id, instead: check);
}

/// Two copies of the same project: the one that is on this device, and the one
/// in the file.
enum _Copy { here, there, both }

/// Asks which copy to go on with, unless they have the same marks. Null for
/// none of them.
Future<_Copy?> _chooseCopy(
  BuildContext context,
  AppData data,
  ProjectInfo known,
  Uint8List bytes,
) async {
  final texts = AppLocalizations.of(context);
  ({ProjectState here, ProjectState there})? difference;
  await _wait(context, texts.opening, () async {
    try {
      difference = await data.store.compare(known.id, bytes);
    } on Exception {
      // The one here is damaged. Opening it says so, and there may be a good
      // copy of it.
    }
  });
  if (!context.mounted) return null;
  final states = difference;
  if (states == null) return _Copy.here;

  final (:here, :there) = states;
  final format = DateFormat.yMMMd(texts.localeName).add_Hm();
  String about(ProjectState state) => [
    texts.percentDone(percentOf(texts.localeName, state.done, state.total)),
    if (state.marked case final time?)
      texts.lastMarked(format.format(time.toLocal())),
  ].join(' · ');
  final hereAt = here.marked, thereAt = there.marked;
  final isNewer = hereAt == null || thereAt == null
      ? null
      : thereAt.isAfter(hereAt);
  return showDialog(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(texts.whichCopy),
      // Otherwise this gets smaller with large text, unlike the rest.
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      contentPadding: const EdgeInsets.fromLTRB(0, 16, 0, 0),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(texts.whichCopyText(known.title)),
          ),
          for (final (copy, icon, title, text) in [
            (
              _Copy.here,
              Icons.devices,
              isNewer == false ? texts.copyHereNewer : texts.copyHere,
              about(here),
            ),
            (
              _Copy.there,
              Icons.insert_drive_file_outlined,
              isNewer == true ? texts.copyThereNewer : texts.copyThere,
              '${about(there)}\n${texts.copyReplaces}',
            ),
            (_Copy.both, Icons.copy_all, texts.keepBoth, texts.keepBothText),
          ])
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: Icon(icon),
              title: Text(title),
              subtitle: Text(text),
              onTap: () => Navigator.pop(context, copy),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
      ],
    ),
  );
}

/// Goes on with [project] in place of the one with the same ID.
Future<void> _replace(
  BuildContext context,
  AppData data,
  LabraProject project,
) async {
  final texts = AppLocalizations.of(context);
  String? problem;
  await _wait(context, texts.opening, () async {
    try {
      await data.store.replace(project);
    } on ProjectInUseException {
      problem = texts.inUse;
    } on NewerFileException {
      problem = texts.newerFile;
    } on Exception {
      problem = texts.cantSaveProject;
    }
  });
  if (!context.mounted) return;
  if (problem != null) return tell(context, texts.cantOpen, [problem!]);
  await openProject(context, data, project.id);
}

/// Shows what is in a new chart. Gives the screen, which stays until the chart
/// is there, or null if the user doesn't want it.
Future<Route<void>?> _check(
  NavigatorState navigator,
  OpenedChart chart,
  String title,
  PdfImport? pdf,
) async {
  final isWanted = Completer<bool>();
  void answer(bool answer) {
    if (!isWanted.isCompleted) isWanted.complete(answer);
  }

  final route = MaterialPageRoute<void>(
    builder: (_) => CheckScreen(
      opened: chart,
      title: title,
      pdf: pdf,
      onStart: () => answer(true),
    ),
  );
  navigator.push(route).then((_) => answer(false)).ignore();
  return await isWanted.future ? route : null;
}

void _remove(Route<void>? route) {
  if (route != null && route.isActive) route.navigator?.removeRoute(route);
}

/// Shows a project, in place of the screen [instead] if it's there. Ends when
/// the user comes back.
Future<void> openProject(
  BuildContext context,
  AppData data,
  String id, {
  Route<void>? instead,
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
  if (opened == null) {
    _remove(instead);
    return tell(context, texts.cantOpenProject, [problem!]);
  }

  final session = _sessionOf(opened, data.settings);
  final screen = MaterialPageRoute<void>(
    builder: (_) =>
        ChartScreen(session: session, project: opened, settings: data.settings),
  );
  final shown = instead != null && instead.isCurrent
      ? navigator.pushReplacement(screen)
      : navigator.push(screen);
  final day = opened.restoredFrom;
  if (day != null) {
    await tell(context, opened.title, [
      texts.restored(
        DateFormat.yMMMMd(texts.localeName).format(DateTime.parse(day)),
      ),
    ]);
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

/// Opens the pattern to practise on, or goes on with it.
Future<void> openSample(BuildContext context, AppData data) async {
  final texts = AppLocalizations.of(context);
  String? id;
  await _wait(context, texts.opening, () async {
    final all = await data.store.list();
    id = all.where((info) => info.source == _sample).firstOrNull?.id;
    if (id != null) return;
    final next = LabraProject(
      id: LabraProject.newId(),
      title: texts.sampleTitle,
      marks: Marks(sampleChart(texts.sampleTitle)),
    );
    try {
      await data.store.create(next, source: _sample);
      id = next.id;
    } on FileSystemException {
      // There is no room for it.
    }
  });
  if (!context.mounted) return;
  if (id == null) {
    return tell(context, texts.cantOpen, [texts.cantSaveProject]);
  }
  await openProject(context, data, id!);
}

/// No file has this as its source.
const _sample = 'sample';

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
  busy.value++;
  try {
    await work();
  } finally {
    busy.value--;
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
  FileKind.embroiderly => texts.notYetOxs('Embroiderly'),
  FileKind.kxStitch => texts.notYet('KXStitch'),
  FileKind.winStitch => texts.useOxs('WinStitch / MacStitch'),
  FileKind.crossStitchProfessional => texts.useOxs('Cross Stitch Professional'),
  FileKind.cstitch => texts.cstitchFile,
  FileKind.picture => texts.pictureFile,
  _ => texts.damagedFile,
};

/// The program that makes these files, if Labra can read them.
String? _programOf(FileKind kind) => switch (kind) {
  FileKind.bizzilla => 'Bizzilla',
  FileKind.patternMaker => 'Pattern Maker',
  FileKind.pcStitch => 'PCStitch',
  FileKind.flossCross => 'FlossCross',
  _ => null,
};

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
