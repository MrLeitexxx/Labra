import 'dart:math';

import 'grid.dart';
import 'page_items.dart';

/// Finds the thread for each of [looks]: the same symbol outside the chart,
/// with a thread number in the same row.
Map<String, String> findThreads(PdfFile file, Set<String> looks) {
  final found = <String, String>{};

  // In a list, the symbols are in one column. Letters in other text aren't.
  final columns = <(int, int), Map<String, String>>{};
  final code = RegExp(
    r'^(B5200|Ecru|Blanc|White|\d{1,5}(-\d+)?)$',
    caseSensitive: false,
  );
  for (var index = 0; index < file.pageCount; index++) {
    final page = file.read(index);
    final grid = findGrid(page);
    bool outside(Item i) {
      if (grid == null || grid.columns.count * grid.rows.count < 300)
        return true;
      final (c, r) = grid.place(i.x, i.y);
      return c < 0 || r < 0 || c > grid.columns.count || r > grid.rows.count;
    }

    final words = _words(page.chars.where(outside).toList());
    for (final item in [
      ...page.chars,
      ...page.shapes,
      ...page.pictures,
      ...page.boxes,
    ]) {
      if (!outside(item) || item.width > 40) continue;
      final look = item.key == 'box'
          ? 'colour ${item.color.toRadixString(16)}'
          : item.key;
      final match = looks.contains(look)
          ? look
          : item.key.startsWith('fill') || item.key.startsWith('line')
          ? looks.where((l) => _sameShape(l, item.key)).firstOrNull
          : null;
      if (match == null) continue;
      // The nearest number to the right, in the same row. Long lists have
      // several columns, so not too far away.
      final row = [
        for (final w in words)
          if (w.left > item.right - 1 &&
              w.left < item.right + 260 &&
              (w.y - item.y).abs() < max(3, item.height * .45) &&
              code.hasMatch(w.text!))
            w,
      ]..sort((a, b) => a.left.compareTo(b.left));
      // "2 DMC 310": a number of strands comes before the thread.
      final long = row.where((w) => w.text!.length > 1).firstOrNull;
      if (long != null) {
        final column = columns[(index, (item.x / 4).round())] ??= {};
        column.putIfAbsent(match, () => long.text!);
      }
    }
  }
  final best = columns.values.where((c) => c.length > 1).toList()
    ..sort((a, b) => b.length - a.length);
  for (final column in best) {
    for (final MapEntry(:key, :value) in column.entries) {
      found.putIfAbsent(key, () => value);
    }
  }
  return found;
}

List<Item> _words(List<Item> chars) {
  final words = <Item>[];
  for (final c in chars) {
    final last = words.lastOrNull;
    if (last != null &&
        (c.y - last.y).abs() < last.height * .6 &&
        c.left - last.right < max(c.height, last.height) * .42 &&
        c.left > last.left) {
      words.last = Item(
        '',
        last.left,
        min(last.bottom, c.bottom),
        c.right,
        max(last.top, c.top),
        0,
        text: last.text! + c.text!,
      );
    } else {
      words.add(Item('', c.left, c.bottom, c.right, c.top, 0, text: c.text));
    }
  }
  return words;
}

final _numbers = <String, List<int>>{};

/// The symbol in the list can be bigger than in the chart.
bool _sameShape(String a, String b) {
  if (a.substring(0, 4) != b.substring(0, 4)) return false;
  List<int> read(String s) => _numbers[s] ??= [
    for (final m in RegExp(r'-?\d+').allMatches(s.split(' ').skip(2).join(' ')))
      int.parse(m[0]!),
  ];
  final x = read(a), y = read(b);
  if (x.length != y.length || x.length < 6) return false;
  for (var i = 0; i < x.length; i++) {
    if ((x[i] - y[i]).abs() > 1) return false;
  }
  return true;
}
