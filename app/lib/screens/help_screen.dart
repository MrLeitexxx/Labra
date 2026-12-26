import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// How everything works, in short topics.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key, this.onSample, this.hasKeyboard});

  /// Opens the pattern to practise on, if that is possible from here.
  final VoidCallback? onSample;

  /// For tests. Usually only Windows has a keyboard.
  final bool? hasKeyboard;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final topics = [
      (Icons.folder_open, texts.helpOpen, texts.helpOpenText),
      (Icons.pan_tool_alt_outlined, texts.helpMove, texts.helpMoveText),
      (Icons.check, texts.helpMark, texts.helpMarkText),
      (Icons.border_color_outlined, texts.helpColor, texts.helpColorText),
      (Icons.timeline, texts.helpLines, texts.helpLinesText),
      (Icons.change_history, texts.helpPairs, texts.helpPairsText),
      (Icons.push_pin_outlined, texts.helpPark, texts.helpParkText),
      (Icons.shopping_basket_outlined, texts.helpBuy, texts.helpBuyText),
      (Icons.insights, texts.helpProgress, texts.helpProgressText),
      (Icons.edit_outlined, texts.helpCorrect, texts.helpCorrectText),
      (Icons.tune, texts.helpView, texts.helpViewText),
      (Icons.save_outlined, texts.helpSave, texts.helpSaveText),
      (Icons.hearing, texts.helpAccess, texts.helpAccessText),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(texts.help)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                if (onSample != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 12,
                      children: [
                        Text(texts.sampleHint),
                        FilledButton.tonalIcon(
                          onPressed: onSample,
                          icon: const Icon(Icons.sailing_outlined),
                          label: Text(texts.trySample),
                        ),
                      ],
                    ),
                  ),
                for (final (icon, title, text) in topics)
                  _topic(context, icon, title, [
                    // Every line of the text is a paragraph.
                    for (final part in text.split('\n')) Text(part),
                  ]),
                if (hasKeyboard ?? Platform.isWindows)
                  _topic(context, Icons.keyboard_outlined, texts.helpKeys, [
                    for (final (keys, meaning) in _keys(texts))
                      _shortcut(context, keys, meaning),
                  ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _topic(
    BuildContext context,
    IconData icon,
    String title,
    List<Widget> content,
  ) => ExpansionTile(
    leading: Icon(icon),
    title: Text(title),
    shape: const Border(),
    expandedCrossAxisAlignment: CrossAxisAlignment.start,
    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    children: [
      for (final item in content)
        Padding(padding: const EdgeInsets.only(bottom: 10), child: item),
    ],
  );

  Widget _shortcut(BuildContext context, String keys, String meaning) =>
      MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Expanded(
              flex: 2,
              child: Text(
                keys,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            Expanded(flex: 5, child: Text(meaning)),
          ],
        ),
      );

  static List<(String, String)> _keys(AppLocalizations texts) => [
    ('Ctrl+O', texts.keyOpen),
    ('F1', texts.help),
    (texts.keysArrows, texts.keyArrows),
    ('+  −  0', texts.keyZoom),
    ('G', texts.goTo),
    (texts.keysShiftArrows, texts.keyShiftArrows),
    (texts.keysSpace, texts.keySpace),
    ('M', texts.keyMark),
    ('R', texts.toolArea),
    ('C', texts.toolConnected),
    ('P', texts.toolPark),
    ('X', texts.toolMistake),
    ('L', texts.protectDone),
    ('Ctrl+Z', texts.undo),
    ('Ctrl+Y', texts.redo),
    ('1–6', texts.keyViews),
    ('H', texts.keyHighlight),
    ('N', texts.keyNext),
    ('T', texts.threads),
    ('B', texts.places),
    ('V', texts.view),
    ('Esc', texts.keyEscape),
    ('1–8', texts.keyCorrect),
  ];
}
