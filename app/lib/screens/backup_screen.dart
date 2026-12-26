import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../backup/backup.dart';
import '../backup/drive.dart';
import '../backup/google_auth.dart' show BackupException;
import '../backup/problem_text.dart';
import '../files/open_chart.dart' show tell;
import '../l10n/app_localizations.dart';
import '../percent.dart';

/// Turns the backup to Google Drive on and off, and lists the copies. Returns
/// the one that the user wants to open.
class BackupScreen extends StatefulWidget {
  const BackupScreen(this.backup, {super.key});

  final Backup backup;

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _isConnecting = false;
  bool _isLoading = false;
  bool _loadAgain = false;
  bool _wasRunning = false;

  /// Null until they are read.
  List<DriveBackup>? _copies;
  BackupException? _listProblem;

  Backup get _backup => widget.backup;

  @override
  void initState() {
    super.initState();
    _wasRunning = _backup.isRunning;
    _backup.addListener(_onChange);
    if (_backup.isConnected) unawaited(_load());
  }

  @override
  void dispose() {
    _backup
      ..removeListener(_onChange)
      ..cancelConnecting();
    super.dispose();
  }

  void _onChange() {
    // New copies may have arrived.
    if (_wasRunning && !_backup.isRunning && _backup.isConnected) {
      unawaited(_load());
    }
    setState(() => _wasRunning = _backup.isRunning);
  }

  Future<void> _load() async {
    if (_isLoading) {
      // What is loading now may miss the latest copy.
      _loadAgain = true;
      return;
    }
    setState(() {
      _isLoading = true;
      _loadAgain = false;
      _listProblem = null;
    });
    try {
      final copies = await _backup.list();
      if (mounted) setState(() => _copies = copies);
    } on BackupException catch (error) {
      if (mounted) setState(() => _listProblem = error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
    if (mounted && _loadAgain && _backup.isConnected) await _load();
  }

  Future<void> _connect() async {
    final texts = AppLocalizations.of(context);
    setState(() => _isConnecting = true);
    BackupException? problem;
    try {
      final isConnected = await _backup.connect((
        language: texts.localeName,
        connected: texts.almostDone,
        notConnected: texts.notConnected,
        close: texts.closePage,
      ));
      if (isConnected && mounted) unawaited(_load());
    } on BackupException catch (error) {
      problem = error;
    }
    if (!mounted) return;
    setState(() => _isConnecting = false);
    if (problem != null) {
      await tell(context, texts.notConnected, [textOf(texts, problem)]);
    }
  }

  Future<void> _disconnect() async {
    final texts = AppLocalizations.of(context);
    final isSure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(texts.disconnectQuestion),
        content: Text(texts.disconnectText),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(texts.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(texts.disconnect),
          ),
        ],
      ),
    );
    if (isSure != true) return;
    await _backup.disconnect();
    if (mounted) setState(() => _copies = null);
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(texts.backup)),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_backup.problem case final problem?)
                    _notice(textOf(texts, problem)),
                  ...(_backup.isConnected
                      ? _connected(texts)
                      : _notConnected(texts)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _notice(String text) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: colors.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(text, style: TextStyle(color: colors.onErrorContainer)),
      ),
    );
  }

  List<Widget> _notConnected(AppLocalizations texts) => [
    Text(texts.backupTitle, style: Theme.of(context).textTheme.headlineSmall),
    const SizedBox(height: 16),
    Text(texts.backupIntro),
    const SizedBox(height: 24),
    if (_isConnecting) ...[
      const LinearProgressIndicator(),
      const SizedBox(height: 16),
      Text(texts.allowAccess),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(
          onPressed: _backup.cancelConnecting,
          child: Text(texts.cancel),
        ),
      ),
    ] else
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: FilledButton.icon(
          icon: const Icon(Icons.cloud_outlined),
          label: Text(texts.connectDrive),
          onPressed: _connect,
        ),
      ),
  ];

  String _status(AppLocalizations texts) {
    if (_backup.isRunning) return texts.backingUp;
    final waiting = _backup.waitingCount;
    if (waiting > 0) return texts.waitingCount(waiting);
    // The notice above says what isn't.
    return _backup.problem == null ? texts.backedUp : '';
  }

  List<Widget> _connected(AppLocalizations texts) {
    final byProject = <String, List<DriveBackup>>{};
    for (final copy in _copies ?? const <DriveBackup>[]) {
      (byProject[copy.projectId] ??= []).add(copy);
    }
    final status = _status(texts);
    return [
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.cloud_outlined),
        title: Text(_backup.account!),
        subtitle: status.isEmpty ? null : Text(status),
      ),
      if (_backup.isRunning) const LinearProgressIndicator(),
      const SizedBox(height: 8),
      Wrap(
        spacing: 12,
        runSpacing: 8,
        children: [
          FilledButton.icon(
            icon: const Icon(Icons.cloud_upload_outlined),
            label: Text(texts.backUpNow),
            onPressed: _backup.isRunning
                ? null
                : () => unawaited(_backup.backUpAll()),
          ),
          TextButton(onPressed: _disconnect, child: Text(texts.disconnect)),
        ],
      ),
      const SizedBox(height: 24),
      Row(
        children: [
          Expanded(
            child: Text(
              texts.yourBackups,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: texts.refresh,
            onPressed: _isLoading ? null : _load,
          ),
        ],
      ),
      Text(texts.backupsKept(Backup.keptDays)),
      const SizedBox(height: 8),
      if (_isLoading) const LinearProgressIndicator(),
      if (_listProblem case final problem?)
        _notice(textOf(texts, problem))
      else if (_copies != null && byProject.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(texts.noBackups),
        ),
      for (final MapEntry(:key, value: versions) in byProject.entries)
        ExpansionTile(
          key: PageStorageKey(key),
          tilePadding: EdgeInsets.zero,
          leading: const Icon(Icons.grid_on),
          title: Text(versions.first.title),
          subtitle: Text(
            [
              ?_percent(texts, versions.first),
              texts.lastBackup(_when(texts, versions.first.time)),
            ].join(' · '),
          ),
          children: [for (final version in versions) _version(texts, version)],
        ),
    ];
  }

  Widget _version(AppLocalizations texts, DriveBackup version) {
    final when = _when(texts, version.time);
    return ListTile(
      title: Text(when),
      subtitle: Text(
        [
          version.deviceName,
          ?_percent(texts, version),
          _sizeOf(texts, version.size),
        ].join(' · '),
      ),
      trailing: TextButton(
        onPressed: () => Navigator.pop(context, version),
        child: Text(texts.openCopy, semanticsLabel: texts.openCopyOf(when)),
      ),
    );
  }

  static String? _percent(AppLocalizations texts, DriveBackup copy) =>
      copy.total == 0
      ? null
      : texts.percentDone(percentOf(texts.localeName, copy.done, copy.total));

  static String _sizeOf(AppLocalizations texts, int bytes) => bytes < 1 << 20
      ? '${(bytes / 1024).ceil()} KB'
      : '${NumberFormat('0.0', texts.localeName).format(bytes / (1 << 20))} MB';

  static String _when(AppLocalizations texts, DateTime time) =>
      DateFormat.yMMMd(texts.localeName).add_Hm().format(time.toLocal());
}
