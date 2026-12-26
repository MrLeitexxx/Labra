import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:labra/chart/tool.dart';
import 'package:labra/files/sample_chart.dart';
import 'package:chart/chart.dart';
import 'package:labra/screens/help_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Map<String, String> _texts(String language) {
  final json = jsonDecode(
    File('lib/l10n/app_$language.arb').readAsStringSync(),
  ) as Map<String, dynamic>;
  return {
    for (final MapEntry(:key, :value) in json.entries)
      if (!key.startsWith('@')) key: value as String,
  };
}

void main() {
  final all = {
    for (final language in const ['en', 'it']) language: _texts(language),
  };

  test('both languages have every text, with the same values in it', () {
    final [english, italian] = [...all.values];
    expect(italian.keys.toSet(), english.keys.toSet());
    Set<String?> valuesIn(String text) => {
      for (final match in RegExp(r'\{(\w+)[,}]').allMatches(text)) match[1],
    };
    for (final MapEntry(:key, :value) in english.entries) {
      expect(valuesIn(italian[key]!), valuesIn(value), reason: key);
    }
  });

  for (final MapEntry(key: language, value: texts) in all.entries) {
    test('the help names buttons as they are: $language', () {
      final names = {
        for (final MapEntry(:key, :value) in texts.entries)
          if (!key.startsWith('help')) value,
      };
      var count = 0;
      for (final MapEntry(:key, :value) in texts.entries) {
        if (!key.startsWith('help')) continue;
        for (final match in RegExp('“([^”]+)”').allMatches(value)) {
          expect(names, contains(match[1]), reason: key);
          count++;
        }
      }
      expect(count, greaterThan(20));
    });
  }

  for (final locale in const [Locale('en'), Locale('it')]) {
    for (final (size, scale) in const [
      (Size(320, 568), 2.0),
      (Size(1200, 800), 1.0),
    ]) {
      testWidgets('the help fits: $locale, $size', (tester) async {
        useScreen(tester, size, textScale: scale);
        await tester.pumpWidget(
          inApp(HelpScreen(onSample: () {}, hasKeyboard: true), locale: locale),
        );
        await tester.pumpAndSettle();
        // From the last one, so that the others stay where they are.
        final topics = find.byType(ExpansionTile, skipOffstage: false);
        final list = find.byType(Scrollable).first;
        for (var i = 0; i < 40; i++) {
          final closed = find.descendant(
            of: topics,
            matching: find.byIcon(Icons.expand_more),
          );
          if (closed.evaluate().isEmpty) break;
          await tester.tap(closed.last, warnIfMissed: false);
          await tester.drag(list, const Offset(0, -150));
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  test('the sample has every kind of stitch', () {
    final chart = sampleChart('Luzzu');
    final all = chart.count().map((count) => count.all);
    for (final kind in StitchKind.values) {
      expect(all.fold(0, (sum, tally) => sum + tally.of(kind)), isPositive);
    }
    // Two in one square too, for which nothing is unclear.
    final cells = chart.partCells;
    expect(cells.length - cells.toSet().length, greaterThan(20));
    expect(chart.unclear, isEmpty);
    expect(Tool.values.length, 6);
  });
}
