import 'cells.dart';
import 'lines.dart';
import 'place.dart';
import 'shape_book.dart';

/// Pages that belong to one chart.
class PageGroup {
  PageGroup(this.id);

  final int id;
  final parts = <ChartPart>[];

  /// The name of the look of each square. Empty squares have an empty name.
  final _names = <(int, int), String>{};

  /// The number of the group that shows the same chart in another way, such as
  /// in colour or as an overview.
  int? twinOf;

  int get size => _names.length;
  int get stitches => _names.values.where((name) => name.isNotEmpty).length;
  int get _symbols => _names.values
      .where((name) => name.isNotEmpty && !name.startsWith('color'))
      .length;

  void _add(ChartPart part, Map<(int, int), String> names) {
    parts.add(part);
    for (final MapEntry(:key, :value) in names.entries) {
      final before = _names[key];
      if (before == null || before.isEmpty) _names[key] = value;
    }
  }
}

enum _Overlap { none, same, twin, other }

/// Gives parts without a number for their column or row the place next to the
/// part before them. A narrow last page has often no number at all.
List<ChartPart> withPlaces(List<ChartPart> parts, ShapeBook shapes) {
  final result = <ChartPart>[];
  for (final part in parts) {
    final last = result.lastOrNull;
    final place = part.place;
    if (last == null ||
        (place.column == null) == (place.row == null) ||
        place.isTurned != last.place.isTurned ||
        place.fromMiddle ||
        !_isSameSize(last, part)) {
      result.add(part);
      continue;
    }
    final (columns, rows) = place.isTurned
        ? (last.grid.rows, last.grid.columns)
        : (last.grid.columns, last.grid.rows);
    final before = _namesOf(last, shapes);
    var best = part;
    // What both pages show can be up to ten squares.
    final known = _sharedBy(parts, inRow: place.column == null);
    for (var shared = known ?? 0; shared <= (known ?? 10); shared++) {
      final next = ChartPart(
        part.page,
        part.grid,
        Place(
          place.column ?? (last.place.column ?? 0) + columns - shared,
          place.row ?? (last.place.row ?? 0) + rows - shared,
          isTurned: place.isTurned,
        ),
      );
      // Only a page that continues in the same row or column.
      if (place.column == null && place.row != (last.place.row ?? 0)) break;
      if (place.row == null && place.column != (last.place.column ?? 0)) break;
      if (shared == 0 || known != null) {
        best = next;
      } else if (_compare(before, _namesOf(next, shapes)) == _Overlap.same) {
        best = next;
        break;
      }
    }
    result.add(best);
  }
  return result;
}

/// Puts the pages of each chart together. Pages of one chart follow on each
/// other, and what they repeat of each other is the same.
List<PageGroup> groupPages(List<ChartPart> parts, ShapeBook shapes) {
  final groups = <PageGroup>[];
  final empty = <(ChartPart, Map<(int, int), String>)>[];
  for (final part in withPlaces(parts, shapes)) {
    final names = _namesOf(part, shapes);
    if (names.values.every((name) => name.isEmpty)) {
      empty.add((part, names));
      continue;
    }
    PageGroup? next, twin;
    var isDone = false;
    for (final group in groups.reversed) {
      switch (_compare(group._names, names)) {
        case _Overlap.same:
          group._add(part, names);
          isDone = true;
        case _Overlap.twin:
          twin ??= group;
        case _Overlap.none
            when _isSameSize(group.parts.last, part) ||
                _continues(group, part, names):
          next ??= group;
        case _Overlap.none || _Overlap.other:
          break;
      }
      if (isDone) break;
    }
    if (isDone) continue;
    if (next == null) {
      next = PageGroup(groups.length)..twinOf = twin?.id;
      groups.add(next);
    }
    next._add(part, names);
  }
  _addLinesOnly(groups, empty, shapes);
  return groups;
}

/// A page in the middle or at the edge of a chart can have only backstitches or
/// knots. The numbers along its edges say where it belongs.
void _addLinesOnly(
  List<PageGroup> groups,
  List<(ChartPart, Map<(int, int), String>)> pages,
  ShapeBook shapes,
) {
  final open = [
    for (final (part, names) in pages)
      if (part.place.column != null &&
          part.place.row != null &&
          (readLines([part], shapes).isNotEmpty ||
              readCells([part], shapes).between.isNotEmpty))
        (part, names),
  ];
  bool isNextTo(PageGroup group, Map<(int, int), String> names) =>
      names.keys.any(
        (cell) => [
          (cell.$1 - 1, cell.$2),
          (cell.$1 + 1, cell.$2),
          (cell.$1, cell.$2 - 1),
          (cell.$1, cell.$2 + 1),
        ].any(group._names.containsKey),
      );
  // Some are only next to another one of them.
  for (var isMore = true; isMore;) {
    isMore = false;
    for (final page in open.toList()) {
      final (part, names) = page;
      for (final group in groups) {
        if (!group.parts.any((other) => _isSameSize(other, part)) ||
            !isNextTo(group, names) ||
            _compare(group._names, names) != _Overlap.none) {
          continue;
        }
        group._add(part, names);
        open.remove(page);
        isMore = true;
        break;
      }
    }
  }
}

/// Without the groups that show the same as another one. Symbols tell more
/// than colours, and the largest is the most complete.
List<PageGroup> withoutTwins(List<PageGroup> groups) {
  int rootOf(PageGroup group) =>
      group.twinOf == null ? group.id : rootOf(groups[group.twinOf!]);
  final best = <int, PageGroup>{};
  for (final group in groups) {
    final root = rootOf(group);
    final other = best[root];
    if (other == null ||
        group._symbols > other._symbols * 1.02 ||
        group._symbols * 1.02 >= other._symbols &&
            group.stitches > other.stitches * 1.02) {
      best[root] = group;
    }
  }
  return best.values.toList();
}

