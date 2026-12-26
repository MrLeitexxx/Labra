import 'package:material_ui/material_ui.dart';

import '../chart/chart_session.dart';
import '../chart/tool.dart';
import '../l10n/app_localizations.dart';

extension ToolLook on Tool {
  IconData get icon => switch (this) {
    Tool.move => Icons.pan_tool_alt_outlined,
    Tool.mark => Icons.check,
    Tool.area => Icons.highlight_alt,
    Tool.connected => Icons.format_color_fill,
    Tool.park => Icons.push_pin_outlined,
    Tool.mistake => Icons.heart_broken_outlined,
  };

  String title(AppLocalizations texts) => switch (this) {
    Tool.move => texts.toolMove,
    Tool.mark => texts.toolMark,
    Tool.area => texts.toolArea,
    Tool.connected => texts.toolConnected,
    Tool.park => texts.toolPark,
    Tool.mistake => texts.toolMistake,
  };
}

/// What a finger does on the chart, undo and redo.
class ToolBar extends StatelessWidget {
  const ToolBar({
    super.key,
    required this.session,
    required this.onUndo,
    required this.onRedo,
    required this.isCompact,
    this.direction = Axis.horizontal,
  });

  final ChartSession session;
  final VoidCallback onUndo, onRedo;

  /// Has the tools that are used less often in a menu.
  final bool isCompact;
  final Axis direction;

  static const _inMenu = [
    Tool.area, Tool.connected, Tool.park, Tool.mistake, //
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) {
      final texts = AppLocalizations.of(context);
      return Flex(
        direction: direction,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        mainAxisSize: direction == Axis.horizontal
            ? MainAxisSize.max
            : MainAxisSize.min,
        children: [
          Flex(
            direction: direction,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final tool in Tool.values)
                if (!isCompact || !_inMenu.contains(tool))
                  _tool(context, texts, tool),
              if (isCompact) _menu(context, texts) else _lock(texts),
            ],
          ),
          Flex(
            direction: direction,
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: texts.undo,
                icon: const Icon(Icons.undo),
                onPressed: session.canUndo ? onUndo : null,
              ),
              IconButton(
                tooltip: texts.redo,
                icon: const Icon(Icons.redo),
                onPressed: session.canRedo ? onRedo : null,
              ),
            ],
          ),
        ],
      );
    },
  );

  static ButtonStyle? _styleOf(BuildContext context, bool isSelected) {
    if (!isSelected) return null;
    final colors = Theme.of(context).colorScheme;
    return IconButton.styleFrom(
      backgroundColor: colors.primary,
      foregroundColor: colors.onPrimary,
    );
  }

  Widget _tool(BuildContext context, AppLocalizations texts, Tool tool) {
    final isSelected = session.tool == tool;
    final isLocked = tool == Tool.mark && session.isLocked;
    return Semantics(
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      child: IconButton(
        tooltip: isLocked ? texts.toolMarkLocked : tool.title(texts),
        style: _styleOf(context, isSelected),
        icon: isLocked
            ? Badge(
                backgroundColor: Colors.transparent,
                textColor: IconTheme.of(context).color,
                label: Icon(
                  Icons.lock,
                  size: 13,
                  color: isSelected
                      ? Theme.of(context).colorScheme.onPrimary
                      : null,
                ),
                child: Icon(tool.icon),
              )
            : Icon(tool.icon),
        onPressed: () => session.tool = tool,
      ),
    );
  }

  Widget _lock(AppLocalizations texts) => IconButton(
    tooltip: texts.protectDone,
    isSelected: session.isLocked,
    icon: const Icon(Icons.lock_open_outlined),
    selectedIcon: const Icon(Icons.lock),
    onPressed: () => session.isLocked = !session.isLocked,
  );

  Widget _menu(BuildContext context, AppLocalizations texts) {
    final isSelected = _inMenu.contains(session.tool);
    // Null is for protecting done stitches.
    return PopupMenuButton<Tool?>(
      tooltip: texts.moreTools,
      style: _styleOf(context, isSelected),
      icon: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(isSelected ? session.tool.icon : Icons.more_horiz),
          // Beside the chart, it would push that away.
          if (isSelected && direction == Axis.horizontal)
            const Icon(Icons.arrow_drop_down, size: 16),
        ],
      ),
      itemBuilder: (context) => [
        for (final tool in _inMenu)
          PopupMenuItem(
            value: tool,
            onTap: () => session.tool = tool,
            child: Row(
              spacing: 16,
              children: [
                Icon(tool.icon),
                Expanded(child: Text(tool.title(texts))),
                if (tool == session.tool) const Icon(Icons.check),
              ],
            ),
          ),
        const PopupMenuDivider(),
        CheckedPopupMenuItem(
          value: null,
          checked: session.isLocked,
          onTap: () => session.isLocked = !session.isLocked,
          child: Text(texts.protectDone),
        ),
      ],
    );
  }
}
