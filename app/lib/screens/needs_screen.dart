import 'dart:math';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../chart/chart_session.dart';
import '../l10n/app_localizations.dart';
import '../widgets/color_box.dart';
import '../widgets/thread_card.dart';

/// What to buy for a project: how many skeins of each thread, and the beads.
class NeedsScreen extends StatefulWidget {
  const NeedsScreen({
    super.key,
    required this.session,
    required this.details,
    required this.onChange,
  });

  final ChartSession session;
  final ProjectDetails details;

  /// Saves the fabric and the strands.
  final ValueChanged<ProjectDetails> onChange;

  @override
  State<NeedsScreen> createState() => _NeedsScreenState();
}

class _NeedsScreenState extends State<NeedsScreen> {
  late ProjectDetails _details = widget.details;

  /// Whether to leave out what is done.
  bool _onlyLeft = false;

  static const _counts = [
    8, 9, 10, 11, 12, 12.5, 13, 14, 15, 16, 18, 20, 22, 25, 28, 32, //
  ];

  void _change({
    double? Function()? count,
    int? Function()? strands,
    int? Function()? lineStrands,
  }) {
    setState(
      () => _details = _details.withStyle(
        countPerInch: count == null ? _details.countPerInch : count(),
        strands: strands == null ? _details.strands : strands(),
        lineStrands: lineStrands == null ? _details.lineStrands : lineStrands(),
      ),
    );
    widget.onChange(_details);
  }

  /// How many to buy.
  int _amount(ThreadNeed need) => need.beads > 0
      ? (_onlyLeft ? need.beadsLeft : need.beads)
      : (_onlyLeft ? need.skeinsLeft : need.skeins);

  static String _title(AppLocalizations texts, ThreadNeed need) =>
      need.thread?.fullCode ?? texts.unnamedColor(need.number);

  static String _amountText(
    AppLocalizations texts,
    ThreadNeed need,
    int amount,
  ) {
    final text = NumberFormat.decimalPattern(texts.localeName).format(amount);
    return need.beads > 0
        ? texts.beadCount(amount, text)
        : texts.skeinCount(amount, text);
  }

  Future<void> _copy(List<ThreadNeed> needs) async {
    final texts = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(
      ClipboardData(
        text: [
          widget.session.title,
          for (final need in needs)
            [
              '${_title(texts, need)} ${need.thread?.name ?? ''}'.trim(),
              _amountText(texts, need, _amount(need)),
            ].join(': '),
        ].join('\n'),
      ),
    );
    messenger.showSnackBar(SnackBar(content: Text(texts.listCopied)));
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final session = widget.session;
    final needs =
        [
          for (final need in needsOf(
            session.marks,
            _details.styleFor(session.chart),
          ))
            if (_amount(need) > 0) need,
        ]..sort(
          (a, b) => switch ((a.thread, b.thread)) {
            _ when (a.beads > 0) != (b.beads > 0) => a.beads > 0 ? 1 : -1,
            (final a?, final b?) => compareThreads(a, b),
            (null, null) => a.number.compareTo(b.number),
            (null, _) => 1,
            _ => -1,
          },
        );
    final skeins = [
      for (final need in needs)
        if (need.beads == 0) _amount(need),
    ];
    final styles = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(texts.whatToBuy),
        actions: [
          IconButton(
            tooltip: texts.copyList,
            icon: const Icon(Icons.copy),
            onPressed: needs.isEmpty ? null : () => _copy(needs),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: _choices(texts),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text(texts.countHint, style: styles.bodySmall),
                ),
                if (session.progress.$1 > 0)
                  SwitchListTile(
                    title: Text(texts.onlyForLeft),
                    value: _onlyLeft,
                    onChanged: (value) => setState(() => _onlyLeft = value),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Semantics(
                    header: true,
                    child: Text(
                      needs.isEmpty
                          ? texts.nothingToBuy
                          : skeins.isEmpty
                          ? texts.beads
                          : texts.needsTotal(
                              texts.threadsNeeded(skeins.length),
                              texts.skeinCount(
                                skeins.fold(0, (a, b) => a + b),
                                NumberFormat.decimalPattern(texts.localeName)
                                    .format(skeins.fold(0, (a, b) => a + b)),
                              ),
                            ),
                      style: styles.titleMedium,
                    ),
                  ),
                ),
                for (final need in needs) _item(texts, need),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Text(texts.needsNote, style: styles.bodySmall),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(AppLocalizations texts, ThreadNeed need) {
    final skein = need.exactSkeins == 0
        ? 0.0
        : _onlyLeft
        ? need.exactSkeins * need.metresLeft / need.metres
        : need.exactSkeins;
    final lines = [
      if (need.thread?.name case final name? when name.isNotEmpty) name,
      // Otherwise one skein is enough anyway.
      if (skein >= 0.1) skeinsText(texts, skein),
    ];
    return ListTile(
      leading: ColorBox(need.color),
      // Large text goes below each other.
      title: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        children: [
          Text(_title(texts, need)),
          Text(
            _amountText(texts, need, _amount(need)),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
      subtitle: lines.isEmpty ? null : Text(lines.join(' · ')),
    );
  }

  Widget _choices(AppLocalizations texts) {
    final format = NumberFormat.decimalPattern(texts.localeName)
      ..maximumFractionDigits = 1;
    final count = _details.styleFor(widget.session.chart).countPerInch;
    Widget strands(String label, int? value, ValueChanged<int?> onChanged) =>
        _menu<int?>(label, value, {
          null: texts.asInPattern,
          for (var i = 1; i <= 6; i++) i: texts.strands(i),
          if (value != null && value > 6) value: texts.strands(value),
        }, onChanged);
    return Wrap(
      spacing: 12,
      runSpacing: 16,
      children: [
        _menu<double>(texts.stitchesPerInch, count, {
          for (final item in {
            ..._counts.map((n) => n + 0.0),
            count,
          }.toList()..sort())
            item: format.format(item),
        }, (value) => _change(count: () => value)),
        strands(
          texts.crosses,
          _details.strands,
          (value) => _change(strands: () => value),
        ),
        strands(
          texts.stitchBack,
          _details.lineStrands,
          (value) => _change(lineStrands: () => value),
        ),
      ],
    );
  }

  Widget _menu<T>(
    String label,
    T value,
    Map<T, String> items,
    ValueChanged<T> onChanged,
  ) => SizedBox(
    width: min(
      MediaQuery.textScalerOf(context).scale(200),
      MediaQuery.sizeOf(context).width - 32,
    ),
    child: DropdownButtonFormField<T>(
      key: ValueKey(label),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      items: [
        for (final MapEntry(:key, :value) in items.entries)
          DropdownMenuItem(value: key, child: Text(value)),
      ],
      onChanged: (value) => onChanged(value as T),
    ),
  );
}