/// How many columns, or rows, the pages of this PDF have in common with the
/// next one. Null if no page tells.
int? _sharedBy(List<ChartPart> parts, {required bool inRow}) {
  final votes = <int, int>{};
  for (var i = 1; i < parts.length; i++) {
    final a = parts[i - 1], b = parts[i];
    final Place(column: ac, row: ar) = a.place;
    final Place(column: bc, row: br) = b.place;
    if (ac == null || ar == null || bc == null || br == null) continue;
    if (a.place.isTurned || b.place.isTurned) continue;
    if (inRow ? ar != br : ac != bc) continue;
    final shared = inRow ? ac + a.grid.columns - bc : ar + a.grid.rows - br;
    if (shared < 0 || shared > 20) continue;
    votes[shared] = (votes[shared] ?? 0) + 1;
  }
  if (votes.isEmpty) return null;
  return votes.entries.reduce((a, b) => b.value > a.value ? b : a).key;
}

/// Whether the numbers along the edges say that [part] comes right after
/// [group]. Some programs draw a narrow last page larger than the others.
bool _continues(
  PageGroup group,
  ChartPart part,
  Map<(int, int), String> names,
) {
  final Place(:column, :row) = part.place;
  if (column == null || row == null || column <= 0 && row <= 0) return false;
  final ratio = part.grid.pitch / group.parts.last.grid.pitch;
  if (ratio < .6 || ratio > 1.7) return false;
  final first = names.keys.reduce((a, b) => b.$1 + b.$2 < a.$1 + a.$2 ? b : a);
  return [
    first,
    (first.$1 - 1, first.$2),
    (first.$1, first.$2 - 1),
  ].any(group._names.containsKey);
}

bool _isSameSize(ChartPart a, ChartPart b) =>
    a.place.isTurned == b.place.isTurned &&
    (a.grid.pitch / b.grid.pitch - 1).abs() < .06;

Map<(int, int), String> _namesOf(ChartPart part, ShapeBook shapes) {
  final cells = readCells([part], shapes);
  final names = <(int, int), String>{};
  final grid = part.grid;
  for (var c = 0; c < grid.columns; c++) {
    for (var r = 0; r < grid.rows; r++) {
      final (x, y) = part.place.of(grid, c + .5, r + .5);
      final cell = (x.floor(), y.floor());
      final look = cells.whole[cell];
      names[cell] = look != null
          ? cells.looks[look].name
          : cells.corners.containsKey(cell)
          ? 'corners'
          : '';
    }
  }
  return names;
}

_Overlap _compare(Map<(int, int), String> a, Map<(int, int), String> b) {
  var shared = 0, filled = 0, same = 0, bothFilled = 0;
  final pairs = <(String, String), int>{};
  for (final MapEntry(:key, value: there) in b.entries) {
    final here = a[key];
    if (here == null) continue;
    shared++;
    if (here.isEmpty && there.isEmpty) continue;
    // Repeated squares can have a grey background, also where nothing is.
    if (here.isEmpty && there.startsWith('color')) continue;
    if (there.isEmpty && here.startsWith('color')) continue;
    if (here != there &&
        here.startsWith('color') &&
        there.startsWith('color') &&
        (_isGrey(here) || _isGrey(there))) {
      continue;
    }
    // Small symbols look like normal ones if a page has nothing else.
    if (here == 'corners' && there.isNotEmpty) continue;
    if (there == 'corners' && here.isNotEmpty) continue;
    filled++;
    if (here == there) same++;
    if (here.isEmpty || there.isEmpty) continue;
    bothFilled++;
    pairs[(here, there)] = (pairs[(here, there)] ?? 0) + 1;
  }
  if (shared == 0) return _Overlap.none;
  // Empty squares on both don't say anything. A few shared rows are normal.
  if (filled == 0) {
    return shared < b.length / 3 ? _Overlap.none : _Overlap.other;
  }
  if (same >= filled * .8) return _Overlap.same;

  // Each symbol on one stands for the same one on the other.
  if (bothFilled < filled * .85) return _Overlap.other;
  final toB = <String, (int, int)>{}, toA = <String, (int, int)>{};
  for (final MapEntry(key: (x, y), value: n) in pairs.entries) {
    final (bestB, allB) = toB[x] ?? (0, 0);
    toB[x] = (n > bestB ? n : bestB, allB + n);
    final (bestA, allA) = toA[y] ?? (0, 0);
    toA[y] = (n > bestA ? n : bestA, allA + n);
  }
  int agreeing(Map<String, (int, int)> map) =>
      map.values.fold(0, (sum, v) => sum + v.$1);
  // Two threads can have nearly the same colour, so one side is enough.
  final isTwin =
      toA.length > 1 &&
      toB.length > 1 &&
      (agreeing(toA) > bothFilled * .92 || agreeing(toB) > bothFilled * .92) &&
      (agreeing(toA) > bothFilled * .7 && agreeing(toB) > bothFilled * .7);
  return isTwin ? _Overlap.twin : _Overlap.other;
}

/// Whether the name of a look is that of a square that is only light grey.
bool _isGrey(String name) {
  final color = int.parse(name.substring(6));
  final parts = [color >> 16, color >> 8 & 0xff, color & 0xff]..sort();
  return parts.first > 180 && parts.last - parts.first < 12;
}
