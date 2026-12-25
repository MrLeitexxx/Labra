import 'dart:async';
import 'dart:math';

import 'package:chart/chart.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../chart/chart_drawing.dart';
import '../chart/chart_look.dart';
import '../chart/chart_session.dart';
import '../chart/chart_view.dart';
import '../chart/overview_map.dart';
import '../chart/view_position.dart';
import '../l10n/app_localizations.dart';
import '../widgets/go_to_dialog.dart';
import '../widgets/highlight_bar.dart';
import '../widgets/layer_icon.dart';
import '../widgets/look_settings.dart';
import '../widgets/square_card.dart';
import '../widgets/thread_list.dart';

/// An open chart, with everything to find the way in it.
class ChartScreen extends StatefulWidget {
  const ChartScreen({super.key, required this.session});

  final ChartSession session;

  @override
  State<ChartScreen> createState() => _ChartScreenState();
}

class _ChartScreenState extends State<ChartScreen>
    with TickerProviderStateMixin {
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
  final _chartKey = GlobalKey(), _mapKey = GlobalKey();
  final _cardsKey = GlobalKey(), _zoomKey = GlobalKey();

  ChartSession get _session => widget.session;

  /// Large enough to see one stitch and its symbol.
  static const _closeScale = 26.0;

  @override
  void initState() {
    super.initState();
    _pulseMotion.addListener(
      () => _pulse.value = (_pulseAt, _pulseMotion.value),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position.withoutAnimations = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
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
    if (number == null) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).allOnScreen)),
        );
      return;
    }
    final (:x, :y) = _session.chart.middleOf(number);
    _show(Offset(x, y));
  }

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

  void _show(Offset point) {
    _position.animateTo(
      point,
      _position.scale >= ChartDrawing.readableScale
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

  void _onTap(Offset point) {
    _chartFocus.requestFocus();
    final square = (point.dx.floor(), point.dy.floor());
    _session.selected = _session.selected == square ? null : square;
  }

  void _onHold(Offset point) {
    _chartFocus.requestFocus();
    // About as far as a finger may be beside a line.
    final reach = max(0.2, 12 / _position.scale);
    final layers = _session.look.layers;
    final hasOnlyLines =
        layers == LayerView.lines || layers == LayerView.linesOverCrosses;
    if (_session.highlightAt(point, reach: hasOnlyLines ? reach : 0.2)) {
      HapticFeedback.selectionClick();
    }
  }

  void _setLayers(LayerView layers) =>
      _session.look = _session.look.copyWith(layers: layers);

  // Keyboard -----------------------------------------------------------------

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed) {
      return KeyEventResult.ignored;
    }
    // Someone who types a name in the search field doesn't mean these.
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused?.widget is EditableText ||
        focused?.findAncestorWidgetOfExactType<EditableText>() != null) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    // Arrows also go from button to button.
    if (_chartFocus.hasPrimaryFocus) {
      const step = 80.0;
      final move = switch (key) {
        LogicalKeyboardKey.arrowLeft => const Offset(step, 0),
        LogicalKeyboardKey.arrowRight => const Offset(-step, 0),
        LogicalKeyboardKey.arrowUp => const Offset(0, step),
        LogicalKeyboardKey.arrowDown => const Offset(0, -step),
        _ => null,
      };
      if (move != null) {
        _position.panBy(move);
        return KeyEventResult.handled;
      }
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
      case final String digit when '1234'.contains(digit):
        _setLayers(LayerView.values[int.parse(digit) - 1]);
      default:
        if (key != LogicalKeyboardKey.escape) return KeyEventResult.ignored;
        if (_session.selected != null) {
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
    ThreadList(session: _session, onChosen: () => Navigator.pop(context)),
  );

  void _openLook() => _openPanel(
    AppLocalizations.of(context).view,
    LookSettings(session: _session),
  );

  // Layout -------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final size = MediaQuery.sizeOf(context);
    final hasList = size.width >= 840 && size.height >= 480;
    final isWide = size.width >= 600;
    final chart = _session.chart;
    final threads = IconButton(
      tooltip: texts.threads,
      icon: const Icon(Icons.format_list_bulleted),
      onPressed: _openThreads,
    );
    final layers = ListenableBuilder(
      listenable: _session,
      builder: (context, _) =>
          LayerSelector(selected: _session.look.layers, onSelected: _setLayers),
    );
    final look = IconButton(
      tooltip: texts.view,
      icon: const Icon(Icons.tune),
      onPressed: _openLook,
    );
    return Focus(
      canRequestFocus: false,
      onKeyEvent: _onKey,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_session.title),
          actions: [
            if (isWide) ...[layers, const SizedBox(width: 16)],
            IconButton(
              tooltip: texts.goTo,
              icon: const Icon(Icons.pin_drop_outlined),
              onPressed: _goTo,
            ),
            if (isWide && !hasList) threads,
            if (isWide) look,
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
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [threads, layers, look],
                    ),
                  ),
                ),
              ),
        body: SafeArea(
          top: false,
          bottom: isWide,
          child: Row(
            children: [
              if (hasList)
                SizedBox(
                  width: 300,
                  child: ThreadList(
                    session: _session,
                    onChosen: _chartFocus.requestFocus,
                  ),
                ),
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
                        label: texts.chartLabel(chart.width, chart.height),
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
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// What floats over the chart.
  Widget _overlays() => LayoutBuilder(
    builder: (context, constraints) => ListenableBuilder(
      listenable: _session,
      builder: (context, _) {
        final size = constraints.biggest;
        final isWide = size.width >= 520;
        // A phone on its side, or a very small one.
        final isFlat = size.height < 400;
        final cards = SingleChildScrollView(
          child: Column(
            key: _cardsKey,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              if (_session.selected != null) SquareCard(session: _session),
              if (_session.look.isHighlighting)
                HighlightBar(
                  session: _session,
                  onNext: _next,
                  isFlat: isWide && isFlat,
                ),
            ],
          ),
        );
        final zoom = _ZoomButtons(_position, key: _zoomKey, isFlat: isFlat);
        return Padding(
          padding: const EdgeInsets.all(8),
          child: Stack(
            children: [
              if (_session.look.showMap)
                Align(
                  alignment: Alignment.topRight,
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
                            Align(
                              alignment: Alignment.centerRight,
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

class _ZoomButtons extends StatelessWidget {
  const _ZoomButtons(this.position, {super.key, required this.isFlat});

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
