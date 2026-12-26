import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:chart_files/chart_files.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../app_data.dart';
import '../busy.dart';
import '../files/incoming_files.dart';
import '../files/open_chart.dart';
import '../l10n/app_localizations.dart';
import '../percent.dart';
import '../saving/project_store.dart';
import 'help_screen.dart';

/// All projects, with the last used first.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.data, this.files});

  final AppData data;
  final IncomingFiles? files;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// Null until they are read.
  List<ProjectInfo>? _projects;

  ProjectStore get _store => widget.data.store;

  @override
  void initState() {
    super.initState();
    _load();
    widget.files?.addListener(_openIncoming);
    busy.addListener(_openIncoming);
    // The app may have been started with a file.
    WidgetsBinding.instance.addPostFrameCallback((_) => _openIncoming());
  }

  @override
  void dispose() {
    widget.files?.removeListener(_openIncoming);
    busy.removeListener(_openIncoming);
    super.dispose();
  }

  Future<void> _load() async {
    List<ProjectInfo> projects;
    try {
      projects = await _store.list();
    } on FileSystemException {
      projects = [];
    }
    if (mounted) setState(() => _projects = projects);
  }

  /// How many things the user is doing now. Each ends when they come back to
  /// this screen, and everything is saved.
  int _running = 0;

  Future<void> _run(Future<void> Function() action) async {
    _running++;
    try {
      await action();
      await _load();
    } finally {
      _running--;
    }
  }

  Future<void> _pick() => _run(() => pickChart(context, widget.data));
  Future<void> _openSample() => _run(() => openSample(context, widget.data));

  Future<void> _open(ProjectInfo project) =>
      _run(() => openProject(context, widget.data, project.id));

  bool _isLeaving = false;

  /// Opens a chart that comes from outside the app. If another one is open,
  /// that is closed first, as if the user went back.
  Future<void> _openIncoming() async {
    final files = widget.files;
    if (files?.value == null || busy.value > 0 || _isLeaving || !mounted) {
      return;
    }
    _isLeaving = true;
    try {
      final navigator = Navigator.of(context);
      // What still runs can open a screen later, for example when a chart has
      // just been read, so this looks again and again.
      while (navigator.canPop() || _running > 0) {
        if (navigator.canPop() && busy.value == 0) {
          // A screen that isn't drawn yet can't say if it may go.
          await WidgetsBinding.instance.endOfFrame;
          if (!mounted) return;
          // Unlike with popUntil, each screen can save its changes first.
          if (busy.value == 0) await navigator.maybePop();
        }
        await Future<void>.delayed(const Duration(milliseconds: 50));
        if (!mounted) return;
      }
    } finally {
      _isLeaving = false;
    }
    if (!mounted) return;
    final file = files!.take();
    if (file == null) return;
    await _run(() => showChart(context, widget.data, file.name, file.read));
  }

  void _showHelp() => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (context) => HelpScreen(
        onSample: () {
          Navigator.pop(context);
          _openSample();
        },
      ),
    ),
  );

  Future<void> _rename(ProjectInfo project) async {
    final title = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(project.title),
    );
    if (title == null || title == project.title) return;
    await _tryTo(() => _store.rename(project.id, title));
    await _load();
  }

  Future<void> _setStatus(ProjectInfo project) async {
    final texts = AppLocalizations.of(context);
    final status = await showDialog<ProjectStatus>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(texts.status),
        children: [
          for (final status in ProjectStatus.values)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              leading: Icon(
                status == project.status ? Icons.check : status.icon,
              ),
              title: Text(status.title(texts)),
              selected: status == project.status,
              onTap: () => Navigator.pop(context, status),
            ),
        ],
      ),
    );
    if (status == null || status == project.status) return;
    await _tryTo(() => _store.setStatus(project.id, status));
    await _load();
  }

  Future<void> _copy(ProjectInfo project) async {
    final texts = AppLocalizations.of(context);
    Uint8List? bytes;
    if (!await _tryTo(() async => bytes = await _store.export(project.id))) {
      return;
    }
    await _save(project, projectFileExtension, bytes!, texts.copySaved);
  }

  Future<void> _saveOxs(ProjectInfo project) async {
    final texts = AppLocalizations.of(context);
    final withProgress = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(texts.saveOxs),
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
        contentPadding: const EdgeInsets.fromLTRB(0, 16, 0, 0),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(texts.saveOxsText),
            ),
            for (final (isWith, icon, title) in [
              (true, Icons.check_circle_outline, texts.oxsWithProgress),
              (false, Icons.grid_on, texts.oxsOnlyChart),
            ])
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: Icon(icon),
                title: Text(title),
                onTap: () => Navigator.pop(context, isWith),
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
    if (withProgress == null) return;
    Uint8List? bytes;
    final isDone = await _tryTo(() async {
      bytes = await _oxsOf(await _store.export(project.id), withProgress);
    });
    if (isDone) await _save(project, 'oxs', bytes!, texts.oxsSaved);
  }

  /// Lets the user choose a place for [bytes]. If it worked, [success] says so.
  Future<void> _save(
    ProjectInfo project,
    String extension,
    Uint8List bytes,
    String success,
  ) async {
    if (!mounted) return;
    final texts = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    String result;
    try {
      // No program can have these in the name of a file.
      final name = project.title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '-');
      final place = await FilePicker.saveFile(
        fileName: '$name.$extension',
        bytes: bytes,
      );
      if (place == null) return;
      result = success;
    } on Exception {
      result = texts.copyFailed;
    }
    messenger.showSnackBar(SnackBar(content: Text(result)));
  }

  Future<void> _delete(ProjectInfo project) async {
    final texts = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final isSure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(texts.deleteQuestion(project.title)),
        content: Text(
          texts.deleteText(
            percentOf(texts.localeName, project.done, project.total),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(texts.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(texts.delete),
          ),
        ],
      ),
    );
    if (isSure != true) return;
    await _tryTo(() => _store.delete(project.id));
    await _load();
  }

  /// Tells the user if [action] isn't possible.
  Future<bool> _tryTo(Future<void> Function() action) async {
    final texts = AppLocalizations.of(context);
    String problem;
    try {
      await action();
      return true;
    } on ProjectInUseException {
      problem = texts.inUse;
    } on FileSystemException {
      problem = texts.cantSaveProject;
    } on Exception {
      problem = texts.damagedProject;
    }
    if (mounted) await tell(context, texts.cantOpenProject, [problem]);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final projects = _projects;
    final hasProjects = projects != null && projects.isNotEmpty;
    final screen = Scaffold(
      appBar: AppBar(
        title: hasProjects ? Text(texts.yourProjects) : null,
        actions: [
          IconButton(
            tooltip: texts.help,
            icon: const Icon(Icons.help_outline),
            onPressed: _showHelp,
          ),
          IconButton(
            tooltip: texts.about,
            icon: const Icon(Icons.info_outline),
            onPressed: () => showAboutDialog(
              context: context,
              applicationName: appName,
              applicationIcon: Image.asset('assets/icon.png', width: 48),
              children: [Text(texts.aboutText)],
            ),
          ),
        ],
      ),
      floatingActionButton: hasProjects
          ? FloatingActionButton.extended(
              onPressed: _pick,
              icon: const Icon(Icons.folder_open),
              label: Text(texts.openChart),
            )
          : null,
      body: projects == null
          ? null
          : hasProjects
          ? _list(texts, projects)
          : _welcome(texts),
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyO, control: true): _pick,
        const SingleActivator(LogicalKeyboardKey.f1): _showHelp,
      },
      child: Focus(autofocus: true, child: screen),
    );
  }

  Widget _list(AppLocalizations texts, List<ProjectInfo> projects) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 700),
      child: ListView.builder(
        // The last one has to come out from behind the button.
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
        itemCount: projects.length,
        itemBuilder: (context, i) => _item(texts, projects[i]),
      ),
    ),
  );

  bool get _hasRoom =>
      MediaQuery.sizeOf(context).width >=
      MediaQuery.textScalerOf(context).scale(240);

  Widget _item(AppLocalizations texts, ProjectInfo project) {
    final percent = percentOf(texts.localeName, project.done, project.total);
    final day = DateFormat.yMMMd(texts.localeName).format(project.opened);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
        // With large text on a small phone, the words need the room.
        leading: _hasRoom ? _Picture(_store, project) : null,
        title: Text(
          project.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Text(
              [
                project.status.title(texts),
                texts.percentDone(percent),
                texts.lastOpened(day),
              ].join(' · '),
            ),
            ExcludeSemantics(
              child: LinearProgressIndicator(
                value: project.total == 0 ? 0 : project.done / project.total,
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ],
        ),
        trailing: PopupMenuButton<void Function(ProjectInfo project)>(
          tooltip: texts.options(project.title),
          onSelected: (action) => action(project),
          itemBuilder: (_) => [
            PopupMenuItem(value: _setStatus, child: Text(texts.status)),
            PopupMenuItem(value: _rename, child: Text(texts.rename)),
            PopupMenuItem(value: _copy, child: Text(texts.saveCopy)),
            PopupMenuItem(value: _saveOxs, child: Text(texts.saveOxs)),
            PopupMenuItem(value: _delete, child: Text(texts.delete)),
          ],
        ),
        onTap: () => _open(project),
      ),
    );
  }

  Widget _welcome(AppLocalizations texts) {
    final styles = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          spacing: 12,
          children: [
            ExcludeSemantics(child: Image.asset('assets/icon.png', width: 128)),
            Text(appName, style: styles.headlineLarge),
            Text(
              texts.tagline,
              style: styles.titleMedium,
              textAlign: TextAlign.center,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: FilledButton.icon(
                onPressed: _pick,
                icon: const Icon(Icons.folder_open),
                label: Text(texts.openChart),
              ),
            ),
            OutlinedButton.icon(
              onPressed: _openSample,
              icon: const Icon(Icons.sailing_outlined),
              label: Text(texts.trySample),
            ),
            const SizedBox(height: 4),
            Text(texts.earlyVersion, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

extension on ProjectStatus {
  IconData get icon => switch (this) {
    ProjectStatus.planned => Icons.schedule,
    ProjectStatus.active => Icons.play_arrow_outlined,
    ProjectStatus.paused => Icons.pause,
    ProjectStatus.finished => Icons.check_circle_outline,
  };

  String title(AppLocalizations texts) => switch (this) {
    ProjectStatus.planned => texts.statusPlanned,
    ProjectStatus.active => texts.statusActive,
    ProjectStatus.paused => texts.statusPaused,
    ProjectStatus.finished => texts.statusFinished,
  };
}

/// Apart from the screen, because the background can't have anything that
/// belongs to it.
Future<Uint8List> _oxsOf(Uint8List project, bool withProgress) =>
    Isolate.run(() {
      final LabraProject(:chart, :marks, :title) = LabraProject.decode(project);
      return writeOxs(chart, title: title, marks: withProgress ? marks : null);
    });

/// How the finished pattern looks.
class _Picture extends StatefulWidget {
  _Picture(this.store, this.project) : super(key: ValueKey(project.id));

  final ProjectStore store;
  final ProjectInfo project;

  @override
  State<_Picture> createState() => _PictureState();
}

class _PictureState extends State<_Picture> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_Picture old) {
    super.didUpdateWidget(old);
    // The chart may be another one since it was opened.
    if (old.project.opened != widget.project.opened) _load();
  }

  Future<void> _load() async {
    final bytes = await widget.store.pictureOf(widget.project.id);
    if (mounted && bytes != null) setState(() => _bytes = bytes);
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: 64,
      child: switch (_bytes) {
        null => Icon(
          Icons.grid_on,
          color: Theme.of(context).colorScheme.outline,
        ),
        final bytes => ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Image.memory(
            bytes,
            fit: BoxFit.contain,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
          ),
        ),
      },
    ),
  );
}

class _NameDialog extends StatefulWidget {
  const _NameDialog(this.name);

  final String name;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _name = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(texts.rename),
      content: TextField(
        controller: _name,
        autofocus: true,
        maxLength: 100,
        onSubmitted: (_) => _save(),
        decoration: InputDecoration(labelText: texts.projectName),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(texts.save)),
      ],
    );
  }
}
