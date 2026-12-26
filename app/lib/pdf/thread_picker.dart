import 'dart:math';

import 'package:chart_pdf/chart_pdf.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../widgets/thread_search.dart';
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
    // Each once, also if it is for crosses and for lines.
    final listed = {
      for (final thread in widget.pdf.draft.threads) thread.key: thread,
    }.values;
    final choices = {
      for (final thread in listed)
        ThreadChoice(thread.threads, thread.color): thread,
    };
    DraftThread draftOf(ThreadChoice choice) {
      if (choices[choice] case final listed?) return listed;
      final thread = choice.threads.single;
      return thread.brand.isEmpty
          ? DraftThread(threads: [thread], color: choice.color)
          : widget.pdf.threadOf(thread, choice.color!);
    }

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
        child: ThreadSearch(
          header: _kinds(texts),
          listed: [...choices.keys],
          listedTitle: texts.inPdfList,
          color: _color,
          isSelected: (choice) => draftOf(choice).key == _current?.key,
          onChosen: (choice) => _choose(draftOf(choice)),
        ),
      ),
    );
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
        SearchHeading(texts.whatIsIt),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: choice,
        ),
      ],
    );
  }
}
