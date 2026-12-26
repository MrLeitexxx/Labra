import 'dart:math';
import 'dart:typed_data';

import 'package:chart/chart.dart' hide Area;
import 'package:chart_files/chart_files.dart';

import 'cells.dart';
import 'chart_place.dart';
import 'draft.dart';
import 'grid.dart';
import 'joining.dart';
import 'lines.dart';
import 'pdf_file.dart';
import 'pdf_page.dart';
import 'picture_cells.dart';
import 'pictures.dart';
import 'place.dart';
import 'same_looks.dart';
import 'thread_list.dart';
import 'tracing.dart';

/// Called while a PDF is read, with how much is done, from 0 to 1. It can throw
/// to stop.
typedef OnProgress = void Function(double done);

/// Reading the pages takes about as long as everything else.
List<PdfPage> _readPages(PdfFile file, OnProgress? onProgress) => [
  for (var i = 0; i < file.pageCount; i++)
    () {
      onProgress?.call(i / file.pageCount * .5);
      return file.read(i);
    }(),
];

/// Reads the charts of a PDF, the largest first. Empty if there is none.
List<PdfDraft> readDrafts(PdfFile file, {OnProgress? onProgress}) {
  final pages = _readPages(file, onProgress);
  onProgress?.call(.5);
  final grids = findAllGrids(pages);
  final parts = [
    for (final (i, page) in pages.indexed)
      for (final grid in grids[i]) ChartPart(page, grid, findPlace(page, grid)),
  ];
  final groups = groupPages(parts, file.shapes);
  onProgress?.call(.6);
  final charts = withoutTwins(groups)
    ..removeWhere((group) => group.stitches == 0)
    ..sort((a, b) => b.stitches - a.stitches);
  final reader = ThreadListReader(file, pages, grids);
  return [
    for (final (i, group) in charts.indexed)
      () {
        onProgress?.call(.6 + i / charts.length * .4);
        return _Assembly(file, pages, reader, group, groups).draft();
      }(),
  ];
}

/// Reads the chart at [places], which the user has shown. Null if there are no
/// stitches.
PdfDraft? readShownDraft(
  PdfFile file,
  List<ChartPlace> places, {
  bool fromPicture = false,
  OnProgress? onProgress,
}) {
  final pages = _readPages(file, onProgress);
  onProgress?.call(.5);
  final grids = findAllGrids(pages);
  for (final page in {for (final place in places) place.page}) {
    grids[page] = [
      for (final place in places)
        if (place.page == page) place.grid,
    ];
  }
  final group = PageGroup(0)
    ..parts.addAll([
      for (final shown in places)
        ChartPart(pages[shown.page], shown.grid, shown.place),
    ]);
  final reader = ThreadListReader(file, pages, grids);
  if (!fromPicture) {
    final assembly = _Assembly(file, pages, reader, group, [group]);
    final CellMap(:whole, :squares, :looks) = assembly.cells;
    // A picture of the whole chart gives a few squares at the most, such as
    // where something was added on top of it.
    if (whole.isNotEmpty &&
        looks.length < 400 &&
        !_isMostlyPicture(group.parts, whole.length)) {
      return assembly.draft();
    }
  }
  final assembly = _Assembly(file, pages, reader, group, [
    group,
  ], isPicture: true);
  return assembly.cells.whole.isEmpty ? null : assembly.draft();
}

/// Whether a picture is behind the most of the chart, and has more of it than
/// the [found] squares.
bool _isMostlyPicture(List<ChartPart> parts, int found) {
  var all = 0, covered = 0;
  for (final ChartPart(:page, :grid) in parts) {
    all += grid.count;
    for (final mark in page.marks) {
      if (mark.kind != MarkKind.picture) continue;
      if (mark.width < grid.pitch * 8 || mark.height < grid.pitch * 8) continue;
      final w = min(mark.right, grid.right) - max(mark.left, grid.left);
      final h = min(mark.bottom, grid.bottom) - max(mark.top, grid.top);
      if (w > 0 && h > 0) covered += w * h ~/ (grid.pitchX * grid.pitchY);
    }
  }
  return covered > all * .5 && found < all * .1;
}

