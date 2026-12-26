import 'dart:async';

import 'package:chart_pdf/chart_pdf.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'page_view.dart';

/// Lets the user show where the chart is in a PDF: on which pages, between
/// which corners, and how many squares there are. Gives the places, or null.
class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key, required this.reader, this.places = const []});

  final PdfReader reader;

  /// What is known already.
  final List<ChartPlace> places;

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

/// The part of the chart on one page.
class _Part {
  _Part(this.area);

  _Part.of(ChartPlace place)
    : area = Rect.fromLTRB(place.left, place.top, place.right, place.bottom),
      columns = place.columns,
      rows = place.rows,
      column = place.column,
      row = place.row,
      isTurned = place.isTurned;

  Rect area;

  /// Null if nobody has counted yet.
  int? columns, rows;
  int column = 0, row = 0;
  bool isTurned = false;
  bool cantCount = false;

  ChartPlace placeOn(int page) => ChartPlace(
    page: page,
    left: area.left,
    top: area.top,
    right: area.right,
    bottom: area.bottom,
    columns: columns!,
    rows: rows!,
    column: column,
    row: row,
    isTurned: isTurned,
  );
}

class _GuideScreenState extends State<GuideScreen> {
  late final _parts = <int, _Part>{
    for (final place in widget.places.reversed) place.page: _Part.of(place),
  };
  late var _page = widget.places.firstOrNull?.page ?? 0;

  /// Only the last measurement counts.
  var _measured = 0;

  _Part? get _part => _parts[_page];

  Future<void> _add() async {
    final page = _page;
    final (width, height) = widget.reader.pages[page];
    // Pages of one chart are often alike.
    final before = [
      for (final other in _parts.keys)
        if (other < page) other,
    ]..sort();
    final last = before.isEmpty ? null : _parts[before.last]!;
    final isAlike =
        last != null && widget.reader.pages[before.last] == (width, height);
    final part = _Part(
      isAlike
          ? last.area
          : Rect.fromLTRB(width * .1, height * .1, width * .9, height * .9),
    );
    if (last != null) {
      part
        ..column = last.column + (last.columns ?? 0)
        ..row = last.row;
    }
    setState(() => _parts[page] = part);
    if (isAlike) await _measure();
  }

  /// Counts the squares, and moves the corners to the nearest lines.
  Future<void> _measure() async {
    final part = _part;
    if (part == null) return;
    final id = ++_measured, area = part.area;
    ChartPlace? found;
    try {
      found = await widget.reader.measure(
        _page,
        area.left,
        area.top,
        area.right,
        area.bottom,
      );
    } on Exception {
      // The same as not finding any.
    }
    if (!mounted || id != _measured) return;
    setState(() {
      part.cantCount = found == null;
      if (found == null) return;
      part
        ..area = Rect.fromLTRB(found.left, found.top, found.right, found.bottom)
        ..columns = found.columns
        ..rows = found.rows
        ..isTurned = found.isTurned;
      // The page can have numbers at its edge.
      if (found.column > 0 || found.row > 0) {
        part
          ..column = found.column
          ..row = found.row;
      }
    });
  }

  void _goTo(int page) {
    _measured++;
    setState(() => _page = page);
  }

  bool get _isReady =>
      _parts.isNotEmpty &&
      _parts.values.every((p) => p.columns != null && p.rows != null);

  void _finish() => Navigator.pop(context, [
    for (final page in _parts.keys.toList()..sort())
      _parts[page]!.placeOn(page),
  ]);

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final part = _part;
    final page = PdfPageView(
      reader: widget.reader,
      page: _page,
      area: part?.area,
      columns: part?.columns,
      rows: part?.rows,
      onChange: (area) => setState(() => part!.area = area),
      onChangeEnd: () => unawaited(_measure()),
    );
    final about = _about(texts);
    final finish = Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: _isReady ? _finish : null,
          child: Text(texts.readChart),
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(texts.showChart)),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, room) => room.maxWidth > 700
              ? Row(
                  children: [
                    Expanded(child: page),
                    SizedBox(
                      width: 320,
                      child: Column(
                        children: [
                          Expanded(child: SingleChildScrollView(child: about)),
                          finish,
                        ],
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    Expanded(child: page),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: room.maxHeight * .5,
                      ),
                      child: SingleChildScrollView(child: about),
                    ),
                    finish,
                  ],
                ),
        ),
      ),
    );
  }

  Widget _about(AppLocalizations texts) {
    final part = _part;
    final styles = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.reader.pages.length > 1)
          PageBar(
            page: _page,
            count: widget.reader.pages.length,
            onChanged: _goTo,
          ),
        SwitchListTile(
          title: Text(texts.chartOnPage),
          value: part != null,
          onChanged: (isOn) =>
              isOn ? unawaited(_add()) : setState(() => _parts.remove(_page)),
        ),
        if (part != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text(
                  part.cantCount ? texts.cantCountSquares : texts.showChartHint,
                ),
                Row(
                  spacing: 8,
                  children: [
                    _number(
                      'columns',
                      texts.squaresAcross,
                      part.columns,
                      (value) => part.columns = value,
                    ),
                    _number(
                      'rows',
                      texts.squaresDown,
                      part.rows,
                      (value) => part.rows = value,
                    ),
                  ],
                ),
                Row(
                  spacing: 8,
                  children: [
                    _number(
                      'column',
                      texts.firstColumn,
                      part.column + 1,
                      (value) => part.column = (value ?? 1) - 1,
                    ),
                    _number(
                      'row',
                      texts.firstRow,
                      part.row + 1,
                      (value) => part.row = (value ?? 1) - 1,
                    ),
                  ],
                ),
                if (widget.reader.pages.length > 1)
                  Text(texts.firstSquareHint, style: styles.bodySmall),
              ],
            ),
          ),
      ],
    );
  }

  Widget _number(
    String name,
    String label,
    int? value,
    ValueChanged<int?> onChanged,
  ) => Expanded(
    child: _NumberField(
      // Each page has its own.
      key: ValueKey((_page, name)),
      label: label,
      value: value,
      onChanged: (value) => setState(() => onChanged(value)),
    ),
  );
}

/// A number from 1 to 9999. It also changes by itself after the user moved the
/// corners.
class _NumberField extends StatefulWidget {
  const _NumberField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int? value;

  /// Null if there is no number in it.
  final ValueChanged<int?> onChanged;

  @override
  State<_NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<_NumberField> {
  late final _text = TextEditingController(text: _textOf(widget.value));

  static String _textOf(int? value) => value == null ? '' : '$value';

  static int? _numberOf(String text) {
    final value = int.tryParse(text);
    return value == null || value < 1 ? null : value;
  }

  @override
  void didUpdateWidget(_NumberField old) {
    super.didUpdateWidget(old);
    // Not while the user has just emptied it to type another one.
    if (widget.value == old.value || widget.value == _numberOf(_text.text)) {
      return;
    }
    if (_text.text.isEmpty && widget.value == 1) return;
    _text.text = _textOf(widget.value);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _text,
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(4),
    ],
    onChanged: (text) => widget.onChanged(_numberOf(text)),
    decoration: InputDecoration(
      labelText: widget.label,
      isDense: true,
      border: const OutlineInputBorder(),
    ),
  );
}
