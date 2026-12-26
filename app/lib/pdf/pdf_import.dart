import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:chart/chart.dart' hide Area;
import 'package:chart_files/chart_files.dart';
import 'package:chart_pdf/chart_pdf.dart';
import 'package:material_ui/material_ui.dart';

import '../busy.dart';
import '../files/open_chart.dart' show tell;
import '../l10n/app_localizations.dart';
import 'guide_screen.dart';

/// A chart from a PDF that isn't a project yet. The user sees what Labra made
/// of it, and can correct that.
class PdfImport {
  PdfImport(this.reader, this.drafts) {
    if (drafts.isNotEmpty) draft = drafts.first;
  }

  final PdfReader reader;

  /// All charts of the PDF.
  final List<PdfDraft> drafts;

  /// The one that the user wants.
  PdfDraft get draft => _draft!;
  set draft(PdfDraft draft) {
    _draft = draft;
    _forget();
  }

  PdfDraft? _draft;

  BuiltDraft get built => _built ??= draft.buildAll();
  BuiltDraft? _built;

  OpenedChart get opened => built.opened;

  void _forget() {
    _built = null;
    _printedCounts = null;
  }

  /// Changes something of the draft.
  void change(void Function(PdfDraft draft) change) {
    change(draft);
    _forget();
  }

  void setThread(DraftSymbol symbol, DraftThread thread) => change((_) {
    symbol
      ..thread = thread
      ..isGuess = false;
  });

  void setLineThread(DraftLineLook look, DraftThread thread) => change((_) {
    look
      ..thread = thread
      ..isStitch = true
      ..isGuess = false;
  });

  /// A thread that the user chose. If it is in the list of the PDF, it is that
  /// one, because the list says more about it.
  DraftThread threadOf(Thread thread, int? color) {
    final own = DraftThread(threads: [thread], color: color);
    return draft.threads.where((t) => t.key == own.key).firstOrNull ?? own;
  }

  /// The numbers of stitches in the PDF's list, compared with the chart. By
  /// thread, with whether they are the same.
  Map<String, (int printed, bool isSame)> get printedCounts =>
      _printedCounts ??= _comparePrinted();
  Map<String, (int, bool)>? _printedCounts;

  Map<String, (int, bool)> _comparePrinted() {
    final counts = opened.chart.count();
    final own = <String, Tally>{};
    final seen = <int>{};
    for (final (i, symbol) in draft.symbols.indexed) {
      final color = built.symbolColors[i], thread = symbol.thread;
      if (color == 0 || thread == null || !seen.add(color)) continue;
      (own[thread.key] ??= Tally()).add(counts[color - 1].all);
    }
    final result = <String, (int, bool)>{};
    for (final thread in draft.threads) {
      final printed = thread.printed, tally = own[thread.key];
      if (printed == null || tally == null) continue;
      if (thread.kind == ListKind.lines) continue;
      // Some programs count only the full stitches.
      final Tally(:full, :parts, :knots, :beads) = tally;
      final isSame =
          printed == full ||
          printed == full + parts ||
          printed == full + parts + knots + beads ||
          printed == knots ||
          printed == beads;
      result.update(
        thread.key,
        (before) => before.$2 ? before : (printed, isSame),
        ifAbsent: () => (printed, isSame),
      );
    }
    return result;
  }

  /// How long the lines with [look] are together, in squares.
  double lengthOf(int look) => [
    for (final (x1, y1, x2, y2, own) in draft.lines)
      if (own == look) sqrt(pow(x1 - x2, 2) + pow(y1 - y2, 2)),
  ].fold(0, (a, b) => a + b);
}

/// Reads a PDF. If there is no chart to be found in it, the user can show where
/// it is. Null if that doesn't work or the user doesn't want to: then they
/// already know why.
Future<PdfImport?> openPdf(BuildContext context, Uint8List bytes) async {
  final texts = AppLocalizations.of(context);
  final reader = await _openReader(context, bytes);
  if (reader == null) return null;
  var isUsed = false;
  try {
    if (!context.mounted) return null;
    final drafts = await _readWithProgress(
      context,
      reader,
      (onProgress) => reader.find(onProgress: onProgress),
    );
    if (drafts == null || !context.mounted) return null;
    final result = PdfImport(reader, drafts);
    if (drafts.isEmpty) {
      final wantsToShow = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(texts.noChartFound),
          content: Text(texts.noChartFoundText),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(texts.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(texts.showChart),
            ),
          ],
        ),
      );
      if (wantsToShow != true || !context.mounted) return null;
      if (!await showWhereChartIs(context, result)) return null;
    }
    isUsed = true;
    return result;
  } on FormatException {
    if (context.mounted) {
      await tell(context, texts.cantOpen, [texts.damagedPdf]);
    }
    return null;
  } finally {
    if (!isUsed) reader.close();
  }
}