/// A round dot, as most charts show a French knot.
const _dot =
    'M5 2.2C6.55 2.2 7.8 3.45 7.8 5C7.8 6.55 6.55 7.8 5 7.8'
    'C3.45 7.8 2.2 6.55 2.2 5C2.2 3.45 3.45 2.2 5 2.2Z';

class _Assembly {
  _Assembly(
    this.file,
    this.pages,
    this.reader,
    this.group,
    this.groups, {
    this.isPicture = false,
  });

  /// Whether to look at the page instead of what the PDF has on it.
  final bool isPicture;

  final PdfFile file;
  final List<PdfPage> pages;
  final ThreadListReader reader;
  final PageGroup group;
  final List<PageGroup> groups;

  late final CellMap cells = isPicture
      ? readPictureCells(file, group.parts)
      : readCells(group.parts, file.shapes);

  /// The threads as they are for the user, for each one in the list.
  final _threads = <ListedThread, DraftThread>{};

  PdfDraft draft() {
    if (!isPicture) uniteLooks(cells, file);
    final counts = <int, int>{};
    for (final look in [
      ...cells.whole.values,
      for (final (_, _, look) in cells.between) look,
    ]) {
      counts[look] = (counts[look] ?? 0) + 1;
    }
    // Some are only in corners.
    final inCorners = <int, int>{};
    for (final look in cells.corners.values.expand((c) => c.values)) {
      inCorners[look] = (inCorners[look] ?? 0) + 1;
    }
    inCorners.forEach((look, n) => counts.putIfAbsent(look, () => n));
    final listed = reader.read(cells, counts);
    for (final thread in listed) {
      _threads[thread] = _draftThread(
        thread,
        isInList: _isInList(thread, listed),
      );
    }

    final byLook = <int, List<ListedThread>>{};
    for (final thread in listed) {
      if (thread.look != null) (byLook[thread.look!] ??= []).add(thread);
    }
    _splitKnots(byLook);
    for (final cell in cells.discs) {
      final (x, y) = cell;
      if (cells.between.any((b) => b.$1 == x + .5 && b.$2 == y + .5)) continue;
      final look = cells.whole.remove(cell);
      if (look != null) {
        cells.between.add((cell.$1 + .5, cell.$2 + .5, look));
      }
    }

    // Everything moves so that the chart starts at 0, 0.
    final columns = [for (final (x, _) in cells.fills.keys) x];
    final rows = [for (final (_, y) in cells.fills.keys) y];
    final left = columns.reduce(min), top = rows.reduce(min);
    final width = columns.reduce(max) - left + 1;
    final height = rows.reduce(max) - top + 1;
    Chart.checkSize(width, height);

    final uses = <int, int>{};
    void use(int look) => uses[look] = (uses[look] ?? 0) + 1;
    cells.whole.values.forEach(use);
    for (final corners in cells.corners.values) {
      corners.values.toSet().forEach(use);
    }
    final knots = _knots(left, top, width, height);
    for (final (_, _, look) in knots) {
      use(look);
    }

    final symbols = _symbols(uses, byLook, {for (final k in knots) k.$3});
    final places = <int, int>{
      for (final (i, look) in symbols.keys.indexed) look: i,
    };
    final guessed = _guess(symbols, listed);

    final full = Uint16List(width * height);
    for (final MapEntry(key: (x, y), value: look) in cells.whole.entries) {
      full[(y - top) * width + x - left] = places[look]! + 1;
    }
    final problems = ProblemCounter();
    if (cells.conflicts > 0) {
      problems.add(ProblemKind.unclearSquare, '', cells.conflicts);
    }
    if (cells.ignored > 0) {
      problems.add(ProblemKind.unclearSquare, '', cells.ignored);
    }

    final (looks, lines) = _lines(left, top, width, height, listed, guessed);
    // Whether the symbol is in every corner that a stitch covers.
    final isInAll = cells.corners.values.any(
      (corners) => corners.values.toSet().any(
        (look) => corners.values.where((other) => other == look).length == 3,
      ),
    );
    final isQuarter =
        isInAll ||
        reader.hasQuarters ||
        listed.any((thread) => thread.kind == ListKind.quarters);
    return PdfDraft(
      title: _title,
      width: width,
      height: height,
      fabric: Fabric(countPerInch: _fabricCount ?? 14),
      places: [
        for (final ChartPart(:page, :grid, :place) in group.parts)
          ChartPlace.of(page.index, grid, place),
      ],
      symbols: symbols.values.toList(),
      full: full,
      corners: {
        for (final MapEntry(key: (x, y), value: corners)
            in cells.corners.entries)
          (y - top) * width + x - left: {
            for (final MapEntry(key: corner, value: look) in corners.entries)
              corner: places[look]!,
          },
      },
      knots: [for (final (x, y, look) in knots) (x, y, places[look]!)],
      lineLooks: looks,
      lines: lines,
      threads: _forUser(listed),
      problems: problems.problems,
      // Pattern Maker has no ¾ stitches, and draws a triangle for ¼.
      isPicture: isPicture,
      cornerMeaning: isQuarter
          ? CornerMeaning.quarter
          : CornerMeaning.threeQuarter,
      isCornerSure: isQuarter,
      isInAllCorners: isInAll,
      coveredCells: {
        for (final (x, y) in cells.outlined) (y - top) * width + x - left,
      },
      sureCorners: {
        for (final MapEntry(key: (x, y, corner), value: fill)
            in reader.hasQuarters
                ? const <MapEntry<(int, int, Corner), CornerFill>>[]
                : cells.cornerFills.entries)
          ((y - top) * width + x - left, corner): fill == CornerFill.triangle
              ? CornerMeaning.threeQuarter
              : CornerMeaning.quarter,
      },
    );
  }

