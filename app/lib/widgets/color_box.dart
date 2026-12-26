import 'package:material_ui/material_ui.dart';

import '../chart/stitch_colors.dart';

/// The colour of a thread that has no symbol.
class ColorBox extends StatelessWidget {
  const ColorBox(this.color, {super.key});

  /// Written as `0xRRGGBB`. Empty if it's null.
  final int? color;

  @override
  Widget build(BuildContext context) => Container(
    width: 32,
    height: 32,
    decoration: BoxDecoration(
      color: color == null ? null : Color(opaque(color!)),
      border: Border.all(color: Theme.of(context).colorScheme.outline),
      borderRadius: BorderRadius.circular(4),
    ),
  );
}
