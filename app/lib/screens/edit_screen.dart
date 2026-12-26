import 'dart:async';

import 'package:chart/chart.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../chart/chart_editor.dart';
import '../chart/chart_look.dart';
import '../chart/chart_session.dart';
import '../chart/chart_view.dart';
import '../chart/view_position.dart';
import '../l10n/app_localizations.dart';
import '../widgets/square_picker.dart';
import '../widgets/symbol_box.dart';
import '../widgets/thread_list.dart';
import '../widgets/thread_search.dart';
import '../widgets/zoom_buttons.dart';

/// What the user comes back with.
class EditResult {
  const EditResult(this.history, this.center, this.scale);

  final MarkHistory history;

  /// Where they were.
  final Offset center;
  final double? scale;
}

/// Adds and corrects single stitches, for a chart that the app couldn't read
/// completely. Works on a session of its own, so that everything is as before
/// when the user goes back.
class EditScreen extends StatefulWidget {
  const EditScreen({
    super.key,
    required this.history,
    required this.title,
    required this.look,
    required this.center,
    required this.scale,
    this.onSave,
  });

  final MarkHistory history;
  final String title;
  final ChartLook look;
  final Offset center;
  final double? scale;

  /// Saves the chart. Ends when that is done.
  final Future<bool> Function(MarkHistory history)? onSave;

  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _session = ChartSession(
    widget.history,
    title: widget.title,
    look: widget.look.copyWith(
      layers: LayerView.everything,
      highlighted: const {},
      showParts: true,
      showOrnaments: true,
      // Nobody can correct what isn't there.
      done: widget.look.done == DoneStyle.hidden ? DoneStyle.faded : null,
    ),
  );
  late final _editor = ChartEditor(_session);
  late final _position = ViewPosition(
    vsync: this,
    chartSize: Size(
      _session.chart.width.toDouble(),
      _session.chart.height.toDouble(),
    ),
  )..startAt(widget.center, widget.scale);
  final _pulse = ValueNotifier<(Offset, double)?>(null);
  final _chartFocus = FocusNode();

  late MarkHistory _saved = widget.history;
  Timer? _saving;
  bool _isLeaving = false;