  /// Titles that programs write on their own say nothing.
  String get _title {
    final title = file.title.trim();
    return RegExp(
          r'untitled|^microsoft|\.(pdf|docx?|xsd|pat|indd|ai|psd)$|'
          // The names of files.
          r'^(chart|pattern|document|layout)\d*$|^[^ ]*_[^ ]*$',
          caseSensitive: false,
        ).hasMatch(title)
        ? ''
        : title;
  }

  /// The threads per inch of the fabric, from texts such as “14 count Aida”.
  double? get _fabricCount {
    for (final words in reader.words) {
      final text = words.map((w) => w.text).join(' ');
      for (final pattern in [
        RegExp(r'\b(\d\d)\s?-?\s?(?:count|ct)\b', caseSensitive: false),
        RegExp(r'\bAida\D{0,3}(\d\d)\b', caseSensitive: false),
      ]) {
        final count = int.tryParse(pattern.firstMatch(text)?.group(1) ?? '');
        if (count != null && count >= 6 && count <= 40) return count.toDouble();
      }
    }
    return null;
  }

  /// The threads that the user can choose from, each once. What is without a
  /// symbol could be any number in the text, if others have one.
  List<DraftThread> _forUser(List<ListedThread> listed) {
    final result = <(String, ListKind), DraftThread>{};
    for (final t in listed) {
      final thread = _threads[t]!;
      if (t.look != null) result[(thread.key, t.kind)] ??= thread;
    }
    for (final t in listed) {
      final thread = _threads[t]!;
      result.putIfAbsent((thread.key, t.kind), () => thread);
    }
    return result.values.toList();
  }

  static DraftThread _draftThread(
    ListedThread listed, {
    required bool isInList,
  }) {
    final threads = <Thread>[];
    final colors = <int>[];
    for (final (brand, code) in listed.threads) {
      final known = ThreadBrand.named(brand)?.find(code);
      if (known != null) colors.add(known.color);
      threads.add(
        Thread(
          brand: known?.brand.label ?? brand,
          code: known?.code ?? code,
          name: listed.codes.length == 1 && listed.name.isNotEmpty
              ? listed.name
              : known?.name ?? '',
          strands: listed.kind == ListKind.lines ? null : listed.strands,
        ),
      );
    }
    return DraftThread(
      threads: threads,
      color: colors.isEmpty ? null : _mix(colors),
      kind: listed.kind,
      printed: listed.printed,
      lineStrands: listed.kind == ListKind.lines ? listed.strands : null,
      isSure: colors.isNotEmpty && isInList,
    );
  }

