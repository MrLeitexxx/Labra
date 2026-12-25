import 'package:chart/chart.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// Asks for a column and a row, counted from 1 as on a printed chart. Gives
/// the square, or null.
class GoToDialog extends StatefulWidget {
  const GoToDialog({super.key, required this.chart, this.start});

  final Chart chart;
  final (int x, int y)? start;

  @override
  State<GoToDialog> createState() => _GoToDialogState();
}

class _GoToDialogState extends State<GoToDialog> {
  final _form = GlobalKey<FormState>();
  late final _column = _field(widget.start?.$1);
  late final _row = _field(widget.start?.$2);

  /// The old number is selected, so that typing replaces it.
  static TextEditingController _field(int? number) {
    final text = number == null ? '' : '${number + 1}';
    return TextEditingController.fromValue(
      TextEditingValue(
        text: text,
        selection: TextSelection(baseOffset: 0, extentOffset: text.length),
      ),
    );
  }

  @override
  void dispose() {
    _column.dispose();
    _row.dispose();
    super.dispose();
  }

  void _go() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(context, (
      int.parse(_column.text) - 1,
      int.parse(_row.text) - 1,
    ));
  }

  Widget _input(
    TextEditingController controller,
    String label,
    int last, {
    bool isLast = false,
  }) {
    final range = AppLocalizations.of(context).outOfRange(last);
    return TextFormField(
      controller: controller,
      autofocus: !isLast,
      keyboardType: TextInputType.number,
      textInputAction: isLast ? TextInputAction.go : TextInputAction.next,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(8),
      ],
      decoration: InputDecoration(
        labelText: label,
        helperText: range,
        border: const OutlineInputBorder(),
      ),
      validator: (text) {
        final number = int.tryParse(text ?? '') ?? 0;
        return number >= 1 && number <= last ? null : range;
      },
      onFieldSubmitted: isLast ? (_) => _go() : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(texts.goTo),
      scrollable: true,
      content: Form(
        key: _form,
        child: Padding(
          // Leaves room for the labels on the edge of the fields.
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            spacing: 12,
            children: [
              _input(_column, texts.column, widget.chart.width),
              _input(_row, texts.row, widget.chart.height, isLast: true),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
        FilledButton(onPressed: _go, child: Text(texts.go)),
      ],
    );
  }
}