  /// Large enough to hit a corner of a square.
  static const _closeScale = 34.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _session.addListener(_saveSoon);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position.withoutAnimations = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The app may be stopped from here on.
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _save();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saving?.cancel();
    _editor.dispose();
    _session.dispose();
    _position.dispose();
    _pulse.dispose();
    _chartFocus.dispose();
    super.dispose();
  }

  void _saveSoon() {
    if (identical(_session.history, _saved)) return;
    _saving?.cancel();
    _saving = Timer(const Duration(seconds: 2), _save);
  }

  Future<void> _save() async {
    _saving?.cancel();
    if (identical(_session.history, _saved)) return;
    _saved = _session.history;
    // If it fails, the screen with the chart says so, and it's tried again.
    await widget.onSave?.call(_saved);
  }

  Future<void> _leave() async {
    if (_isLeaving) return;
    setState(() => _isLeaving = true);
    await _save();
    if (!mounted) return;
    Navigator.pop(
      context,
      EditResult(_session.history, _position.center, _position.chosenScale),
    );
  }

  void _say(String text) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _onTap(Offset point, {required bool isPrecise}) async {
    _chartFocus.requestFocus();
    if (_isLeaving) return;
    final texts = AppLocalizations.of(context);
    final scale = _position.scale;
    final needed = _editor.tool.isExact ? 24.0 : 14.0;
    if (scale < (isPrecise ? needed / 2 : needed)) {
      _position.animateTo(point, _closeScale);
      return _say(texts.cameCloser);
    }
    if (_editor.tool != EditTool.erase) {
      if (_editor.currentColor == null) await _chooseColor();
      if (_editor.place(point)) unawaited(HapticFeedback.selectionClick());
      return;
    }
    final meant = _session.meantBy(point, scale: scale, isPrecise: isPrecise);
    if (meant.isEmpty) return;
    var number = meant.first;
    if (meant.length > 1) {
      final chart = _session.chart;
      final chosen = await showDialog<(int, Offset)>(
        context: context,
        builder: (_) => SquarePicker(
          session: _session,
          cell: point.dy.floor() * chart.width + point.dx.floor(),
          stitches: meant,
        ),
      );
      if (chosen == null || !mounted) return;
      number = chosen.$1;
    }
    _editor.erase(number);
    unawaited(HapticFeedback.selectionClick());
  }

  /// Takes the colour of a stitch.
  void _onHold(Offset point) {
    final number = _session.chart.stitchAt(
      point.dx,
      point.dy,
      kinds: StitchKind.values.toSet(),
    );
    if (number == null) return;
    _editor.chooseColor(_session.chart.colorOf(number));
    HapticFeedback.selectionClick();
  }

  Future<void> _chooseColor() async {
    final texts = AppLocalizations.of(context);
    final palette = _session.chart.palette;
    final own = [
      for (final (i, color) in palette.indexed)
        ThreadChoice(
          color.threads,
          color.color,
          title: color.title(texts, i + 1),
          symbol: _session.drawing.symbols[i],
        ),
    ];
    final choice = await chooseThread(
      context,
      title: texts.chooseThread,
      listed: own,
      listedTitle: texts.inThisChart,
    );
    if (choice == null) return;
    final number = own.indexOf(choice);
    if (number >= 0) {
      _editor.chooseColor(number + 1);
    } else {
      _editor.chooseThread(
        choice.threads.single,
        // Nobody knows how a thread looks that isn't in the lists.
        choice.color ?? 0x808080,
      );
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final keyboard = HardwareKeyboard.instance;
    final key = event.logicalKey;
    if (keyboard.isControlPressed || keyboard.isMetaPressed) {
      if (key == LogicalKeyboardKey.keyZ) {
        keyboard.isShiftPressed ? _editor.redo() : _editor.undo();
      } else if (key == LogicalKeyboardKey.keyY) {
        _editor.redo();
      } else {
        return KeyEventResult.ignored;
      }
      return KeyEventResult.handled;
    }
    if (keyboard.isAltPressed) return KeyEventResult.ignored;
    switch (event.character) {
      case '+' || '=':
        _position.zoom(1.5);
      case '-':
        _position.zoom(1 / 1.5);
      case '0':
        _position.fit();
      case final String digit
          when '12345678'.contains(digit) && digit.isNotEmpty:
        _editor.tool = EditTool.values[int.parse(digit) - 1];
      default:
        if (key != LogicalKeyboardKey.escape || _editor.lineStart == null) {
          return KeyEventResult.ignored;
        }
        _editor.lineStart = null;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Focus(
        canRequestFocus: false,
        onKeyEvent: _onKey,
        child: Scaffold(
          appBar: AppBar(
            title: Text(texts.correctChart),
            bottom: _isLeaving
                ? const PreferredSize(
                    preferredSize: Size.fromHeight(4),
                    child: LinearProgressIndicator(),
                  )
                : null,
          ),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                Expanded(
                  child: Focus(
                    focusNode: _chartFocus,
                    autofocus: true,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ChartView(
                          session: _session,
                          position: _position,
                          pulse: _pulse,
                          label: texts.chartLabel(
                            _session.chart.width,
                            _session.chart.height,
                          ),
                          onTap: _onTap,
                          onHold: _onHold,
                        ),
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: ZoomButtons(_position, isFlat: true),
                        ),
                      ],
                    ),
                  ),
                ),
                ListenableBuilder(
                  listenable: _editor,
                  builder: (context, _) => _tools(texts),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tools(AppLocalizations texts) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
          child: Column(
            spacing: 4,
            children: [
              // Room for two lines, so that the chart doesn't move with every
              // tool.
              ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.textScalerOf(context).scale(34),
                ),
                child: Center(
                  heightFactor: 1,
                  child: Text(
                    _hint(texts),
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              Row(
                children: [
                  for (final tool in EditTool.values)
                    Expanded(
                      child: Semantics(
                        selected: tool == _editor.tool,
                        inMutuallyExclusiveGroup: true,
                        child: IconButton(
                          tooltip: _name(texts, tool),
                          padding: EdgeInsets.zero,
                          style: tool == _editor.tool
                              ? IconButton.styleFrom(
                                  backgroundColor: colors.primary,
                                  foregroundColor: colors.onPrimary,
                                )
                              : null,
                          icon: _EditIcon(tool),
                          onPressed: () => _editor.tool = tool,
                        ),
                      ),
                    ),
                ],
              ),
              Row(
                children: [
                  Expanded(child: _colorButton(texts)),
                  IconButton(
                    tooltip: texts.undo,
                    icon: const Icon(Icons.undo),
                    onPressed: _editor.canUndo ? _editor.undo : null,
                  ),
                  IconButton(
                    tooltip: texts.redo,
                    icon: const Icon(Icons.redo),
                    onPressed: _editor.canRedo ? _editor.redo : null,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _colorButton(AppLocalizations texts) {
    final color = _editor.currentColor, number = _editor.color;
    return OutlinedButton(
      onPressed: _chooseColor,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        alignment: AlignmentDirectional.centerStart,
      ),
      child: Row(
        spacing: 10,
        children: [
          if (color != null)
            SymbolBox(
              symbol: number == null
                  ? Path()
                  : _session.drawing.symbols[number - 1],
              color: color.color,
              size: 28,
            ),
          Expanded(
            child: Text(
              color == null
                  ? texts.chooseThread
                  : [
                      color.title(texts, number ?? 0),
                      if (color.names.isNotEmpty) color.names,
                    ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Icon(Icons.arrow_drop_down),
        ],
      ),
    );
  }

  static String _name(AppLocalizations texts, EditTool tool) => switch (tool) {
    EditTool.cross => texts.stitchFull,
    EditTool.threeQuarter => texts.stitchThreeQuarter,
    EditTool.half => texts.stitchHalf,
    EditTool.quarter => texts.stitchQuarter,
    EditTool.line => texts.stitchBack,
    EditTool.knot => texts.stitchKnot,
    EditTool.bead => texts.stitchBead,
    EditTool.erase => texts.removeStitch,
  };

  String _hint(AppLocalizations texts) => switch (_editor.tool) {
    EditTool.cross => texts.hintCross,
    EditTool.threeQuarter || EditTool.quarter => texts.hintCorner,
    EditTool.half => texts.hintHalf,
    EditTool.line =>
      _editor.lineStart == null ? texts.hintLineStart : texts.hintLineEnd,
    EditTool.knot || EditTool.bead => texts.hintKnot,
    EditTool.erase => texts.hintErase,
  };
}

/// The stitch itself, as it goes over the fabric.
class _EditIcon extends StatelessWidget {
  const _EditIcon(this.tool);

  final EditTool tool;

  @override
  Widget build(BuildContext context) => tool == EditTool.erase
      ? const Icon(Icons.backspace_outlined)
      : Builder(
          // The button gives its colour to the icon.
          builder: (context) => CustomPaint(
            size: const Size.square(24),
            painter: _EditIconPainter(
              tool,
              IconTheme.of(context).color ??
                  Theme.of(context).colorScheme.onSurface,
            ),
          ),
        );
}

class _EditIconPainter extends CustomPainter {
  _EditIconPainter(this.tool, this.color);

  final EditTool tool;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const topLeft = Offset(5.5, 5.5), topRight = Offset(18.5, 5.5);
    const bottomLeft = Offset(5.5, 18.5), bottomRight = Offset(18.5, 18.5);
    const middle = Offset(12, 12);
    final frame = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = color.withValues(alpha: 0.5);
    final stitch = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.6
      ..color = color;
    if (tool != EditTool.line &&
        tool != EditTool.knot &&
        tool != EditTool.bead) {
      canvas.drawRect(const Rect.fromLTRB(2.5, 2.5, 21.5, 21.5), frame);
    }
    switch (tool) {
      case EditTool.cross:
        canvas
          ..drawLine(topLeft, bottomRight, stitch)
          ..drawLine(topRight, bottomLeft, stitch);
      case EditTool.threeQuarter:
        canvas
          ..drawLine(topRight, bottomLeft, stitch)
          ..drawLine(bottomRight, middle, stitch);
      case EditTool.half:
        canvas.drawLine(topRight, bottomLeft, stitch);
      case EditTool.quarter:
        canvas.drawLine(bottomRight, middle, stitch);
      case EditTool.line:
        final path = Path()
          ..addPolygon(const [
            Offset(3, 19), Offset(9, 7), Offset(15, 15), Offset(21, 5), //
          ], false);
        canvas.drawPath(path, stitch);
      case EditTool.knot:
        canvas.drawCircle(middle, 5, Paint()..color = color);
      case EditTool.bead:
        canvas.drawCircle(middle, 6, stitch..strokeWidth = 4);
      case EditTool.erase:
        break;
    }
  }

  @override
  bool shouldRepaint(_EditIconPainter old) =>
      old.tool != tool || old.color != color;
}