  /// Whether [thread] is a line of the list for sure. Other texts have numbers
  /// too, and many lists have the same colour of other brands in the row.
  static bool _isInList(ListedThread thread, List<ListedThread> listed) {
    if (thread.look != null) return true;
    // “Size: 1 x 7.00 (21 x 98 stitches)” isn't a thread.
    if (thread.name.isEmpty || thread.name.contains(RegExp(r'\d'))) {
      return false;
    }
    if (thread.kind == ListKind.lines && thread.line == null) {
      return listed.every((o) => o.line == null);
    }
    final left = thread.codes.first.left;
    bool isOnPage(ListedThread o) => o != thread && o.page == thread.page;
    if (listed.any(
      (o) =>
          isOnPage(o) &&
          (o.y - thread.y).abs() < 3 &&
          o.codes.first.left < left &&
          (o.look != null || o.kind == thread.kind && o.name == thread.name),
    )) {
      return false;
    }
    return thread.kind != ListKind.stitches ||
        // Right below or above threads that have a symbol.
        listed.any(
          (o) =>
              isOnPage(o) &&
              o.look != null &&
              (o.codes.first.left - left).abs() < 3 &&
              (o.y - thread.y).abs() < 60,
        );
  }

  /// In some charts a knot is on top of a symbol. That is a look of its own
  /// that isn't in the list, but one of its pieces is.
  void _splitKnots(Map<int, List<ListedThread>> byLook) {
    final byShape = {
      for (final look in cells.looks)
        if (byLook.containsKey(look.id))
          for (final shape in look.forms) shape: look.id,
    };
    for (final look in cells.looks.toList()) {
      if (byLook.containsKey(look.id) || look.shapes.length != 2) continue;
      final [a, b] = look.shapes.toList();
      final below = byShape[a] ?? byShape[b];
      if (below == null || byShape[a] != null && byShape[b] != null) continue;
      final knot = Look(cells.looks.length, 'on ${look.name}', {
        byShape[a] == null ? a : b,
      }, [])..inks.addAll(look.inks);
      cells.looks.add(knot);
      for (final MapEntry(:key, :value) in cells.whole.entries.toList()) {
        if (value != look.id) continue;
        cells.whole[key] = below;
        cells.between.add((key.$1 + .5, key.$2 + .5, knot.id));
      }
    }
  }

  /// Everything on the lines, once each, moved to the start of the chart.
  List<(double, double, int)> _knots(int left, int top, int width, int height) {
    final result = <(double, double, int)>[];
    final near = <(int, int), List<(double, double)>>{};
    for (final (bx, by, look) in cells.between) {
      final x = bx - left, y = by - top;
      if (x < 0 || y < 0 || x > width || y > height) continue;
      // One knot can be drawn in several pieces, and be on several pages.
      var isThere = false;
      for (var i = -1; i <= 1; i++) {
        for (var j = -1; j <= 1; j++) {
          for (final (ox, oy)
              in near[(x.floor() + i, y.floor() + j)] ??
                  const <(double, double)>[]) {
            if ((ox - x).abs() < .3 && (oy - y).abs() < .3) isThere = true;
          }
        }
      }
      if (isThere) continue;
      (near[(x.floor(), y.floor())] ??= []).add((x, y));
      result.add((x, y, look));
    }
    return result;
  }

