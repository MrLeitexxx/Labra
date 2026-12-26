import 'package:chart/chart.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'color_box.dart';
import 'symbol_box.dart';

/// Something to choose in a [ThreadSearch].
class ThreadChoice {
  const ThreadChoice(this.threads, this.color, {this.title, this.symbol});

  ThreadChoice.known(KnownThread known)
    : this([known.withStrands(null)], known.color);

  /// More than one for a blend.
  final List<Thread> threads;

  /// Written as `0xRRGGBB`. Null if nobody knows.
  final int? color;

  /// If the numbers of the threads don't say enough.
  final String? title;

  /// As in the chart.
  final Path? symbol;
}

/// Finds a thread by its number, its name or its colour.
class ThreadSearch extends StatefulWidget {
  const ThreadSearch({
    super.key,
    this.header,
    this.listed = const [],
    this.listedTitle = '',
    this.color,
    this.without,
    this.isSelected,
    required this.onChosen,
  });

  /// Goes first, as long as nobody searches.
  final Widget? header;

  /// Those that the user probably wants.
  final List<ThreadChoice> listed;
  final String listedTitle;

  /// Shows the threads that look most like this.
  final int? color;

  /// Isn't among those, because the user wants another one.
  final Thread? without;
  final bool Function(ThreadChoice choice)? isSelected;
  final ValueChanged<ThreadChoice> onChosen;

  @override
  State<ThreadSearch> createState() => _ThreadSearchState();
}

class _ThreadSearchState extends State<ThreadSearch> {
  String _text = '';

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                onChanged: (text) => setState(() => _text = text),
                decoration: InputDecoration(
                  hintText: texts.findThread,
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            Expanded(child: _list(texts)),
          ],
        ),
      ),
    );
  }

  Widget _list(AppLocalizations texts) {
    final wanted = _text.trim(), small = wanted.toLowerCase();
    final items = <Widget Function()>[];
    void section(String title, Iterable<ThreadChoice> choices) {
      if (choices.isEmpty) return;
      items
        ..add(() => SearchHeading(title))
        ..addAll([for (final choice in choices) () => _tile(choice)]);
    }

    if (widget.header case final header? when wanted.isEmpty) {
      items.add(() => header);
    }
    section(widget.listedTitle, [
      for (final choice in widget.listed)
        if (small.isEmpty ||
            choice.threads.any(
              (thread) => '${thread.fullCode} ${thread.name}'
                  .toLowerCase()
                  .contains(small),
            ))
          choice,
    ]);
    if (wanted.isEmpty) {
      if (widget.color case final color?) {
        // DMC only, because three brands of the same colour help nobody.
        section(
          texts.similarThreads,
          [
            for (final thread in nearestThreads(color, count: 9))
              if (!(widget.without?.isSameAs(thread.withStrands(null)) ??
                  false))
                ThreadChoice.known(thread),
          ].take(8),
        );
      }
    } else {
      items.add(
        () => ListTile(
          leading: const Icon(Icons.edit_outlined),
          title: Text(texts.useAsTyped(wanted)),
          onTap: () => widget.onChosen(
            ThreadChoice([Thread(code: wanted)], widget.color),
          ),
        ),
      );
    }
    section(texts.allThreads, searchThreads(wanted).map(ThreadChoice.known));
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (_, i) => items[i](),
    );
  }

  Widget _tile(ThreadChoice choice) {
    final names = {
      for (final thread in choice.threads)
        if (thread.name.isNotEmpty) thread.name,
    };
    return ListTile(
      leading: choice.symbol == null
          ? ColorBox(choice.color)
          : SymbolBox(symbol: choice.symbol!, color: choice.color!),
      title: Text(
        choice.title ??
            choice.threads.map((thread) => thread.fullCode).join(' + '),
      ),
      subtitle: names.isEmpty ? null : Text(names.join(' + ')),
      selected: widget.isSelected?.call(choice) ?? false,
      onTap: () => widget.onChosen(choice),
    );
  }
}

class SearchHeading extends StatelessWidget {
  const SearchHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    ),
  );
}

/// Asks for a thread on a screen of its own. Gives null if the user goes back.
Future<ThreadChoice?> chooseThread(
  BuildContext context, {
  required String title,
  List<ThreadChoice> listed = const [],
  String listedTitle = '',
  int? color,
  Thread? without,
}) => Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: ThreadSearch(
          listed: listed,
          listedTitle: listedTitle,
          color: color,
          without: without,
          onChosen: (choice) => Navigator.pop(context, choice),
        ),
      ),
    ),
  ),
);
