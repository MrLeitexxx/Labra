import 'dart:async';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart' show ProjectDetails;
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../chart/chart_drawing.dart';
import '../chart/chart_look.dart';
import '../chart/chart_session.dart';
import '../chart/chart_view.dart';
import '../chart/overview_map.dart';
import '../chart/tool.dart';
import '../chart/view_position.dart';
import '../keep_awake.dart';
import '../l10n/app_localizations.dart';
import '../percent.dart';
import '../saving/project_store.dart';
import '../saving/settings.dart';
import '../widgets/go_to_dialog.dart';
import '../widgets/highlight_bar.dart';
import '../widgets/layer_icon.dart';
import '../widgets/look_settings.dart';
import '../widgets/places_list.dart';
import '../widgets/selection_bar.dart';
import '../widgets/square_card.dart';
import '../widgets/square_picker.dart';
import '../widgets/thread_card.dart';
import '../widgets/thread_list.dart';
import '../widgets/tool_bar.dart';
import '../widgets/zoom_buttons.dart';
import 'edit_screen.dart';
import 'help_screen.dart';
import 'needs_screen.dart';
import 'progress_screen.dart';

/// An open chart, with everything to find the way in it and to mark stitches.
class ChartScreen extends StatefulWidget {
  const ChartScreen({
    super.key,
    required this.session,
    this.project,
    this.settings,
  });

  final ChartSession session;

  /// Where to save what the user is looking at. The marks go there by
  /// themselves, see [ChartSession.record].
  final SavedProject? project;
  final Settings? settings;

  @override
  State<ChartScreen> createState() => _ChartScreenState();
}