  /// The symbols in use, by the number of their look.
  Map<int, DraftSymbol> _symbols(
    Map<int, int> uses,
    Map<int, List<ListedThread>> byLook,
    Set<int> onLines,
  ) {
    final looks = [
      for (final look in cells.looks)
        if (uses.containsKey(look.id)) look,
    ];
    final areas = {
      for (final look in looks)
        if (look.fill == null && look.samples.isNotEmpty)
          // In the list there are no lines through it.
          look:
              reader.symbolAreas[look.id] ??
              (look.isLetter || look.squares.isEmpty
                  ? look.samples.first
                  : look.squares.first),
    };
    bool isAlone(Look look) =>
        look.isLetter || reader.symbolAreas.containsKey(look.id);
    final drawn =
        drawAreas(file, [
          for (final MapEntry(key: look, value: area) in areas.entries)
            if (isAlone(look)) area,
        ], 72)..addAll(
          drawAreas(
            file,
            [
              for (final MapEntry(key: look, value: area) in areas.entries)
                if (!isAlone(look)) area,
            ],
            72,
            edge: -.1,
          ),
        );
    return {
      for (final look in looks)
        look.id: () {
          final listed = byLook[look.id] ?? const [];
          final kinds = {for (final thread in listed) thread.kind};
          final isKnot =
              onLines.contains(look.id) &&
                  !cells.whole.containsValue(look.id) ||
              listed.isNotEmpty &&
                  kinds.every(
                    (k) => k == ListKind.knots || k == ListKind.beads,
                  );
          final color = look.background == 0xffffff
              ? look.ink
              : look.background;
          return DraftSymbol(
            color: color,
            ink: look.ink,
            path: drawn[areas[look]] == null
                ? null
                : onLines.contains(look.id) && !isAlone(look)
                // What is next to it on the chart would be in the picture too.
                ? _dot
                : traceSymbol(drawn[areas[look]]!),
            count: uses[look.id]!,
            use: !isKnot
                ? listed.isNotEmpty && kinds.every((k) => k == ListKind.halves)
                      ? SymbolUse.half
                      : SymbolUse.stitch
                : kinds.contains(ListKind.beads)
                ? SymbolUse.bead
                : SymbolUse.knot,
            thread: _bestOf(listed, isKnot: isKnot),
          );
        }(),
    };
  }

  /// The same symbol can be in several lists. A blend is there with both of
  /// its threads in one of them.
  DraftThread? _bestOf(List<ListedThread> listed, {required bool isKnot}) {
    if (listed.isEmpty) return null;
    int rank(ListedThread thread) =>
        (thread.kind == ListKind.lines ? 0 : 100) +
        (isKnot == (thread.kind == ListKind.knots) ? 10 : 0) +
        min(9, thread.threads.length);
    return _threads[listed.reduce((a, b) => rank(b) > rank(a) ? b : a)];
  }

  /// Finds likely threads for symbols that aren't in the list, by the colour.
  /// Returns the threads that are taken by a symbol.
  Set<DraftThread> _guess(
    Map<int, DraftSymbol> symbols,
    List<ListedThread> listed,
  ) {
    final taken = {for (final s in symbols.values) ?s.thread};
    // Knots and beads mostly look like their thread in the list of knots.
    for (final symbol in symbols.values) {
      if (symbol.thread != null || !symbol.isOnLines) continue;
      final own = [
        for (final t in _threads.values)
          if (t.kind == ListKind.knots || t.kind == ListKind.beads) t,
      ];
      final (thread, isSure) = _nearest(
        symbol.color,
        own.isEmpty ? _threads.values : own,
      );
      if (thread == null) continue;
      symbol
        ..thread = thread
        ..isGuess = own.isEmpty || !isSure && own.length != 1;
      if (thread.kind == ListKind.beads) symbol.use = SymbolUse.bead;
      taken.add(thread);
    }
    // Some lists show no symbol for squares without one.
    final plain = [
      for (final s in symbols.values)
        if (s.thread == null && s.path == null) s,
    ];
    final bare = [
      for (final t in listed)
        if (t.kind == ListKind.stitches && !t.hasSymbol) _threads[t]!,
    ];
    if (plain.length == 1 &&
        bare.length == 1 &&
        listed.length > 1 &&
        !taken.contains(bare.single)) {
      plain.single.thread = bare.single;
      taken.add(bare.single);
    }
    while (true) {
      final open = [
        for (final s in symbols.values)
          if (s.thread == null) s,
      ];
      final free = [
        for (final t in _threads.values)
          if (t.kind == ListKind.stitches && !taken.contains(t)) t,
      ];
      if (open.isEmpty || free.isEmpty) return taken;
      (DraftSymbol, DraftThread, bool)? best;
      var least = double.infinity;
      for (final symbol in open) {
        final (thread, _) = _nearest(symbol.color, free);
        if (thread == null) continue;
        final distance = _distance(symbol.color, thread.color!);
        if (distance < least) {
          least = distance;
          best = (symbol, thread, distance < 40);
        }
      }
      final isLast = open.length == free.length && open.length < 4;
      if (best == null || !best.$3 && !isLast) {
        if (isLast && best != null) {
          best.$1
            ..thread = best.$2
            ..isGuess = true;
          taken.add(best.$2);
          continue;
        }
        if (isLast) {
          open.first
            ..thread = free.first
            ..isGuess = true;
          taken.add(free.first);
        }
        return taken;
      }
      best.$1
        ..thread = best.$2
        ..isGuess = true;
      taken.add(best.$2);
    }
  }

