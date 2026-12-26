import 'dart:math';

import 'package:chart/chart.dart' hide Area;
import 'package:chart_pdf/chart_pdf.dart';
import 'package:material_ui/material_ui.dart';

import '../chart/stitch_colors.dart';
import '../l10n/app_localizations.dart';
import 'page_view.dart';
import 'pdf_import.dart';

/// Lets the user say what a symbol of a PDF means: which thread it is, and
/// which kind of stitch. Changes [pdf] right away.
class ThreadPicker extends StatefulWidget {
  const ThreadPicker.symbol(this.pdf, DraftSymbol this.symbol, {super.key})
    : line = null;

  const ThreadPicker.line(this.pdf, DraftLineLook this.line, {super.key})
    : symbol = null;

  final PdfImport pdf;

  /// One of these.
  final DraftSymbol? symbol;
  final DraftLineLook? line;

  @override
  State<ThreadPicker> createState() => _ThreadPickerState();
}

class _ThreadPickerState extends State<ThreadPicker> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  DraftThread? get _current => widget.symbol?.thread ?? widget.line?.thread;

  void _choose(DraftThread thread) {
    if (widget.symbol case final symbol?) {
      widget.pdf.setThread(symbol, thread);
    } else {
      widget.pdf.setLineThread(widget.line!, thread);
    }
    Navigator.pop(context);
  }

  /// What the PDF shows. Null if that says nothing about the thread, like a
  /// black symbol on white.
  int? get _color {
    final symbol = widget.symbol;
    final color = symbol?.color ?? widget.line!.color;
    // Without a symbol, the colour is all there is.
    if (symbol != null && (symbol.path == null || symbol.color != symbol.ink)) {
      return color;
    }
    final parts = [color >> 16, color >> 8 & 0xff, color & 0xff];
    return parts.reduce(max) - parts.reduce(min) > 30 ? color : null;
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final wanted = _search.text.trim();
    return Scaffold(
      appBar: AppBar(
        title: Text(texts.chooseThread),
        actions: [
          IconButton(
            tooltip: texts.seePdf,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => PdfScreen(reader: widget.pdf.reader),
              ),
            ),
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: texts.findThread,
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                Expanded(child: _list(texts, wanted)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _list(AppLocalizations texts, String wanted) {
    final items = <Widget Function()>[];
    if (wanted.isEmpty) items.add(() => _kinds(texts));

    final small = wanted.toLowerCase();
    bool fits(Iterable<Thread> threads) =>
        small.isEmpty ||
        threads.any(
          (t) =>
              t.fullCode.toLowerCase().contains(small) ||
              t.name.toLowerCase().contains(small),
        );
    // Each once, also if it is for crosses and for lines.
    final listed = {
      for (final thread in widget.pdf.draft.threads)
        if (fits(thread.threads)) thread.key: thread,
    }.values.toList();
    if (listed.isNotEmpty) {
      items
        ..add(() => _heading(texts.inPdfList))
        ..addAll([
          for (final thread in listed) () => _tile(thread.threads, thread),
        ]);
    }
    if (wanted.isEmpty) {
      if (_color case final color?) {
        items
          ..add(() => _heading(texts.similarThreads))
          ..addAll([
            for (final known in _nearest(color)) () => _knownTile(known),
          ]);
      }
    } else {
      items.add(
        () => ListTile(
          leading: const Icon(Icons.edit_outlined),
          title: Text(texts.useAsTyped(wanted)),
          onTap: () => _choose(
            DraftThread(
              threads: [Thread(brand: '', code: wanted)],
              color: _color,
            ),
          ),
        ),
      );
    }
    final known = [
      for (final brand in ThreadBrand.values)
        for (final thread in brand.threads)
          if (fits([thread.withStrands(null)])) thread,
    ];
    // The number itself first, and not each one that has it inside.
    if (small.isNotEmpty) {
      int rank(KnownThread t) => t.code.toLowerCase() == small
          ? 0
          : t.code.toLowerCase().startsWith(small)
          ? 1
          : 2;
      final sorted = [
        for (final r in [0, 1, 2])
          for (final t in known)
            if (rank(t) == r) t,
      ];
      known
        ..clear()
        ..addAll(sorted);
    }
    if (known.isNotEmpty) {
      items
        ..add(() => _heading(texts.allThreads))
        ..addAll([for (final thread in known) () => _knownTile(thread)]);
    }
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (_, i) => items[i](),
    );
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    ),
  );

  Widget _knownTile(KnownThread known) {
    final thread = known.withStrands(null);
    return _tile([thread], widget.pdf.threadOf(thread, known.color));
  }

  Widget _tile(List<Thread> threads, DraftThread thread) {
    final color = thread.color;
    final names = {
      for (final t in threads)
        if (t.name.isNotEmpty) t.name,
    };
    return ListTile(
      leading: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: color == null ? null : Color(opaque(color)),
          border: Border.all(color: Theme.of(context).colorScheme.outline),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      title: Text(threads.map((t) => t.fullCode).join(' + ')),
      subtitle: names.isEmpty ? null : Text(names.join(' + ')),
      selected: thread.key == _current?.key,
      onTap: () => _choose(thread),
    );
  }

  /// DMC only, because three brands of the same colour help nobody.
  static List<KnownThread> _nearest(int color) {
    double distance(int other) {
      final r = (color >> 16) - (other >> 16);
      final g = (color >> 8 & 0xff) - (other >> 8 & 0xff);
      final b = (color & 0xff) - (other & 0xff);
      // The eye sees red differently in dark and light colours.
      final red = ((color >> 16) + (other >> 16)) / 2 / 256;
      return (2 + red) * r * r + 4 * g * g + (3 - red) * b * b;
    }

    return (ThreadBrand.dmc.threads.toList()
          ..sort((a, b) => distance(a.color).compareTo(distance(b.color))))
        .take(8)
        .toList();
  }

  Widget _kinds(AppLocalizations texts) {
    final symbol = widget.symbol;
    final Widget choice;
    if (symbol != null) {
      choice = Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final (use, name) in [
            (SymbolUse.stitch, texts.crossOrPart),
            (SymbolUse.half, texts.stitchHalf),
            (SymbolUse.knot, texts.stitchKnot),
            (SymbolUse.bead, texts.stitchBead),
            (SymbolUse.nothing, texts.notAStitch),
          ])
            ChoiceChip(
              label: Text(name),
              selected: symbol.use == use,
              onSelected: (_) {
                setState(() => widget.pdf.change((_) => symbol.use = use));
                if (use == SymbolUse.nothing) Navigator.pop(context);
              },
            ),
        ],
      );
    } else {
      final line = widget.line!;
      choice = Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final (isStitch, name) in [
            (true, texts.stitchBack),
            (false, texts.notAStitch),
          ])
            ChoiceChip(
              label: Text(name),
              selected: line.isStitch == isStitch,
              onSelected: (_) {
                setState(
                  () => widget.pdf.change((_) => line.isStitch = isStitch),
                );
                if (!isStitch) Navigator.pop(context);
              },
            ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(texts.whatIsIt),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: choice,
        ),
      ],
    );
  }
}