class _ChartScreenState extends State<ChartScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final _position = ViewPosition(
    vsync: this,
    chartSize: Size(
      _session.chart.width.toDouble(),
      _session.chart.height.toDouble(),
    ),
  );
  final _pulse = ValueNotifier<(Offset, double)?>(null);
  late final _pulseMotion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  Offset _pulseAt = Offset.zero;
  Timer? _pulseEnd;
  final _chartFocus = FocusNode();

  // What floats over the chart.
  final _bodyKey = GlobalKey();
  final _chartKey = GlobalKey(), _mapKey = GlobalKey();
  final _cardsKey = GlobalKey(), _zoomKey = GlobalKey();

  late ChartLook _savedLook;
  late bool _isFailing = widget.project?.isFailing ?? false;

  ChartSession get _session => widget.session;

  /// Large enough to see one stitch and its symbol.
  static const _closeScale = 26.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pulseMotion.addListener(
      () => _pulse.value = (_pulseAt, _pulseMotion.value),
    );
    keepAwake(true);
    _savedLook = _session.look;
    if (widget.project?.view
        case {'x': final num x, 'y': final num y, 'scale': final num? scale}
        when x.isFinite && y.isFinite && (scale == null || scale > 0)) {
      _position.startAt(Offset(x.toDouble(), y.toDouble()), scale?.toDouble());
    }
    widget.project?.onTrouble = (isFailing) {
      if (mounted) setState(() => _isFailing = isFailing);
    };
    _position.addListener(_saveView);
    _session.addListener(_saveView);
    _session.addListener(_saveTaste);
  }

  /// So that the user comes back to the same place, also after the app was
  /// closed.
  void _saveView() => widget.project?.saveView({
    'x': _position.center.dx,
    'y': _position.center.dy,
    'scale': _position.chosenScale,
    'tool': _session.tool.name,
    'layers': _session.look.layers.name,
    'highlighted': [..._session.look.highlighted],
    'showParts': _session.look.showParts,
    'showOrnaments': _session.look.showOrnaments,
  });

  void _saveTaste() {
    widget.settings?.set('locked', _session.isLocked);
    if (identical(_savedLook, _session.look)) return;
    _savedLook = _session.look;
    widget.settings?.set('look', _savedLook.taste);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The app may be stopped from here on.
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      widget.project?.saveNow();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position.withoutAnimations = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    keepAwake(false);
    _session.removeListener(_saveView);
    _session.removeListener(_saveTaste);
    widget.project?.onTrouble = null;
    _pulseEnd?.cancel();
    _pulseMotion.dispose();
    _pulse.dispose();
    _position.dispose();
    _chartFocus.dispose();
    super.dispose();
  }

  // Finding the way ----------------------------------------------------------

  /// Goes to the nearest highlighted stitch that isn't on screen yet.
  void _next() {
    final finder = _session.finder;
    if (finder == null || _session.highlightedCount == 0) return;
    final center = _position.center;
    // From far away, stitches on screen can't be told apart yet.
    final isClose = _position.scale >= ChartDrawing.readableScale;
    final number = finder.next(
      (x: center.dx, y: center.dy),
      visible: isClose ? ChartSession.areaOf(_position.visible) : null,
      covered: _covered(),
    );
    if (number == null) return _say(AppLocalizations.of(context).allOnScreen);
    _goToStitch(number);
  }

  void _goToStitch(int number) {
    final (:x, :y) = _session.chart.middleOf(number);
    _show(Offset(x, y));
  }

  void _say(String text, {String? action, VoidCallback? onAction}) =>
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(text),
            // Otherwise it would stay until the user closes it.
            persist: false,
            action: action == null
                ? null
                : SnackBarAction(label: action, onPressed: onAction!),
          ),
        );

  /// The parts of the chart that are behind cards and buttons.
  List<Area> _covered() {
    final chart = _chartKey.currentContext?.findRenderObject() as RenderBox?;
    if (chart == null) return const [];
    return [
      for (final key in [_mapKey, _cardsKey, _zoomKey])
        if (key.currentContext?.findRenderObject() case final RenderBox box
            when box.hasSize && !box.size.isEmpty)
          if (box.localToGlobal(Offset.zero, ancestor: chart) case final at)
            ChartSession.areaOf(
              Rect.fromPoints(
                _position.toChart(at),
                _position.toChart(at + box.size.bottomRight(Offset.zero)),
              ),
            ),
    ];
  }

  /// Goes to a place in the chart, and draws attention to it.
  void _show(Offset point, {bool comesCloser = true}) {
    _position.animateTo(
      point,
      _position.scale >= ChartDrawing.readableScale || !comesCloser
          ? _position.scale
          : _closeScale,
    );
    _pulseEnd?.cancel();
    _pulseAt = point;
    if (_position.withoutAnimations) {
      _pulse.value = (point, 0.3);
    } else {
      _pulseMotion.repeat();
    }
    _pulseEnd = Timer(const Duration(milliseconds: 2700), () {
      _pulseMotion.stop();
      _pulse.value = null;
    });
  }

  Future<void> _goTo() async {
    final center = _position.center;
    final chart = _session.chart;
    final square = await showDialog<(int, int)>(
      context: context,
      builder: (_) => GoToDialog(
        chart: chart,
        start:
            _session.selected ??
            (
              center.dx.floor().clamp(0, chart.width - 1),
              center.dy.floor().clamp(0, chart.height - 1),
            ),
      ),
    );
    if (square == null || !mounted) return;
    _session.selected = square;
    _show(Offset(square.$1 + 0.5, square.$2 + 0.5));
  }

  // Marking ------------------------------------------------------------------

  Future<void> _onTap(Offset point, {required bool isPrecise}) async {
    _chartFocus.requestFocus();
    final chart = _session.chart, tool = _session.tool;
    if (tool == Tool.move) {
      final square = (point.dx.floor(), point.dy.floor());
      _session.selected = _session.selected == square ? null : square;
      return;
    }
    if (tool == Tool.area) return _session.selectBlock(point);
    final texts = AppLocalizations.of(context);
    final scale = _position.scale;
    final cell = point.dy.floor() * chart.width + point.dx.floor();
    final meant = _session.meantBy(point, scale: scale, isPrecise: isPrecise);
    if (meant.isEmpty) {
      _session.selection = null;
      if (tool == Tool.park && !_session.look.layers.hasCrosses ||
          tool == Tool.park && chart.stitchesIn(cell).isEmpty) {
        _say(texts.onlyCrosses);
      } else if (_session.drawing.look.isHighlighting &&
          _session.look.layers.hasCrosses &&
          chart.stitchesIn(cell).isNotEmpty) {
        _say(
          texts.onlyHighlighted,
          action: texts.stopHighlighting,
          onAction: _session.clearHighlight,
        );
      }
      return;
    }
    if (tool == Tool.park) {
      // No thread waits for a stitch that is done.
      meant.removeWhere(_session.marks.isDone);
      if (meant.isEmpty) return _say(texts.alreadyDone);
    }
    var number = meant.first, at = point;
    // A corner is much smaller than a square.
    final isTooSmall = tool == Tool.park && scale < (isPrecise ? 16 : 36);
    if (meant.length > 1 || isTooSmall) {
      final chosen = await showDialog<(int, Offset)>(
        context: context,
        builder: (_) =>
            SquarePicker(session: _session, cell: cell, stitches: meant),
      );
      if (chosen == null || !mounted) return;
      (number, at) = chosen;
    }
    _showResult(_session.tap(number, at));
  }

  void _toggle(int number) => _showResult(_session.toggleDone(number));

  void _showResult(TapResult result) {
    final texts = AppLocalizations.of(context);
    switch (result) {
      case TapResult.changed:
        unawaited(HapticFeedback.selectionClick());
      case TapResult.nothing:
        break;
      case TapResult.locked:
        _say(
          texts.doneLocked,
          action: texts.allowChanges,
          onAction: () => _session.isLocked = false,
        );
      case TapResult.alreadyDone:
        _say(texts.alreadyDone);
      case TapResult.onlyCrosses:
        _say(texts.onlyCrosses);
    }
  }

  /// Chooses the square beside the chosen one, for those who use a keyboard.
  void _moveSelected(int columns, int rows) {
    final chart = _session.chart, center = _position.center;
    final (x, y) = switch (_session.selected) {
      (final x, final y) => (x + columns, y + rows),
      null => (center.dx.floor(), center.dy.floor()),
    };
    final square = (x.clamp(0, chart.width - 1), y.clamp(0, chart.height - 1));
    _session.selected = square;
    final at = Offset(square.$1 + 0.5, square.$2 + 0.5);
    final isClose = _position.scale >= ChartDrawing.readableScale;
    final area = ChartSession.areaOf(Rect.fromCircle(center: at, radius: 1));
    final isHidden = _covered().any(
      (card) =>
          card.left < area.right &&
          card.right > area.left &&
          card.top < area.bottom &&
          card.bottom > area.top,
    );
    if (!isClose || isHidden || !_position.visible.deflate(1).contains(at)) {
      _position.animateTo(at, isClose ? _position.scale : _closeScale);
    }
  }

  /// Does what the tool is for with the chosen square, or with all stitches
  /// that are chosen.
  Future<void> _useSelected() async {
    if (_session.selection != null) {
      _session.markSelection(Mark.done);
      return;
    }
    final square = _session.selected;
    if (square == null) return;
    final texts = AppLocalizations.of(context);
    final kinds = _session.look.kinds;
    final stitches = [
      for (final number in _session.selectedStitches)
        if (kinds.contains(_session.chart.kindOf(number))) number,
    ];
    if (stitches.isEmpty) return _say(texts.nothingChosen);
    var number = stitches.first;
    var at = Offset(square.$1 + 0.5, square.$2 + 0.5);
    if (stitches.length > 1 || _session.tool == Tool.park) {
      final chosen = await showDialog<(int, Offset)>(
        context: context,
        builder: (_) => SquarePicker(
          session: _session,
          cell: square.$2 * _session.chart.width + square.$1,
          stitches: stitches,
        ),
      );
      if (chosen == null || !mounted) return;
      (number, at) = chosen;
    }
    switch (_session.tool) {
      case Tool.move || Tool.area:
        _toggle(number);
      case Tool.mark || Tool.connected || Tool.park || Tool.mistake:
        _showResult(_session.tap(number, at));
    }
  }

  void _highlightSelected() {
    final stitch = _session.selectedStitches.firstOrNull;
    if (stitch != null) {
      _session.toggleHighlight(_session.chart.colorOf(stitch));
    } else if (_session.look.isHighlighting) {
      _session.clearHighlight();
    }
  }

  void _onHold(Offset point) {
    _chartFocus.requestFocus();
    if (_session.highlightAt(point, scale: _position.scale)) {
      HapticFeedback.selectionClick();
    }
  }

  void _undo() => _showChange(_session.undo());
  void _redo() => _showChange(_session.redo());

  /// Goes to what changed, if the user can't see any of it.
  void _showChange(MarkChange? change) {
    if (change == null || change.numbers.isEmpty) return;
    final visible = _position.visible, center = _position.center;
    Offset? nearest;
    var least = double.infinity;
    for (final number in change.numbers) {
      final (:x, :y) = _session.chart.middleOf(number);
      final place = Offset(x, y);
      if (visible.contains(place)) return;
      final distance = (place - center).distanceSquared;
      if (distance < least) (nearest, least) = (place, distance);
    }
    _show(nearest!, comesCloser: false);
  }

  Future<void> _markAll(Mark mark) async {
    final texts = AppLocalizations.of(context);
    final numbers = [
      for (final number in _session.highlightedStitches)
        if (_session.marks[number] != mark &&
            (mark == Mark.done || _session.marks.isDone(number)))
          number,
    ];
    if (numbers.isEmpty) return _say(texts.nothingToMark);
    if (mark != Mark.done && _session.isLocked) return _say(texts.doneLocked);
    final count = numbers.length;
    final countText = NumberFormat.decimalPattern(texts.localeName)
        .format(count);
    final color = _session.highlightedColor!;
    final thread = _session.chart.palette[color - 1].title(texts, color);
    final isSure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(
          mark == Mark.done
              ? texts.markAllDoneQuestion(count, countText, thread)
              : texts.markAllLeftQuestion(count, countText, thread),
        ),
        content: Text(texts.markAllText),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(texts.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(mark == Mark.done ? texts.markDone : texts.markLeft),
          ),
        ],
      ),
    );
    if (isSure == true && mounted) _session.markAll(numbers, mark);
  }

  /// A correction can add the first bead.
  List<LayerView> get _views => LayerView.of(_session.chart);

  void _setLayers(LayerView layers) =>
      _session.look = _session.look.copyWith(layers: layers);

  // The project --------------------------------------------------------------

  void _showProgress() => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => ProgressScreen(session: _session, details: _details),
    ),
  );

  ProjectDetails get _details =>
      widget.project?.details ?? const ProjectDetails();

  void _showNeeds() => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => NeedsScreen(
        session: _session,
        details: _details,
        onChange: (details) => widget.project?.details = details,
      ),
    ),
  );

  void _showThread(int number) => showDialog<void>(
    context: context,
    builder: (_) => ThreadCard(
      session: _session,
      number: number,
      details: _details,
      onChange: _changeChart,
    ),
  );

  void _showHelp() => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => const HelpScreen()),
  );

  void _changeChart(MarkHistory history) {
    _session.replaceChart(history);
    widget.project?.changeChart(history);
  }

  Future<void> _correct() async {
    _session.endDrag();
    final result = await Navigator.push(
      context,
      MaterialPageRoute<EditResult>(
        builder: (_) => EditScreen(
          history: _session.history,
          title: _session.title,
          look: _session.look,
          center: _position.center,
          scale: _position.chosenScale,
          onSave: widget.project?.changeChart,
        ),
      ),
    );
    if (result == null || !mounted) return;
    _session.replaceChart(result.history);
    _position.animateTo(result.center, result.scale);
  }

  // Keyboard -----------------------------------------------------------------

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final keyboard = HardwareKeyboard.instance;
    // Someone who types a name in the search field doesn't mean these.
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused?.widget is EditableText ||
        focused?.findAncestorWidgetOfExactType<EditableText>() != null) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (keyboard.isControlPressed || keyboard.isMetaPressed) {
      if (keyboard.isAltPressed) return KeyEventResult.ignored;
      if (key == LogicalKeyboardKey.keyZ) {
        keyboard.isShiftPressed ? _redo() : _undo();
      } else if (key == LogicalKeyboardKey.keyY) {
        _redo();
      } else {
        return KeyEventResult.ignored;
      }
      return KeyEventResult.handled;
    }
    if (keyboard.isAltPressed) return KeyEventResult.ignored;
    // Arrows also go from button to button.
    if (_chartFocus.hasPrimaryFocus) {
      final move = switch (key) {
        LogicalKeyboardKey.arrowLeft => (-1, 0),
        LogicalKeyboardKey.arrowRight => (1, 0),
        LogicalKeyboardKey.arrowUp => (0, -1),
        LogicalKeyboardKey.arrowDown => (0, 1),
        _ => null,
      };
      if (move case (final x, final y)) {
        if (keyboard.isShiftPressed) {
          _moveSelected(x, y);
        } else {
          _position.panBy(Offset(-80.0 * x, -80.0 * y));
        }
        return KeyEventResult.handled;
      }
      // On a button, it presses that.
      if (key == LogicalKeyboardKey.space) {
        if (event is KeyDownEvent) _useSelected();
        return KeyEventResult.handled;
      }
    }
    if (key == LogicalKeyboardKey.f1) {
      if (event is KeyDownEvent) _showHelp();
      return KeyEventResult.handled;
    }
    // Holding a key down should only move or zoom on and on.
    if (event is KeyRepeatEvent &&
        !const {'+', '=', '-', 'n'}.contains(event.character?.toLowerCase())) {
      return KeyEventResult.ignored;
    }
    // By character, since these are elsewhere on other keyboards.
    switch (event.character?.toLowerCase()) {
      case '+' || '=':
        _position.zoom(1.5);
      case '-':
        _position.zoom(1 / 1.5);
      case '0':
        _position.fit();
      case 'n':
        _next();
      case 'g':
        _goTo();
      case 'm':
        _session.tool = _session.tool == Tool.move ? Tool.mark : Tool.move;
      case 'r':
        _session.tool = Tool.area;
      case 'c':
        _session.tool = Tool.connected;
      case 'p':
        _session.tool = Tool.park;
      case 'x':
        _session.tool = Tool.mistake;
      case 'l':
        _session.isLocked = !_session.isLocked;
      case 'h':
        _highlightSelected();
      case 't':
        // It may be beside the chart already.
        if (!_hasList) _openThreads();
      case 'b':
        _openPlaces();
      case 'v':
        _openLook();
      case final String digit
          when digit.isNotEmpty &&
              '123456'.contains(digit) &&
              int.parse(digit) <= _views.length:
        _setLayers(_views[int.parse(digit) - 1]);
      default:
        if (key != LogicalKeyboardKey.escape) return KeyEventResult.ignored;
        if (_session.selection != null) {
          _session.selection = null;
        } else if (_session.selected != null) {
          _session.selected = null;
        } else if (_session.look.isHighlighting) {
          _session.clearHighlight();
        } else {
          return KeyEventResult.ignored;
        }
    }
    return KeyEventResult.handled;
  }

  // Panels -------------------------------------------------------------------

  /// Shows [child] beside the chart, or below it on a phone, so that the
  /// chart stays in view.
  Future<void> _openPanel(String title, Widget child) {
    final content = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              Builder(
                builder: (context) => IconButton(
                  tooltip: AppLocalizations.of(context).close,
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ),
        Expanded(child: child),
      ],
    );
    if (MediaQuery.sizeOf(context).width < 600) {
      return showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        barrierColor: Colors.transparent,
        elevation: 8,
        // Leaves room for the keyboard.
        builder: (context) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.6,
            ),
            child: content,
          ),
        ),
      );
    }
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 200),
      transitionBuilder: (context, animation, _, child) => SlideTransition(
        position: Tween(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).chain(CurveTween(curve: Curves.easeOut)).animate(animation),
        child: child,
      ),
      pageBuilder: (context, _, _) => Align(
        alignment: AlignmentDirectional.centerEnd,
        child: SizedBox(
          width: 340,
          height: double.infinity,
          child: Material(
            elevation: 8,
            color: Theme.of(context).colorScheme.surface,
            child: SafeArea(left: false, child: content),
          ),
        ),
      ),
    );
  }

  void _openThreads() => _openPanel(
    AppLocalizations.of(context).threads,
    ThreadList(
      session: _session,
      settings: widget.settings,
      onChosen: () => Navigator.pop(context),
      onDetails: _showThread,
    ),
  );

  void _openPlaces() => _openPanel(
    AppLocalizations.of(context).places,
    PlacesList(
      session: _session,
      onGo: (number) {
        Navigator.pop(context);
        _goToStitch(number);
      },
    ),
  );

  void _openLook() => _openPanel(
    AppLocalizations.of(context).view,
    LookSettings(session: _session, onChange: _changeChart),
  );

  // Layout -------------------------------------------------------------------

  /// Whether the thread list is always there, beside the chart.
  bool get _hasList {
    final size = MediaQuery.sizeOf(context);
    return size.width >= 840 && size.height >= 480;
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final size = MediaQuery.sizeOf(context);
    final hasList = _hasList;
    final isWide = size.width >= 600;
    final threads = IconButton(
      tooltip: texts.threads,
      icon: const Icon(Icons.format_list_bulleted),
      onPressed: _openThreads,
    );
    final layers = ListenableBuilder(
      listenable: _session,
      builder: (context, _) => LayerSelector(
        views: _views,
        selected: _session.look.layers,
        onSelected: _setLayers,
        // Charts with beads have more views. On a phone, two other buttons are
        // beside them.
        buttonWidth: isWide
            ? (size.width < 720 && _views.length > 4 ? 40 : 48)
            : ((size.width - 8 - 2 * 48) / _views.length).clamp(32, 48),
      ),
    );
    final look = IconButton(
      tooltip: texts.view,
      icon: const Icon(Icons.tune),
      onPressed: _openLook,
    );
    final places = ListenableBuilder(
      listenable: _session,
      builder: (context, _) {
        final marks = _session.marks;
        final count = marks.parked.length + marks.mistakes.length;
        return IconButton(
          tooltip: texts.places,
          icon: Badge.count(
            count: count,
            isLabelVisible: count > 0,
            child: const Icon(Icons.bookmarks_outlined),
          ),
          onPressed: _openPlaces,
        );
      },
    );
    Widget tools(Axis direction, {required bool isCompact}) => ToolBar(
      session: _session,
      onUndo: _undo,
      onRedo: _redo,
      direction: direction,
      isCompact: isCompact,
    );
    final toolColumn = LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: tools(Axis.vertical, isCompact: constraints.maxHeight < 450),
      ),
    );
    return Focus(
      canRequestFocus: false,
      onKeyEvent: _onKey,
      child: Scaffold(
        appBar: AppBar(
          title: _Title(_session, onTap: _showProgress),
          actions: [
            if (isWide) ...[layers, const SizedBox(width: 16)],
            places,
            IconButton(
              tooltip: texts.goTo,
              icon: const Icon(Icons.pin_drop_outlined),
              onPressed: _goTo,
            ),
            if (isWide && !hasList) threads,
            if (isWide) look,
            PopupMenuButton<VoidCallback>(
              tooltip: texts.moreForProject,
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                for (final (icon, name, action) in [
                  (Icons.insights, texts.progressTitle, _showProgress),
                  (Icons.shopping_basket_outlined, texts.whatToBuy, _showNeeds),
                  (Icons.edit_outlined, texts.correctChart, _correct),
                  (Icons.help_outline, texts.help, _showHelp),
                ])
                  PopupMenuItem(
                    value: action,
                    child: Row(
                      spacing: 16,
                      children: [
                        Icon(icon),
                        Expanded(child: Text(name)),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
        bottomNavigationBar: isWide
            ? null
            : Material(
                color: Theme.of(context).colorScheme.surface,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        tools(Axis.horizontal, isCompact: true),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [threads, layers, look],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        body: SafeArea(
          top: false,
          bottom: isWide,
          child: Column(
            children: [
              if (_isFailing)
                MaterialBanner(
                  leading: const Icon(Icons.warning_amber),
                  content: Text(texts.notSaved),
                  actions: [
                    TextButton(
                      onPressed: () => widget.project?.retry(),
                      child: Text(texts.tryAgain),
                    ),
                  ],
                ),
              Expanded(
                child: Row(
                  children: [
                    if (hasList)
                      SizedBox(
                        width: 320,
                        child: ThreadList(
                          session: _session,
                          settings: widget.settings,
                          onChosen: _chartFocus.requestFocus,
                          onDetails: _showThread,
                        ),
                      ),
                    Expanded(
                      child: ListenableBuilder(
                        listenable: _session,
                        // Changing sides shouldn't make a new chart.
                        child: KeyedSubtree(
                          key: _bodyKey,
                          child: _chart(texts),
                        ),
                        builder: (context, chart) {
                          final all = [
                            if (isWide) toolColumn,
                            Expanded(child: chart!),
                          ];
                          return Row(
                            children: _session.look.buttonsOnLeft
                                ? all
                                : [...all.reversed],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chart(AppLocalizations texts) => Focus(
    focusNode: _chartFocus,
    autofocus: true,
    child: Stack(
      fit: StackFit.expand,
      children: [
        ChartView(
          session: _session,
          position: _position,
          pulse: _pulse,
          label: texts.chartLabel(_session.chart.width, _session.chart.height),
          onTap: _onTap,
          onHold: _onHold,
        ),
        Positioned.fill(
          left: ChartView.rulerSize.width,
          top: ChartView.rulerSize.height,
          child: KeyedSubtree(key: _chartKey, child: _overlays()),
        ),
      ],
    ),
  );

  /// What floats over the chart.
  Widget _overlays() => LayoutBuilder(
    builder: (context, constraints) => ListenableBuilder(
      listenable: _session,
      builder: (context, _) {
        final size = constraints.biggest;
        final isWide = size.width >= 520;
        // A phone on its side, or a very small one.
        final isFlat = size.height < 400;
        final isLeft = _session.look.buttonsOnLeft;
        final cards = SingleChildScrollView(
          child: Column(
            key: _cardsKey,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              if (_session.draft case final draft?)
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      '${draft.width.toInt()} × ${draft.height.toInt()}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                )
              else if (_session.selection != null)
                SelectionBar(session: _session)
              else ...[
                if (_session.selected != null)
                  SquareCard(session: _session, onToggle: _toggle),
                if (_session.look.isHighlighting)
                  HighlightBar(
                    session: _session,
                    onNext: _next,
                    onMarkAll: _markAll,
                    isFlat: isWide && isFlat,
                  ),
              ],
            ],
          ),
        );
        final zoom = ZoomButtons(_position, key: _zoomKey, isFlat: isFlat);
        final hasCards =
            _session.draft != null ||
            _session.selection != null ||
            _session.selected != null ||
            _session.look.isHighlighting;
        return Padding(
          padding: const EdgeInsets.all(8),
          child: Stack(
            children: [
              if (_session.look.showMap)
                Align(
                  alignment: isLeft ? Alignment.topLeft : Alignment.topRight,
                  child: _Map(
                    key: _mapKey,
                    session: _session,
                    position: _position,
                    largest: (size.shortestSide / 3).clamp(60, 160),
                  ),
                ),
              Align(
                alignment: Alignment.bottomCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: size.height * 0.75),
                  child: isWide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          textDirection: isLeft
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          children: [
                            Flexible(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 400,
                                ),
                                child: cards,
                              ),
                            ),
                            zoom,
                          ],
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 8,
                          children: [
                            // Two fingers zoom too, and the cards need the
                            // room.
                            if (!isFlat || !hasCards)
                              Align(
                                alignment: isLeft
                                    ? Alignment.centerLeft
                                    : Alignment.centerRight,
                                child: zoom,
                              ),
                            Flexible(child: cards),
                          ],
                        ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

/// The name of the project, and how far it is.
class _Title extends StatelessWidget {
  const _Title(this.session, {required this.onTap});

  final ChartSession session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final styles = Theme.of(context).textTheme;
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          session.title,
          style: styles.titleMedium,
          overflow: TextOverflow.ellipsis,
        ),
        ListenableBuilder(
          listenable: session,
          builder: (context, _) {
            final (done, all) = session.progress;
            return Text(
              texts.progress(
                percentOf(texts.localeName, done, all),
                NumberFormat.decimalPattern(texts.localeName)
                    .format(all - done),
              ),
              style: styles.bodySmall,
              overflow: TextOverflow.ellipsis,
            );
          },
        ),
      ],
    );
    return Tooltip(
      message: texts.progressTitle,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: title,
        ),
      ),
    );
  }
}

/// The overview, as long as there is more than what is on screen.
class _Map extends StatelessWidget {
  const _Map({
    super.key,
    required this.session,
    required this.position,
    required this.largest,
  });

  final ChartSession session;
  final ViewPosition position;
  final double largest;

  @override
  Widget build(BuildContext context) {
    final map = OverviewMap(
      session: session,
      position: position,
      largest: largest,
    );
    return ListenableBuilder(
      listenable: position,
      child: map,
      builder: (context, child) =>
          Visibility(visible: !position.showsAll, child: child!),
    );
  }
}
