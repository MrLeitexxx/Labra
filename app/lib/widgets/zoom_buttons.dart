import 'package:material_ui/material_ui.dart';

import '../chart/view_position.dart';
import '../l10n/app_localizations.dart';

class ZoomButtons extends StatelessWidget {
  const ZoomButtons(this.position, {super.key, required this.isFlat});

  final ViewPosition position;

  /// Beside each other, if there is little height.
  final bool isFlat;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 3,
      child: Flex(
        direction: isFlat ? Axis.horizontal : Axis.vertical,
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: texts.zoomIn,
            icon: const Icon(Icons.add),
            onPressed: () => position.zoom(1.5),
          ),
          IconButton(
            tooltip: texts.zoomOut,
            icon: const Icon(Icons.remove),
            onPressed: () => position.zoom(1 / 1.5),
          ),
          IconButton(
            tooltip: texts.showAll,
            icon: const Icon(Icons.fit_screen_outlined),
            onPressed: position.fit,
          ),
        ],
      ),
    );
  }
}