/// Lets the user show where the chart is, and reads it there. Returns whether
/// [pdf] has a new draft.
Future<bool> showWhereChartIs(BuildContext context, PdfImport pdf) async {
  final texts = AppLocalizations.of(context);
  final navigator = Navigator.of(context);
  var places = pdf._draft?.places ?? const <ChartPlace>[];
  while (true) {
    final shown = await navigator.push(
      MaterialPageRoute<List<ChartPlace>>(
        builder: (_) => GuideScreen(reader: pdf.reader, places: places),
      ),
    );
    if (shown == null || !navigator.mounted) return false;
    PdfDraft? draft;
    try {
      final all = await _readWithProgress(navigator.context, pdf.reader, (
        onProgress,
      ) async {
        return [await pdf.reader.readShown(shown, onProgress: onProgress)];
      });
      // The user doesn't want to wait, and that closes the PDF.
      if (all == null) return false;
      draft = all.single;
    } on FormatException {
      // The same as nothing.
    }
    if (draft != null) {
      pdf.draft = draft;
      return true;
    }
    if (!navigator.mounted) return false;
    await tell(navigator.context, texts.noChartFound, [texts.noStitchesThere]);
    if (!navigator.mounted) return false;
    places = shown;
  }
}

/// Asks for the password if there is one.
Future<PdfReader?> _openReader(BuildContext context, Uint8List bytes) async {
  final texts = AppLocalizations.of(context);
  String? password;
  while (true) {
    try {
      return await PdfReader.open(bytes, password: password ?? '');
    } on PdfPasswordException {
      if (!context.mounted) return null;
      password = await showDialog<String>(
        context: context,
        builder: (_) => _PasswordDialog(isAgain: password != null),
      );
      if (password == null || !context.mounted) return null;
    } on Exception {
      if (context.mounted) {
        await tell(context, texts.cantOpen, [texts.damagedPdf]);
      }
      return null;
    }
  }
}

/// Shows how far [read] is. Null if the user cancels it.
Future<T?> _readWithProgress<T extends Object>(
  BuildContext context,
  PdfReader reader,
  Future<T> Function(OnProgress onProgress) read,
) async {
  final navigator = Navigator.of(context);
  final done = ValueNotifier<double?>(null);
  final dialog = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ProgressDialog(done: done, onCancel: reader.close),
  );
  navigator.push(dialog).ignore();
  busy.value++;
  try {
    return await read((part) => done.value = part);
  } on PdfCancelledException {
    return null;
  } finally {
    busy.value--;
    if (dialog.isActive) navigator.removeRoute(dialog);
    // The dialog still shows it while it goes away.
    Timer(const Duration(seconds: 1), done.dispose);
  }
}

class _ProgressDialog extends StatelessWidget {
  const _ProgressDialog({required this.done, required this.onCancel});

  /// From 0 to 1, or null if it isn't known yet.
  final ValueNotifier<double?> done;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return PopScope(
      canPop: false,
      child: AlertDialog(
        scrollable: true,
        title: Text(texts.readingPdf),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 16,
          children: [
            Text(texts.readingPdfLong),
            ValueListenableBuilder(
              valueListenable: done,
              builder: (_, value, _) => LinearProgressIndicator(value: value),
            ),
          ],
        ),
        actions: [TextButton(onPressed: onCancel, child: Text(texts.cancel))],
      ),
    );
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.isAgain});

  /// The last one was wrong.
  final bool isAgain;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _password = TextEditingController();
  var _isHidden = true;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _open() => Navigator.pop(context, _password.text);

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(texts.pdfPassword),
      content: TextField(
        controller: _password,
        autofocus: true,
        obscureText: _isHidden,
        autocorrect: false,
        enableSuggestions: false,
        onSubmitted: (_) => _open(),
        decoration: InputDecoration(
          labelText: texts.password,
          errorText: widget.isAgain ? texts.wrongPassword : null,
          suffixIcon: IconButton(
            tooltip: _isHidden ? texts.showPassword : texts.hidePassword,
            onPressed: () => setState(() => _isHidden = !_isHidden),
            icon: Icon(_isHidden ? Icons.visibility : Icons.visibility_off),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
        FilledButton(onPressed: _open, child: Text(texts.open)),
      ],
    );
  }
}