  /// The thread that looks most like [color], and whether no other one does.
  static (DraftThread?, bool) _nearest(int color, Iterable<DraftThread> all) {
    DraftThread? best;
    var least = double.infinity, second = double.infinity;
    for (final thread in all) {
      if (thread.color == null) continue;
      final distance = _distance(color, thread.color!);
      if (distance < least) {
        if (best?.key != thread.key) second = least;
        (least, best) = (distance, thread);
      } else if (thread.key != best?.key) {
        second = min(second, distance);
      }
    }
    return (best, least < 12 && second > least * 2 + 6);
  }

  (List<DraftLineLook>, List<(double, double, double, double, int)>) _lines(
    int left,
    int top,
    int width,
    int height,
    List<ListedThread> listed,
    Set<DraftThread> taken,
  ) {
    var found = readLines(group.parts, file.shapes);
    if (found.isEmpty) {
      // They are on another chart: the same one in another colour, or one with
      // only the lines.
      for (final other in groups) {
        if (other == group) continue;
        final isTwin =
            other.twinOf == group.id ||
            group.twinOf == other.id ||
            other.twinOf != null && other.twinOf == group.twinOf;
        final isEmpty = other.stitches * 20 < group.stitches;
        if (!isTwin && !(isEmpty && other.size == group.size)) continue;
        found = readLines(other.parts, file.shapes);
        if (found.isNotEmpty) break;
      }
    }
    // The same colours can be there in two widths.
    final looks = <(String, double width), List<DrawnLine>>{};
    for (final line in found) {
      final LineLook(key: name, :width) = line.look;
      final key = looks.keys.firstWhere(
        (k) => k.$1 == name && width < k.$2 * 1.2 && width > k.$2 / 1.2,
        orElse: () => (name, width),
      );
      (looks[key] ??= []).add(line);
    }
    // Some lines of the next page are only there in grey.
    for (final key in looks.keys.toList()) {
      final look = looks[key]!.first.look;
      if (listed.any((t) => t.line?.key == look.key)) continue;
      for (final MapEntry(key: other, :value) in looks.entries) {
        if (other == key || !_isFaded(look, value.first.look)) continue;
        value.addAll([
          for (final l in looks[key]!)
            DrawnLine(l.x1, l.y1, l.x2, l.y2, value.first.look),
        ]);
        looks.remove(key);
        break;
      }
    }
    final pitch = group.parts.first.grid.pitch;
    final result = <(double, double, double, double, int)>[];
    final drafts = <DraftLineLook>[];
    for (final MapEntry(value: lines) in looks.entries) {
      final look = lines.first.look;
      var count = 0;
      for (final line in lines) {
        final x1 = (line.x1 - left).clamp(0.0, width.toDouble());
        final x2 = (line.x2 - left).clamp(0.0, width.toDouble());
        final y1 = (line.y1 - top).clamp(0.0, height.toDouble());
        final y2 = (line.y2 - top).clamp(0.0, height.toDouble());
        if (x1 == x2 && y1 == y2) continue;
        count++;
        result.add((x1, y1, x2, y2, drafts.length));
      }
      if (count == 0) continue;
      drafts.add(
        DraftLineLook(
          color: look.colors.last,
          isDashed: look.dash.isNotEmpty,
          count: count,
        ),
      );
      _threadOfLine(
        drafts.last,
        LineLook(look.colors, look.width * pitch, look.dash),
        listed,
      );
    }
    return (drafts, result);
  }

