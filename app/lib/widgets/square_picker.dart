import 'package:chart/chart.dart';
import 'package:material_ui/material_ui.dart';

import '../chart/chart_session.dart';
import '../chart/tool.dart';
import '../l10n/app_localizations.dart';
import 'square_card.dart';
import 'symbol_box.dart';
import 'thread_list.dart';

/// One square, large enough to tap the stitch or the corner that the user
/// means. Gives the stitch, and the point in the chart.
class SquarePicker extends StatelessWidget {
  const SquarePicker({
    super.key,
    required this.session,
    required this.cell,
    required this.stitches,
  });

  final ChartSession session;
  final int cell;

  /// Those to choose from.
  final List<int> stitches;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final chart = session.chart;
    final origin = Offset(
      (cell % chart.width).toDouble(),
      (cell ~/ chart.width).toDouble(),
    );
    final isParking = session.tool == Tool.park;
    // On a small phone the names below have to stay in reach.
    final side = (MediaQuery.sizeOf(context).shortestSide * 0.55).clamp(
      120.0,
      260.0,
    );
    return AlertDialog(
      scrollable: true,
      title: Text(isParking ? texts.whichCorner : texts.whichStitch),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          // Each stitch has a button below, for those who can't see this.
          ExcludeSemantics(
            child: GestureDetector(
              onTapUp: (details) {
                final point = origin + details.localPosition / side;
                final meant = session.meantBy(point, scale: side);
                final number = meant
                    .where(stitches.contains)
                    .followedBy(stitches)
                    .first;
                Navigator.pop(context, (number, point));
              },
              child: ClipRect(
                child: CustomPaint(
                  size: Size.square(side),
                  painter: _SquarePainter(session, origin, side),
                ),
              ),
            ),
          ),
          if (stitches.length > 1)
            for (final number in stitches) _name(context, texts, number),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
      ],
    );
  }

  Widget _name(BuildContext context, AppLocalizations texts, int number) {
    final chart = session.chart;
    final color = chart.palette[chart.colorOf(number) - 1];
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: SymbolBox(
        symbol: session.drawing.symbols[chart.colorOf(number) - 1],
        color: color.color,
      ),
      title: Text(color.title(texts, chart.colorOf(number))),
      subtitle: Text(SquareCard.describe(texts, session, number)),
      onTap: () {
        final (:x, :y) = chart.middleOf(number);
        Navigator.pop(context, (number, Offset(x, y)));
      },
    );
  }
}

class _SquarePainter extends CustomPainter {
  _SquarePainter(this.session, this.origin, this.side)
    : super(repaint: session.drawing);

  final ChartSession session;
  final Offset origin;
  final double side;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(side)
      ..translate(-origin.dx, -origin.dy);
    session.drawing.paint(
      canvas,
      origin & const Size.square(1),
      side,
      pixelRatio: 1,
    );
    canvas
      ..restore()
      ..drawRect(
        Offset.zero & size,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
  }

  @override
  bool shouldRepaint(_SquarePainter old) => true;
}
