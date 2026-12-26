import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/chart/chart_session.dart';
import 'package:labra/chart/chart_view.dart';
import 'package:labra/screens/chart_screen.dart';
import 'package:labra/screens/edit_screen.dart';
import 'package:labra/screens/needs_screen.dart';
import 'package:labra/screens/progress_screen.dart';
import 'package:labra/widgets/thread_card.dart';
import 'package:labra/widgets/thread_list.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

const phone = Size(360, 740), small = Size(320, 480), desktop = Size(1200, 800);

void main() {
  Future<ChartSession> show(
    WidgetTester tester,
    Size size, {
    double textScale = 1,
    Locale? locale,
    Chart? chart,
    List<Uint8List>? lines,
    Widget Function(ChartSession session)? screen,
    void Function(ChartSession session)? prepare,
  }) async {
    useScreen(tester, size, textScale: textScale);
    final session = sessionOf(chart: chart, lines: lines);
    prepare?.call(session);
    await tester.pumpWidget(
      inApp(
        screen?.call(session) ?? ChartScreen(session: session),
        locale: locale,
      ),
    );
    await tester.pumpAndSettle();
    addTearDown(session.dispose);
    return session;
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String name) async {
    await tester.tap(find.byTooltip('More for this project'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
  }

  /// Where a point of the chart is on screen.
  Offset at(WidgetTester tester, double x, double y) {
    final view = tester.widget<ChartView>(find.byType(ChartView));
    return tester.getTopLeft(find.byType(ChartView)) +
        ChartView.rulerSize.bottomRight(Offset.zero) +
        view.position.toView(Offset(x, y));
  }

  group('correcting', () {
    Future<void> goClose(WidgetTester tester, Offset point) async {
      tester
          .widget<ChartView>(find.byType(ChartView))
          .position
          .animateTo(point, 40);
      await tester.pumpAndSettle();
    }

    testWidgets('adds stitches, and takes them along with the marks', (
      tester,
    ) async {
      final session = await show(tester, phone);
      session.markAll([0, 1], Mark.done);
      await choose(tester, 'Correct the chart');
      // From far away it first comes closer.
      await tester.tapAt(at(tester, 20.5, 10.5));
      await tester.pumpAndSettle();
      expect(find.text('That was too small to hit. Tap again.'), findsOne);
      await tester.tapAt(at(tester, 20.5, 10.5));
      await tester.pump();
      await tester.tap(find.byTooltip('¾ stitch'));
      await tester.pump();
      await tester.tapAt(at(tester, 21.2, 10.2));
      await tester.pump();
      await tester.tap(find.byTooltip('Undo'));
      await tester.pump();
      await tester.tap(find.byTooltip('Redo'));
      await tester.pump();
      // Nothing changes behind, until the user goes back.
      expect(session.chart.parts, hasLength(2));
      final corrected = tester
          .widget<ChartView>(find.byType(ChartView))
          .session
          .chart;
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(EditScreen), findsNothing);
      expect(session.chart, same(corrected));
      expect(session.chart.full[10 * 40 + 20], 1);
      expect(session.chart.parts, hasLength(3));
      expect(session.marks.isDone(1), isTrue);
      expect(session.canUndo, isTrue);
      await settle(tester);
    });

    testWidgets('asks which stitch to remove, and with which thread to go on', (
      tester,
    ) async {
      await show(tester, desktop);
      await choose(tester, 'Correct the chart');
      final session = tester.widget<ChartView>(find.byType(ChartView)).session;
      await goClose(tester, const Offset(9.5, 0.5));
      await tester.tap(find.byTooltip('Remove a stitch'));
      await tester.pump();
      // On the seam between two stitches, a finger can mean both.
      await tester.tapAt(at(tester, 9.5, 0.5));
      await tester.pumpAndSettle();
      expect(find.text('Which stitch?'), findsOne);
      await tester.tap(find.text('DMC 820').last);
      await tester.pumpAndSettle();
      expect(session.chart.parts, hasLength(1));

      await tester.tap(find.text('DMC 666 · Red'));
      await tester.pumpAndSettle();
      expect(find.text('In this chart'), findsOne);
      await tester.enterText(find.byType(TextField), '444');
      await tester.pumpAndSettle();
      await tester.tap(find.text('DMC 444'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Full stitch'));
      await tester.tapAt(at(tester, 12.5, 3.5));
      await tester.pumpAndSettle();
      expect(session.chart.palette.last.code, 'DMC 444');
      expect(session.chart.full[3 * 40 + 12], 5);
      // A long press takes the colour of a stitch.
      await tester.longPressAt(at(tester, 9.2, 0.2));
      await tester.pumpAndSettle();
      expect(find.text('DMC 666 · Red'), findsOne);
      await settle(tester);
    });

    testWidgets('saves after a moment, and before it goes back', (
      tester,
    ) async {
      final saved = <MarkHistory>[];
      var canSave = true;
      await show(
        tester,
        phone,
        screen: (session) => Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<EditResult>(
                builder: (_) => EditScreen(
                  history: session.history,
                  title: 'Small',
                  look: session.look,
                  center: const Offset(20, 20),
                  scale: 40,
                  onSave: (history) async {
                    saved.add(history);
                    return canSave;
                  },
                ),
              ),
            ),
            child: const Text('Go'),
          ),
        ),
      );
      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();
      await tester.tapAt(at(tester, 20.5, 20.5));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tapAt(at(tester, 21.5, 20.5));
      expect(saved, isEmpty);
      await tester.pump(const Duration(milliseconds: 2100));
      expect(saved, hasLength(1));
      await tester.tapAt(at(tester, 22.5, 20.5));
      await tester.pump(const Duration(milliseconds: 100));
      canSave = false;
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(saved, hasLength(2));
      expect(saved.last.marks.chart.full[20 * 40 + 22], 1);
      expect(find.byType(EditScreen), findsNothing);
      await settle(tester);
    });
  });

  group('threads', () {
    testWidgets('can be sorted', (tester) async {
      final session = await show(tester, desktop);
      List<int> order(ThreadOrder order) => order.of(session);
      expect(order(ThreadOrder.pattern), [0, 1, 2, 3]);
      expect(order(ThreadOrder.number), [0, 2, 1, 3]);
      // 13 of the first, 2 of the second, 1 and 10.
      expect(order(ThreadOrder.mostLeft), [0, 3, 1, 2]);
      expect(order(ThreadOrder.nearlyDone), [2, 1, 3, 0]);
      session.markAll([38 * 40 + 38], Mark.done);
      expect(order(ThreadOrder.nearlyDone), [1, 3, 0, 2]);
      await tester.pumpAndSettle();
      expect(find.textContaining('1 full, all done'), findsOne);

      await tester.tap(find.byTooltip('Sort the threads'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nearly finished'));
      await tester.pumpAndSettle();
      final top = tester.getTopLeft(find.text('DMC 666')).dy;
      expect(tester.getTopLeft(find.text('DMC 712')).dy, greaterThan(top));
      expect(tester.getTopLeft(find.text('DMC 820').first).dy, lessThan(top));
      await settle(tester);
    });

    testWidgets('can be replaced, and go back to the pattern', (tester) async {
      final session = await show(tester, phone);
      session.markAll([0], Mark.done);
      await tester.tap(find.byTooltip('Threads'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('About DMC 820').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('DMC 820 in the whole pattern'), findsOne);
      await tester.tap(find.text('Use another thread'));
      await tester.pumpAndSettle();
      expect(find.text('Instead of DMC 820'), findsOne);
      await tester.enterText(find.byType(TextField).last, 'anchor 134');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Anchor 134'));
      await tester.pumpAndSettle();
      // Both lines of the list have this thread.
      expect(
        [for (final color in session.chart.palette) color.code],
        ['DMC 666', 'Anchor 134', 'DMC 712', 'Anchor 134'],
      );
      expect(session.chart.palette[3].threads.single.strands, 1);
      expect(find.text('The pattern says DMC 820.'), findsOne);
      expect(session.marks.isDone(0), isTrue);

      await tester.tap(find.text('Back to what the pattern says'));
      await tester.pumpAndSettle();
      expect(session.chart.palette[3].code, 'DMC 820');
      expect(session.chart.palette[1].original, isNull);
      expect(find.text('Back to what the pattern says'), findsNothing);
      await tester.tap(find.text('Close'));
      await settle(tester);
    });

    testWidgets('of a blend, only one is replaced', (tester) async {
      const blend = ChartColor(
        color: 0x800064,
        threads: [
          Thread(brand: 'DMC', code: '666', name: 'Red'),
          Thread(brand: 'DMC', code: '820', name: 'Blue'),
        ],
      );
      final chart = Chart(
        width: 10,
        height: 10,
        palette: const [blend, ChartColor(color: 0x123456)],
        full: Uint16List(100)
          ..fillRange(0, 50, 1)
          ..fillRange(50, 100, 2),
      );
      MarkHistory? changed;
      final session = await show(
        tester,
        phone,
        chart: chart,
        screen: (session) => Builder(
          builder: (context) => Column(
            children: [
              for (final number in [1, 2])
                TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => ThreadCard(
                      session: session,
                      number: number,
                      details: const ProjectDetails(),
                      onChange: (history) {
                        changed = history;
                        session.replaceChart(history);
                      },
                    ),
                  ),
                  child: Text('Open $number'),
                ),
            ],
          ),
        ),
      );
      await tester.tap(find.text('Open 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Use another thread'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('DMC 820 Blue'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '310');
      await tester.pumpAndSettle();
      await tester.tap(find.text('DMC 310'));
      await tester.pumpAndSettle();
      expect(session.chart.palette.first.code, 'DMC 666 + DMC 310');
      await tester.tap(find.text('Back to what the pattern says'));
      await tester.pumpAndSettle();
      expect(session.chart.palette.first.code, 'DMC 666 + DMC 820');
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // A colour that the pattern gives no thread.
      changed = null;
      await tester.tap(find.text('Open 2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose the thread'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'my wool');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Use “my wool”'));
      await tester.pumpAndSettle();
      expect(changed!.marks.chart.palette[1].code, 'my wool');
      expect(changed!.marks.chart.palette[1].color, 0x123456);
      expect(find.text('The pattern names no thread here.'), findsOne);
    });
  });

  group('what to buy', () {
    Chart big() => Chart(
      width: 100,
      height: 100,
      palette: const [
        ChartColor(
          color: red,
          threads: [Thread(brand: 'DMC', code: '666', name: 'Red')],
        ),
        ChartColor(
          color: blue,
          threads: [Thread(brand: 'DMC', code: '99', name: 'Blue')],
        ),
        ChartColor(
          color: cream,
          threads: [Thread(brand: 'Mill Hill', code: '02001')],
        ),
      ],
      full: Uint16List(10000)
        ..fillRange(0, 2000, 1)
        ..fillRange(2000, 2100, 2),
      ornaments: const [
        Ornament(OrnamentKind.bead, 50.5, 50.5, 3),
        Ornament(OrnamentKind.bead, 51.5, 50.5, 3),
      ],
    );

    testWidgets('follows the fabric, the strands and what is done', (
      tester,
    ) async {
      final changes = <ProjectDetails>[];
      await show(
        tester,
        phone,
        chart: big(),
        prepare: (session) =>
            session.markAll([for (var i = 0; i < 1500; i++) i], Mark.done),
        screen: (session) => NeedsScreen(
          session: session,
          details: const ProjectDetails(),
          onChange: changes.add,
        ),
      );
      expect(find.text('2 threads, 3 skeins'), findsOne);
      expect(find.text('2 skeins'), findsOne);
      expect(find.text('2 pieces'), findsOne);
      // By number, and beads at the end.
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(top('DMC 99'), lessThan(top('DMC 666')));
      expect(top('DMC 666'), lessThan(top('Mill Hill 02001')));

      await tester.tap(find.byType(DropdownButtonFormField<double>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('28').last);
      await tester.pumpAndSettle();
      expect(changes.last.countPerInch, 28);
      expect(find.text('2 threads, 2 skeins'), findsOne);

      await tester.tap(find.text('As in the pattern').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('6 strands').last);
      await tester.pumpAndSettle();
      expect(changes.last.strands, 6);
      expect(changes.last.countPerInch, 28);
      expect(find.text('2 threads, 4 skeins'), findsOne);

      await tester.tap(find.text('Only for what is left to stitch'));
      await tester.pumpAndSettle();
      expect(find.text('2 threads, 2 skeins'), findsOne);

      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      await tester.tap(find.byTooltip('Copy the list'));
      await tester.pumpAndSettle();
      expect(copied, contains('DMC 666 Red: 1 skein\n'));
      expect(copied, endsWith('Mill Hill 02001: 2 pieces'));
    });
  });

  group('progress', () {
    final now = DateTime(2026, 12, 26, 20);

    void stitch(ChartSession session, DateTime day, List<int> numbers) {
      session.history
        ..begin(Mark.done, day)
        ..add(numbers)
        ..end();
    }

    testWidgets('has a calendar, and forgets a day that wasn’t one', (
      tester,
    ) async {
      final lines = <Uint8List>[];
      final session = await show(
        tester,
        phone,
        lines: lines,
        prepare: (session) {
          stitch(session, DateTime(2026, 11, 20, 23, 59), [0]);
          stitch(session, DateTime(2026, 12, 24, 9), [1, 2]);
          stitch(session, DateTime(2026, 12, 25, 9), [3]);
          stitch(session, now, [40, 41, 42]);
        },
        screen: (session) => ProgressScreen(session: session, now: now),
      );
      // 6 stitches in 28 days, since there was one before.
      expect(find.text('Expected finish'), findsOne);
      expect(find.textContaining('about 1 stitch a day'), findsOne);
      final list = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('December 2026'),
        100,
        scrollable: list,
      );
      await tester.pumpAndSettle();
      expect(find.text('6 stitches in this month'), findsOne);
      await tester.scrollUntilVisible(
        find.bySemanticsLabel('December 26: 3 stitches'),
        100,
        scrollable: list,
      );
      expect(find.bySemanticsLabel('December 24: 2 stitches'), findsOne);
      await tester.ensureVisible(
        find.bySemanticsLabel('December 26: 3 stitches'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('December 26: 3 stitches'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Stitched earlier'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('December 26: 0 stitches'), findsOne);
      expect(session.marks.isDone(40), isTrue);
      expect(lines, hasLength(1));

      await tester.scrollUntilVisible(
        find.textContaining('were done earlier'),
        100,
        scrollable: list,
      );
      expect(
        find.text('3 stitches were done earlier, and have no day.'),
        findsOne,
      );
      // Back to November, and no further.
      await tester.scrollUntilVisible(
        find.byTooltip('Previous month'),
        -100,
        scrollable: list,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
      expect(find.text('1 stitch in this month'), findsOne);
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
      expect(find.text('November 2026'), findsOne);
    });

    testWidgets('says why there is no date yet, and when all is done', (
      tester,
    ) async {
      await show(
        tester,
        phone,
        screen: (session) => ProgressScreen(session: session, now: now),
      );
      expect(find.text('Not known yet'), findsOne);
      await show(
        tester,
        phone,
        prepare: (session) => stitch(session, now, [
          for (var i = 0; i < session.chart.numberCount; i++)
            if (session.chart.colorOf(i) > 0) i,
        ]),
        screen: (session) =>
            ProgressScreen(key: UniqueKey(), session: session, now: now),
      );
      expect(find.text('100% done'), findsOne);
      expect(find.text('Everything is done'), findsOne);
    });
  });

  testWidgets('the menu and the title lead there', (tester) async {
    await show(tester, phone);
    await choose(tester, 'What to buy');
    expect(find.byType(NeedsScreen), findsOne);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Small'));
    await tester.pumpAndSettle();
    expect(find.byType(ProgressScreen), findsOne);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
  });

  // Overflowing texts make a test fail.
  for (final locale in const [Locale('en'), Locale('it')]) {
    for (final (size, scale) in const [
      (small, 1.0),
      (small, 2.0),
      (phone, 2.0),
      (Size(740, 360), 1.3),
      (desktop, 1.0),
    ]) {
      testWidgets('everything fits: $locale, $size, text $scale', (
        tester,
      ) async {
        Future<void> shown(Widget Function(ChartSession session) screen) async {
          final session = await show(
            tester,
            size,
            textScale: scale,
            locale: locale,
            prepare: (session) {
              for (var day = 1; day < 26; day++) {
                stitchOne(session, DateTime(2026, 12, day));
              }
            },
            screen: screen,
          );
          final list = find.byType(Scrollable);
          if (list.evaluate().isNotEmpty && session.chart.width > 0) {
            for (var i = 0; i < 8; i++) {
              await tester.drag(list.first, const Offset(0, -200));
              await tester.pump(const Duration(seconds: 1));
            }
          }
          await tester.pumpAndSettle();
        }

        await shown(
          (session) => ProgressScreen(
            key: UniqueKey(),
            session: session,
            now: DateTime(2026, 12, 26),
          ),
        );
        await shown(
          (session) => NeedsScreen(
            key: UniqueKey(),
            session: session,
            details: const ProjectDetails(),
            onChange: (_) {},
          ),
        );
        await shown(
          (session) => ThreadCard(
            key: UniqueKey(),
            session: session,
            number: 1,
            details: const ProjectDetails(),
            onChange: (_) {},
          ),
        );
        await shown(
          (session) => EditScreen(
            key: UniqueKey(),
            history: session.history,
            title: 'Small',
            look: session.look,
            center: const Offset(20, 20),
            scale: 30,
          ),
        );
        await settle(tester);
      });
    }
  }
}

void stitchOne(ChartSession session, DateTime day) {
  final marks = session.marks;
  for (var i = 0; i < session.chart.numberCount; i++) {
    if (session.chart.colorOf(i) == 0 || marks.isDone(i)) continue;
    session.history
      ..begin(Mark.done, day)
      ..add([i])
      ..end();
    return;
  }
}