  /// Whether [pale] is [full] mixed with grey.
  static bool _isFaded(LineLook pale, LineLook full) {
    // A wide and a narrow black line have one color.
    final isOne = full.colors.length == 1;
    if (!isOne && pale.colors.length != full.colors.length ||
        pale.dash.isEmpty != full.dash.isEmpty ||
        pale.width > full.width * 1.2 ||
        pale.width < full.width / 1.2) {
      return false;
    }
    List<int> parts(int color) => [
      color >> 16,
      color >> 8 & 0xff,
      color & 0xff,
    ];
    for (final (i, color) in pale.colors.indexed) {
      final from = parts(full.colors[isOne ? 0 : i]), to = parts(color);
      if (from.reduce(max) < 230 && from.reduce(max) > 25) return false;
      final low = to.reduce(min), high = to.reduce(max);
      if (low < 60) return false;
      final least = from.reduce(min), most = from.reduce(max);
      if (most == least) {
        // Black gets dark grey, and white light grey.
        if (high - low > 6 || (least > 128) != (low > 160)) return false;
        continue;
      }
      final share = (high - low) / (most - least);
      if (share < .2 || share > .8) return false;
      for (var j = 0; j < 3; j++) {
        if ((low + (from[j] - least) * share - to[j]).abs() > 6) return false;
      }
    }
    return true;
  }

  void _threadOfLine(
    DraftLineLook draft,
    LineLook look,
    List<ListedThread> listed,
  ) {
    final hasList = listed.any((t) => t.kind == ListKind.lines);
    final own = [
      for (final t in listed)
        if (hasList ? t.kind == ListKind.lines : t.line != null) t,
    ];
    final same = [
      for (final t in own)
        if (t.line?.key == look.key) t,
    ];
    if (same.isNotEmpty) {
      double difference(ListedThread t) =>
          log(t.line!.width / look.width).abs();
      same.sort((a, b) => difference(a).compareTo(difference(b)));
      draft.thread = _threads[same.first];
      // Thinner in the list than in the chart, but which one is still clear.
      draft.isGuess = same.any(
        (t) =>
            _threads[t]!.key != draft.thread!.key &&
            difference(t) < difference(same.first) + .3,
      );
      return;
    }
    // The colours of the chart and the list can differ a little.
    ListedThread? nearest;
    for (final t in own) {
      if (t.line == null || t.line!.dash.isEmpty != look.dash.isEmpty) continue;
      if (nearest == null ||
          _distance(t.line!.colors.last, draft.color) <
              _distance(nearest.line!.colors.last, draft.color)) {
        nearest = t;
      }
    }
    if (nearest != null &&
        _distance(nearest.line!.colors.last, draft.color) < 60) {
      draft.thread = _threads[nearest];
      return;
    }
    final keys = {for (final t in own) _threads[t]!.key};
    if (keys.length == 1) {
      draft.thread = _threads[own.first];
      return;
    }
    final (thread, isSure) = _nearest(draft.color, [
      for (final t in own.isEmpty ? listed : own) _threads[t]!,
    ]);
    if (thread == null || _distance(draft.color, thread.color!) > 60) return;
    draft
      ..thread = thread
      ..isGuess = !isSure;
  }
}

double _distance(int a, int b) => sqrt(
  pow((a >> 16) - (b >> 16), 2) +
      pow((a >> 8 & 0xff) - (b >> 8 & 0xff), 2) +
      pow((a & 0xff) - (b & 0xff), 2),
);

int _mix(List<int> colors) {
  int part(int shift) =>
      colors.map((c) => c >> shift & 0xff).reduce((a, b) => a + b) ~/
      colors.length;
  return part(16) << 16 | part(8) << 8 | part(0);
}
