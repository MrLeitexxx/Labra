import 'package:flutter_test/flutter_test.dart';
import 'package:labra/app.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('starts, and shows the licence', (tester) async {
    await tester.pumpWidget(const LabraApp());
    await tester.pumpAndSettle();
    expect(find.text(appName), findsOneWidget);

    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pumpAndSettle();
    expect(find.textContaining('General Public License'), findsOneWidget);
  });

  testWidgets('speaks Italian on a small phone with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    tester.platformDispatcher.localesTestValue = const [Locale('it')];
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await tester.pumpWidget(const LabraApp());
    await tester.pumpAndSettle();
    expect(find.textContaining('versione iniziale'), findsOneWidget);
  });
}
