import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/chart/view_position.dart';

void main() {
  ViewPosition make({Size chart = const Size(100, 50)}) {
    final position = ViewPosition(vsync: const TestVSync(), chartSize: chart)
      ..layOut(const Size(400, 400));
    addTearDown(position.dispose);
    return position;
  }

  test('starts with the whole chart, also after the window changes', () {
    final position = make();
    expect(position.scale, 4);
    expect(position.toView(Offset.zero), const Offset(0, 100));
    expect(position.showsAll, isTrue);
    position.layOut(const Size(800, 400));
    expect(position.scale, 8);
    expect(position.showsAll, isTrue);
  });

  test('zooms around the fingers', () {
    final position = make();
    const finger = Offset(300, 180);
    final point = position.toChart(finger);
    position.zoomAt(finger, 3);
    expect(position.scale, 12);
    expect((position.toChart(finger) - point).distance, lessThan(1e-9));
  });

  test('the chart never gets lost', () {
    final position = make()..zoomAt(const Offset(200, 200), 5);
    position.panBy(const Offset(-1e6, 1e6));
    // Its corner is in the middle.
    expect(position.center, const Offset(100, 0));
    // Everything comes back into view on the way out, without jumps.
    while (position.scale > position.fitted) {
      final before = position.toView(const Offset(50, 25));
      position.zoomAt(const Offset(200, 200), 0.99);
      final after = position.toView(const Offset(50, 25));
      expect((after - before).distance, lessThan(15));
    }
    expect(position.visible.left, lessThanOrEqualTo(0));
    expect(position.visible.right, greaterThanOrEqualTo(100));
  });

  test('has limits for the size', () {
    final position = make()..zoomAt(const Offset(200, 200), 1e6);
    expect(position.scale, ViewPosition.maxScale);
    position.zoomAt(const Offset(200, 200), 1e-9);
    expect(position.scale, closeTo(position.fitted * 0.8, 1e-9));
    // One square can't fill the screen, or it would look broken.
    expect(make(chart: const Size(1, 1)).scale, 40);
  });

  testWidgets('animates to a place, unless the user wants no movement', (
    tester,
  ) async {
    final position = make();
    position.animateTo(const Offset(70, 20), 20);
    expect(position.scale, 4);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(position.scale, inExclusiveRange(4, 20));
    await tester.pumpAndSettle();
    expect((position.center, position.scale), (const Offset(70, 20), 20));

    position
      ..withoutAnimations = true
      ..fit();
    expect(position.showsAll, isTrue);
  });

  testWidgets('goes on after a fling, until a finger comes down', (
    tester,
  ) async {
    final position = make()..zoomAt(const Offset(200, 200), 5);
    final start = position.center;
    position.fling(const Offset(-2000, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final moved = position.center;
    expect(moved.dx, greaterThan(start.dx));
    expect(moved.dy, start.dy);
    position.stop();
    await tester.pump(const Duration(milliseconds: 100));
    expect(position.center, moved);
  });
}
