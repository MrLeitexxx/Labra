import 'dart:math';

import 'package:chart/chart.dart' hide Area;

import 'cells.dart';
import 'grid.dart';
import 'pdf_file.dart';
import 'pdf_page.dart';
import 'pictures.dart';
import 'words.dart';

/// What a part of a thread list is about.
enum ListKind { stitches, quarters, halves, knots, beads, lines }

/// A thread number, or several for a blend.
class CodeWord {
  CodeWord(this.words, this.brand, this.codes, {this.above});

  final List<Word> words;

  /// The brand, if that is on the line above it. The rest is below it then.
  final Word? above;

  /// Empty if it doesn't say.
  final String brand;
  final List<String> codes;

  int get page => words.first.page;
  double get left => words.first.left;
  double get right => words.last.right;
  double get x => (left + right) / 2;
  double get y => above == null ? words.last.y : (above!.y + words.last.y) / 2;
}

/// A line of the thread list in a PDF.
class ListedThread {
  ListedThread(this.codes, {required this.brand});

  /// More than one for a blend.
  final List<CodeWord> codes;
  final ThreadBrand? brand;

  /// The look of the squares with this thread, or null if none was found.
  int? look;
  ListKind kind = ListKind.stitches;
  int? strands;

  /// How many stitches the list says there are.
  int? printed;
  String name = '';

  /// How the list shows a line of this thread.
  LineLook? line;

  /// Whether there is anything before it that could be a symbol.
  bool hasSymbol = false;

  /// Whether the list shows exactly the symbol of the chart, and not only one
  /// that looks like it.
  bool isExact = false;

  /// The size of a bead, if the list says it.
  double? millimetres;

  int get page => codes.first.page;
  double get y => codes.map((c) => c.y).reduce((a, b) => a + b) / codes.length;

  Iterable<(String brand, String code)> get threads => [
    for (final word in codes)
      for (final code in word.codes)
        (word.brand.isEmpty ? brand?.label ?? '' : word.brand, code),
  ];
}

/// How a line is drawn. The width is in points.
class LineLook {
  const LineLook(this.colors, this.width, this.dash);

  /// More than one if a narrow line is on top of a wide one.
  final List<int> colors;
  final double width;
  final String dash;

  String get key =>
      '${colors.map((c) => c.toRadixString(16)).join('/')} '
      '${dash.isEmpty ? '' : 'dashed'}';
}

final _codePattern = RegExp(
  r'^(?:([A-Za-z]{3,8})[-:.]?)?((?:B5200|BLANC|WHITE|ECRU|[ES]?\d{1,5}[A-Z]?)'
  r'(?:[+/&](?:B5200|BLANC|WHITE|ECRU|\d{1,5}))*)$',
  caseSensitive: false,
);

/// Reads the thread lists of a PDF.
class ThreadListReader {
  ThreadListReader(this.file, this.pages, this.grids);

  final PdfFile file;
  final List<PdfPage> pages;

  /// The charts on each page. What is in them isn't in a list.
  final List<List<Grid>> grids;

  late final List<List<Word>> words = [
    for (final (i, page) in pages.indexed)
      wordsOf(page, (m) => _isInChart(i, m.x, m.y)),
  ];

  /// Where a list shows exactly the same symbol, by the number of its look.
  final symbolAreas = <int, Area>{};

  bool _isInChart(int page, double x, double y) =>
      grids[page].any((grid) => grid.has(x, y));

  /// Finds the threads of [cells], which has [counts] squares of each look.
  List<ListedThread> read(CellMap cells, Map<int, int> counts) {
    final all = _codeColumns;
    final known = _knownSymbols(cells, counts, all);
    final columns = [
      for (final column in all)
        if (_isList(column, known)) column,
    ];
    if (columns.isEmpty) return const [];
    final symbols = _symbols(cells, counts, columns, known);
    final threads = _rows(columns, symbols);
    final others = _merged(_candidates(columns));
    for (final thread in threads) {
      thread.hasSymbol =
          thread.look != null ||
          others.any(
            (s) =>
                s.page == thread.page &&
                (s.area.y - thread.y).abs() < 5 &&
                s.area.right < thread.codes.first.left &&
                s.area.right > thread.codes.first.left - 120,
          );
    }
    for (final s in symbols) {
      final look = cells.looks[s.look];
      if (look.forms.contains(s.shape)) symbolAreas[s.look] = s.part;
    }
    _kinds(threads);
    _details(threads, counts);
    return threads;
  }

  // ---------------------------------------------------------------- numbers

  /// Thread numbers below each other, and other numbers that could be some.
  late final List<_Column> _codeColumns = _findColumns();

  /// What could be a symbol in a list, for looking at what goes wrong.
  List<Area> get candidateAreas => [
    for (final c in _merged(
      _candidates([
        for (final c in _codeColumns)
          if (c.words.length > 3) c,
      ]),
    ))
      c.part,
  ];

  /// The columns with numbers, for looking at what goes wrong.
  Iterable<String> describeColumns() => [
    for (final c in _codeColumns)
      'page ${c.page + 1} at ${c.words.first.left.round()}, '
          '${c.brand.label} ${c.share.toStringAsFixed(2)} '
          '${c.isNamed ? 'named ' : ''}${c.score.toStringAsFixed(2)}: '
          '${c.words.map((w) => w.codes.join('+')).join(' ')}',
  ];

  /// Whether these are the numbers of a thread list.
  bool _isList(_Column column, Set<_ListedSymbol> known) {
    final words = column.words;
    // Numbers of pages, for example.
    if (words.length < 3 &&
        !column.isNamed &&
        words.every((w) => w.codes.join().length < 2)) {
      return false;
    }
    // One of the symbols of the chart right before it is the best sign.
    final hits = words
        .where(
          (w) => known.any(
            (s) =>
                s.page == column.page &&
                (s.area.y - w.y).abs() < 5 &&
                s.area.right < w.left + 1 &&
                s.area.right > w.left - 60,
          ),
        )
        .length;
    column.score += hits / words.length;
    if (hits * 2 < words.length) {
      if (!column.isNamed && column.words.length < 3) return false;
      if (column.share < (column.isNamed ? .4 : .75)) return false;
    }
    return column.score >= .8;
  }

  List<_Column> _findColumns() {
    final result = <_Column>[];
    for (final (index, words) in words.indexed) {
      final found = <CodeWord>[];
      for (final (i, word) in words.indexed) {
        final match = _codePattern.firstMatch(word.text);
        if (match == null) continue;
        var brand = match[1] ?? '';
        final before = i > 0 ? words[i - 1] : null;
        final isNext =
            before != null &&
            (before.baseline - word.baseline).abs() < 1 &&
            word.left - before.right < word.size * 3;
        if (brand.isEmpty && isNext && ThreadBrand.named(before.text) != null) {
          brand = before.text;
        }
        // Each thread can also be a block of text, with the brand on top.
        Word? above;
        if (brand.isEmpty) {
          above = words
              .where(
                (w) =>
                    w.baseline < word.baseline - word.size * .8 &&
                    w.baseline > word.baseline - word.size * 1.8 &&
                    (w.left - word.left).abs() < 1.5 &&
                    ThreadBrand.named(w.text) != null &&
                    // Not the heading of a column.
                    words.any(
                      (o) =>
                          o != w &&
                          o.text == w.text &&
                          (o.left - w.left).abs() < 1.5,
                    ),
              )
              .firstOrNull;
          if (above != null) brand = above.text;
        }
        if (brand.isNotEmpty && ThreadBrand.named(brand) == null) {
          // Such as "count41" or "KRE-002".
          if (!word.text.contains('-') || brand.length > 4) continue;
        }
        final codes = match[2]!.split(RegExp('[+/&]'));
        final isName = !codes.any((c) => c.contains(RegExp(r'\d')));
        // "White" is also part of a name.
        if (isName && brand.isEmpty && word.text != word.text.toUpperCase()) {
          if (isNext && word.left - before.right < word.size) continue;
        }
        if (_isSize(words, i)) continue;
        // Such as "Copyright: 2022".
        if (isNext &&
            before.text.endsWith(':') &&
            ThreadBrand.named(before.text.replaceAll(':', '')) == null &&
            !_headings.any((h) => h.$1.hasMatch(before.text))) {
          continue;
        }
        // "DMC-3346 DMC-3347" and "DMC-3346 & DMC-3347" are blends.
        final last = found.lastOrNull;
        final isBlend = isNext && _and.hasMatch(before.text);
        // "DMC 3346 + DMC 3347" too.
        if (last != null &&
            isNext &&
            i > 2 &&
            brand == before.text &&
            brand == last.brand &&
            _and.hasMatch(words[i - 2].text) &&
            last.words.last == words[i - 3] &&
            before.left - words[i - 3].right < word.size * 3) {
          found.last = CodeWord(
            [...last.words, before, word],
            brand,
            [...last.codes, ...codes],
          );
          continue;
        }
        if (last != null &&
            isNext &&
            word.left - before.right < word.size &&
            (isBlend && i > 1 && last.words.last == words[i - 2] ||
                match[1] != null &&
                    last.brand.isNotEmpty &&
                    last.words.last == before)) {
          found.last = CodeWord(
            [...last.words, word],
            last.brand,
            [...last.codes, ...codes],
          );
          continue;
        }
        found.add(CodeWord([word], brand, codes, above: above));
      }
      // In one column if they start, end or are centred at the same place.
      final columns = <List<CodeWord>>[];
      final kinds = {
        for (final word in found)
          word: _headingOf(index, word)?.kind ?? ListKind.stitches,
      };
      for (final word in found) {
        final own = [
          for (final c in columns)
            if (kinds[c.first] == kinds[word] &&
                c.any((o) => _isBelow(o, word)))
              c,
        ];
        if (own.isEmpty) {
          columns.add([word]);
          continue;
        }
        for (final other in own.skip(1)) {
          own.first.addAll(other);
          columns.remove(other);
        }
        own.first.add(word);
      }
      columns.forEach(_sortByRow);
      columns.expand(_withoutGaps).toList().asMap().forEach((_, column) {
        final judged = _judge(index, column, kinds[column.first]!);
        if (judged != null) result.add(judged);
      });
    }
    return result;
  }

  static final _and = RegExp(r'^[&+/]$');

  /// Whether word [i] is a part of a text such as "84 x 84 stitches" or "in 12
  /// colours".
  static bool _isSize(List<Word> words, int i) {
    final word = words[i];
    String at(int step) {
      if (i + step < 0 || i + step >= words.length) return '';
      final other = words[i + step];
      final isNear =
          (other.baseline - word.baseline).abs() < 1 &&
          (other.left - word.right).abs() < word.size * 6;
      return isNear ? other.text.toLowerCase() : '';
    }

    bool isTimes(String text) => const {'x', '×', '*'}.contains(text);
    bool isNumber(String text) => int.tryParse(text) != null;
    return isTimes(at(1)) && isNumber(at(2)) ||
        isTimes(at(-1)) && i > 1 && isNumber(at(-2)) ||
        RegExp(r'^(stitch(es)?|colou?rs?|count|ct\.?|strands?|skeins?|mm)$')
            .hasMatch(at(1));
  }

  static bool _isBelow(CodeWord a, CodeWord b) =>
      (a.above == null) == (b.above == null) &&
      (a.words.first.size - b.words.first.size).abs() < 1 &&
      ((a.left - b.left).abs() < 2 ||
          (a.right - b.right).abs() < 2 ||
          (a.x - b.x).abs() < 1.5);

  static void _sortByRow(List<CodeWord> words) =>
      words.sort((a, b) => a.y.compareTo(b.y));

  /// Numbers far below the others belong to something else, such as a
  /// copyright.
  static Iterable<List<CodeWord>> _withoutGaps(List<CodeWord> words) sync* {
    var part = [words.first];
    for (final word in words.skip(1)) {
      if (word.y - part.last.y > word.words.first.size * 8) {
        yield part;
        part = [];
      }
      part.add(word);
    }
    yield part;
  }

  /// Whether these are thread numbers, and of which brand.
  _Column? _judge(int page, List<CodeWord> words, ListKind kind) {
    final top = words.map((w) => w.y).reduce(min);
    final left = words.map((w) => w.left).reduce(min);
    final right = words.map((w) => w.right).reduce(max);
    ThreadBrand? named;
    var score = .0;
    for (final w in words) {
      named ??= ThreadBrand.named(w.brand);
    }
    if (words.where((w) => w.brand.isNotEmpty).length * 2 > words.length) {
      score += 1;
    }
    final near = [
      for (final w in this.words[page])
        if (w.y < top + 40 && w.y > top - 45) w,
    ];
    for (final w in near) {
      if (w.y > top - 2) continue;
      if (w.right < left - 12 || w.left > right + 12) continue;
      final text = w.text.toLowerCase();
      final brand = ThreadBrand.named(text);
      if (brand != null) {
        named ??= brand;
        score += .6;
      }
      if (RegExp(r'^(number|num|no\.?|code|floss|n°)$').hasMatch(text)) {
        score += .3;
      }
      if (RegExp(
        '^(count|stitches|skeins?|strands?|qty|full|half|quarter|length)',
      ).hasMatch(text)) {
        // Not in a sentence, such as "use 2 strands".
        final isAlone = !near.any(
          (o) =>
              o != w &&
              (o.baseline - w.baseline).abs() < 1 &&
              o.left < w.right + w.size * .6 &&
              o.right > w.left - w.size * .6 &&
              !RegExp(r'^\W*$').hasMatch(o.text),
        );
        if (isAlone) score -= 1.5;
      }
    }
    final codes = [for (final w in words) ...w.codes];
    double known(ThreadBrand brand) =>
        codes.where((c) => brand.find(c) != null).length / codes.length;
    final brand =
        named ??
        ThreadBrand.guessed.reduce(
          (a, b) => known(b) > known(a) + (a.index == 0 ? .1 : 0) ? b : a,
        );
    final share = known(brand);
    score += share + (brand == ThreadBrand.dmc ? .2 : 0);
    // Numbers of a chart or a page are known threads now and then.
    // Each blend is one of its own, also if they share their threads.
    final distinct = {for (final w in words) w.codes.join('+').toLowerCase()};
    // The number of strands of each thread, for example.
    if (words.length > 3 && distinct.length < words.length * .5) return null;
    if (share == 0 || _isCounting(words)) return null;
    // Often there is only one thread for the lines.
    final heading = _headingOf(page, words.first);
    final isSection =
        kind != ListKind.stitches &&
        heading != null &&
        top - heading.y < words.first.words.first.size * 5;
    if (isSection) score += .8;
    // "DMC" can be above the whole list instead of above the numbers.
    if (named == null &&
        this.words[page].any(
          (w) => w.y < top && ThreadBrand.named(w.text) == brand,
        )) {
      score += .3;
    }
    return _Column(
      page,
      words,
      brand,
      score,
      share: share,
      isNamed: isSection || words.any((w) => w.brand.isNotEmpty),
    );
  }

  /// Such as 10, 20, 30: the numbers of the rows of a chart.
  static bool _isCounting(List<CodeWord> words) {
    if (words.length < 3) return false;
    final values = [
      for (final w in [...words]..sort((a, b) => a.y.compareTo(b.y)))
        int.tryParse(w.codes.first),
    ];
    final steps = <int>[
      for (var i = 1; i < values.length; i++)
        (values[i] ?? 0) - (values[i - 1] ?? 0),
    ];
    final same = steps.where((s) => s == steps.first).length;
    return steps.first != 0 && same >= steps.length * .8;
  }

  // ---------------------------------------------------------------- symbols

  /// The smallest box that a point is in, other than [not].
  static Box? _boxUnder(PdfPage page, double x, double y, [Box? not]) {
    Box? best;
    for (final b in page.boxes) {
      if (b == not || b.width > 45 || b.height > 45) continue;
      if (x < b.left || x > b.right || y < b.top || y > b.bottom) continue;
      if (not != null && b.width * b.height <= not.width * not.height) continue;
      if (best == null || b.width * b.height < best.width * best.height) {
        best = b;
      }
    }
    return best;
  }

  /// The inside of the box that a symbol is in, or null if there is none.
  Area? _insideBox(int page, double x, double y, double width, {Box? not}) {
    final box = _boxUnder(pages[page], x, y, not);
    if (box == null || box.width < width * .7) return null;
    final edge = box.width * .06;
    return Area(
      page,
      box.left + edge,
      box.top + edge,
      box.right - edge,
      box.bottom - edge,
    );
  }

  /// What stands before the numbers in [columns] and could be a symbol.
  List<_ListedSymbol> _candidates(List<_Column> columns) {
    final candidates = <_ListedSymbol>[];
    for (final (index, page) in pages.indexed) {
      final own = columns.where((c) => c.page == index);
      if (own.isEmpty) continue;
      // Only what is in one row with a thread number.
      bool isInRow(double y, double right) => own.any(
        (c) => c.words.any(
          (w) =>
              (w.y - y).abs() < 9 && w.left > right - 2 && w.left < right + 260,
        ),
      );
      final alone = {
        for (final word in words[index])
          if (word.marks.length == 1) word.marks.single,
      };
      for (final m in page.marks) {
        if (m.kind == MarkKind.char && !alone.contains(m)) continue;
        if (max(m.width, m.height) > 32 || max(m.width, m.height) < 1) continue;
        if (_isInChart(index, m.x, m.y) || !isInRow(m.y, m.right)) continue;
        candidates.add(
          _ListedSymbol(
            index,
            Area(index, m.left, m.top, m.right, m.bottom),
            shape: m.shape,
            color: m.color,
            part: _insideBox(index, m.x, m.y, m.width),
          ),
        );
      }
      for (final b in page.boxes) {
        if (max(b.width, b.height) > 45 || min(b.width, b.height) < 1) continue;
        if (_isInChart(index, b.x, b.y) || !isInRow(b.y, b.right)) continue;
        final under = _boxUnder(page, b.x, b.y, b);
        if (b.color == (under?.color ?? 0xffffff)) continue;
        // The background of a symbol.
        final inside = [
          for (final m in page.marks)
            if (m.kind != MarkKind.stroke &&
                m.x > b.left &&
                m.x < b.right &&
                m.y > b.top &&
                m.y < b.bottom)
              m,
        ];
        final hasBoxes = page.boxes.any(
          (o) =>
              o.color != b.color &&
              o.width * o.height < b.width * b.height * .8 &&
              o.left >= b.left - .1 &&
              o.top >= b.top - .1 &&
              o.right <= b.right + .1 &&
              o.bottom <= b.bottom + .1,
        );
        if (inside.isNotEmpty || hasBoxes) {
          // Some lists show four squares with the symbol as a sample.
          if (inside.length > 3 && (b.width / b.height - 1).abs() < .2) {
            candidates.add(
              _ListedSymbol(
                index,
                Area(index, b.left, b.top, b.right, b.bottom),
                part: Area(index, b.left, b.top, b.x, b.y),
                isSample: true,
              ),
            );
          }
          continue;
        }
        candidates.add(
          _ListedSymbol(
            index,
            Area(index, b.left, b.top, b.right, b.bottom),
            color: b.color,
            part: under == null
                ? null
                : _insideBox(index, b.x, b.y, b.width, not: b),
          ),
        );
      }
    }

    return candidates;
  }

  /// The letters, shapes and colours of the chart that are in a list too.
  Set<_ListedSymbol> _knownSymbols(
    CellMap cells,
    Map<int, int> counts,
    List<_Column> columns,
  ) {
    final byShape = <int, Look>{};
    final doubtful = <int>{};
    for (final look in cells.looks) {
      if (look.fill != null || !counts.containsKey(look.id)) continue;
      for (final shape in look.forms) {
        if (byShape.containsKey(shape)) doubtful.add(shape);
        byShape[shape] = look;
      }
    }
    byShape.removeWhere((shape, _) => doubtful.contains(shape));
    final byFill = <int, Look>{
      for (final look in cells.looks)
        if (look.fill != null) look.fill!: look,
    };
    final known = <_ListedSymbol>{};
    for (final c in _candidates(columns)) {
      final look = c.shape == null ? byFill[c.color] : byShape[c.shape];
      if (look != null) known.add(c..look = look.id);
    }
    // Knots and beads with the symbol of their thread.
    for (final (index, page) in pages.indexed) {
      if (!columns.any((c) => c.page == index)) continue;
      for (final o in ornamentsOn(page, file.shapes)) {
        final look = byShape[o.shape];
        if (look == null || _isInChart(index, o.disc.x, o.disc.y)) continue;
        known.add(
          _ListedSymbol(index, o.areaOn(index), shape: o.shape)..look = look.id,
        );
      }
    }
    for (final s in known) {
      // Drawn shapes and colours can be nearly the same as others.
      s.isExact = cells.looks[s.look].isLetter;
    }
    // What stands before many threads is decoration, such as a frame.
    final uses = <(int look, int page), int>{};
    for (final s in known) {
      uses[(s.look, s.page)] = (uses[(s.look, s.page)] ?? 0) + 1;
    }
    known.removeWhere((s) => uses[(s.look, s.page)]! > 4);
    return known;
  }

  /// Where the lists show the symbols of the chart: those in [known], and what
  /// looks the same as the others.
  List<_ListedSymbol> _symbols(
    CellMap cells,
    Map<int, int> counts,
    List<_Column> columns,
    Set<_ListedSymbol> known,
  ) {
    final places = [
      for (final s in known)
        if (columns.any((c) => c.page == s.page)) s,
    ];
    final matched = {for (final s in places) s.look};
    final taken = <_ListedSymbol>{};
    final open = [
      for (final look in cells.looks)
        if (!matched.contains(look.id) &&
            look.samples.isNotEmpty &&
            (counts[look.id] ?? 0) > 0)
          look,
    ];
    if (open.isEmpty) return places;
    final free = _merged([
      for (final c in _candidates(columns))
        if (!places.any(
          (s) =>
              s.page == c.page &&
              s.area.left < c.area.right &&
              s.area.right > c.area.left &&
              s.area.top < c.area.bottom &&
              s.area.bottom > c.area.top,
        ))
          c,
    ]);
    final squares = {for (final look in open) ...look.squares.take(3)};
    final drawn = {
      ...drawAreas(file, [
        for (final look in open) look.samples.first,
        for (final c in free) c.part,
      ], 48),
      ...drawAreas(file, squares, 48, edge: -.09),
    };
    final pictures = {
      for (final MapEntry(:key, :value) in drawn.entries)
        key: SymbolPicture.of(value, isSquare: squares.contains(key)),
    };
    final behind = {
      for (final c in free)
        c: _boxUnder(pages[c.page], c.part.x, c.part.y)?.color ?? 0xffffff,
    };
    final pairs = <(double, Look, _ListedSymbol)>[];
    for (final look in open) {
      final background = look.background;
      final own = [
        for (final area in [look.samples.first, ...look.squares.take(3)])
          ?pictures[area],
      ];
      for (final c in free) {
        final there = pictures[c.part];
        if (there == null) continue;
        // A sample of the colour of the thread.
        if (there.isSolid && !_isLike(c.color ?? 0, look.ink)) continue;
        final color = behind[c]!;
        final more = color == 0xffffff || background == 0xffffff
            ? 0
            : _isLike(color, background)
            ? .2
            : -.2;
        final least = max(.5, .62 - more);
        var best = .0;
        for (final p in own) {
          if (p.likenessAtMost(there) < least) continue;
          best = max(best, p.likeness(there));
        }
        if (best >= .5 && best + more > .62) pairs.add((best + more, look, c));
      }
    }
    pairs.sort((a, b) => b.$1.compareTo(a.$1));
    final usedLooks = <int, double>{};
    final usedOn = <(int look, int page)>{};
    for (final isAgain in [false, true]) {
      for (final (score, look, c) in pairs) {
        if (taken.contains(c)) continue;
        final used = usedLooks[look.id];
        if (used != null) {
          // The same list can be there twice, on two pages.
          if (!isAgain || score < used - .05) continue;
          if (usedOn.contains((look.id, c.page))) continue;
        }
        usedLooks[look.id] ??= score;
        usedOn.add((look.id, c.page));
        taken.add(c);
        places.add(c..look = look.id);
      }
    }

    // The colour behind it, if there is only one left with that colour.
    final byColor = <int, List<Look>>{};
    for (final look in open) {
      if (usedLooks.containsKey(look.id) || look.background == 0xffffff) {
        continue;
      }
      (byColor[look.background] ??= []).add(look);
    }
    byColor.forEach((color, looks) {
      if (looks.length > 1) return;
      final same = [
        for (final c in free)
          if (!taken.contains(c) && _isLike(behind[c]!, color)) c,
      ];
      if (same.length != 1 || !taken.add(same.single)) return;
      places.add(same.single..look = looks.single.id);
    });
    return places;
  }

  static bool _isLike(int a, int b) =>
      ((a >> 16) - (b >> 16)).abs() < 12 &&
      ((a >> 8 & 0xff) - (b >> 8 & 0xff)).abs() < 12 &&
      ((a & 0xff) - (b & 0xff)).abs() < 12;

  /// Pieces that touch each other are one symbol.
  static List<_ListedSymbol> _merged(List<_ListedSymbol> all) {
    final result = <_ListedSymbol>[];
    for (final c in all) {
      final i = result.indexWhere((o) {
        if (o.page != c.page || o.isSample || c.isSample) return false;
        if (o.isInBox != c.isInBox) return false;
        final room = o.isInBox ? .0 : 1.2;
        return c.part.left < o.part.right + room &&
            c.part.right > o.part.left - room &&
            c.part.top < o.part.bottom + room &&
            c.part.bottom > o.part.top - room;
      });
      if (i < 0) {
        result.add(c);
      } else {
        final part = result[i].part.around(c.part);
        result[i] = _ListedSymbol(
          c.page,
          part,
          part: c.isInBox ? part : null,
          color: c.color,
        );
      }
    }
    return [
      for (final c in result)
        c.isInBox && !c.isSample
            ? _ListedSymbol(c.page, c.part, part: c.part, color: c.color)
            : c,
    ];
  }

  // ------------------------------------------------------------------- rows

  List<ListedThread> _rows(List<_Column> columns, List<_ListedSymbol> symbols) {
    final threads = <ListedThread>[];
    for (var page = 0; page < pages.length; page++) {
      final own = columns.where((c) => c.page == page).toList();
      if (own.isEmpty) continue;
      // Symbols below each other. Elsewhere in a text they mean nothing.
      final symbolColumns = <List<_ListedSymbol>>[];
      for (final s in symbols.where((s) => s.page == page)) {
        final column = symbolColumns.where(
          (c) => c.any((o) => (o.area.x - s.area.x).abs() < 3),
        );
        column.isEmpty ? symbolColumns.add([s]) : column.first.add(s);
      }
      symbolColumns.sort((a, b) => a.first.area.x.compareTo(b.first.area.x));

      final used = <_Column>{};
      final taken = <_ListedSymbol>{};
      // The surest first: next to DMC numbers there can be those of Anchor.
      own.sort((a, b) => b.score.compareTo(a.score));
      for (final column in own) {
        final x = column.words.map((w) => w.left).reduce(min);
        // The symbols in the rows of this list. Others can be above or below.
        final groups = [
          for (final group in symbolColumns)
            if (group.first.area.x < x && group.first.area.x > x - 320)
              [
                for (final s in group)
                  if (!taken.contains(s) &&
                      column.words.any((w) => (w.y - s.area.y).abs() < 7))
                    s,
              ],
        ];
        if (groups.isEmpty) continue;
        final most = groups.map((g) => g.length).reduce(max);
        if (most == 0) continue;
        // The nearest, because there can be another list on the left.
        final group = groups.lastWhere((g) => g.length >= most * .8);
        // A list can show the symbols twice, with and without colour, and not all
        // were found in both.
        final others = [
          for (final other in groups)
            for (final s in other)
              if (!group.any((o) => (o.area.y - s.area.y).abs() < 4) &&
                  !own.any(
                    (c) =>
                        c != column &&
                        c.brand == column.brand &&
                        c.words.first.left > s.area.right &&
                        c.words.first.left < x,
                  ))
                s,
        ];
        used.add(column);
        taken
          ..addAll(group)
          ..addAll(others);
        threads.addAll(_pair(column, [...group, ...others]));
      }
      // Lists of lines have no symbols.
      for (final column in own) {
        if (used.contains(column)) continue;
        // More threads for lines or knots can be in the same row.
        final isSection = column.words.every(
          (w) =>
              (_headingOf(page, w)?.kind ?? ListKind.stitches) !=
                  ListKind.stitches &&
              w.codes.join().length > 2,
        );
        final isBeside =
            !isSection &&
            own.any(
              (o) =>
                  o != column &&
                  (used.contains(o) || o.score > column.score) &&
                  (column.words.first.x > o.words.first.x ||
                      // Symbols can be digits.
                      column.words.every((w) => w.codes.join().length == 1)) &&
                  column.words
                              .where(
                                (w) =>
                                    o.words.any((v) => (v.y - w.y).abs() < 4),
                              )
                              .length *
                          2 >
                      column.words.length,
            );
        // A symbol can be a number too.
        final isAlone =
            !column.isNamed && column.words.length < 3 && threads.isNotEmpty;
        if (!isBeside && !isAlone) threads.addAll(_pair(column, const []));
      }
    }
    return threads;
  }

  /// Gives each number the symbol that is next to it.
  List<ListedThread> _pair(_Column column, List<_ListedSymbol> symbols) {
    final words = [...column.words]..sort((a, b) => a.y.compareTo(b.y));
    final gaps = [
      for (var i = 1; i < words.length; i++)
        if (words[i].y - words[i - 1].y > 1) words[i].y - words[i - 1].y,
    ]..sort();
    final pitch = gaps.isEmpty ? 14.0 : gaps[gaps.length ~/ 3];
    final bySymbol = <_ListedSymbol, List<CodeWord>>{};
    final lonely = <CodeWord>[];
    for (final word in words) {
      _ListedSymbol? nearest;
      for (final s in symbols) {
        if (nearest == null ||
            (s.area.y - word.y).abs() < (nearest.area.y - word.y).abs()) {
          nearest = s;
        }
      }
      if (nearest == null ||
          (nearest.area.y - word.y).abs() > max(pitch * .72, 3)) {
        lonely.add(word);
      } else {
        (bySymbol[nearest] ??= []).add(word);
      }
    }
    return [
      for (final MapEntry(key: symbol, value: words) in bySymbol.entries)
        if (words.length == 2 && (words[0].y - words[1].y).abs() > 1 ||
            words.length == 1)
          ListedThread(words, brand: column.brand)
            ..look = symbol.look
            ..isExact = symbol.isExact
        else
          for (final word in words)
            ListedThread([word], brand: column.brand)
              ..look = symbol.look
              ..isExact = symbol.isExact,
      for (final word in lonely) ListedThread([word], brand: column.brand),
    ];
  }

  // ---------------------------------------------------------------- details

  static final _headings = [
    (RegExp(r'french|knots?\b|\bnodin', caseSensitive: false), ListKind.knots),
    (RegExp(r'\bbeads?\b|\bperlin', caseSensitive: false), ListKind.beads),
    (
      RegExp(
        r'back\s?-?stitch|outline|punto\s(scritto|indietro)',
        caseSensitive: false,
      ),
      ListKind.lines,
    ),
    (
      RegExp(r'(quarter|1/4|¼)\s?-?(cross\s?)?stitch', caseSensitive: false),
      ListKind.quarters,
    ),
    (
      RegExp(r'(half|1/2|½)\s?-?(cross\s?)?stitch', caseSensitive: false),
      ListKind.halves,
    ),
    (
      RegExp(r'cross\s?-?stitch|full\s?stitch|legend', caseSensitive: false),
      ListKind.stitches,
    ),
  ];

  /// The headings above the parts of the lists.
  late final List<_Heading> _allHeadings = [
    for (final (page, words) in words.indexed) ..._headingsOn(page, words),
  ];

  static Iterable<_Heading> _headingsOn(int page, List<Word> words) sync* {
    for (var i = 0; i < words.length;) {
      var j = i + 1;
      while (j < words.length &&
          (words[j].baseline - words[i].baseline).abs() < 1 &&
          words[j].left - words[j - 1].right < words[j].size) {
        j++;
      }
      final text = words.sublist(i, j).map((w) => w.text).join(' ');
      // A sentence isn't a heading.
      if (text.length < 60) {
        for (final (pattern, kind) in _headings) {
          if (!pattern.hasMatch(text)) continue;
          yield _Heading(page, words[i].left, words[i].y, kind);
          break;
        }
      }
      i = j;
    }
  }

  /// Whether the list has a column for ¼ stitches, as those of Pattern Maker.
  late final bool hasQuarters = words.any(
    (words) => words.any(
      (w) =>
          w.text == 'Quarter' &&
          words.any(
            (o) =>
                (o.baseline - w.baseline).abs() < 1 &&
                (o.text == 'Half' || o.text == 'Petite'),
          ),
    ),
  );

  /// The heading that a thread number is under, or right after.
  _Heading? _headingOf(int page, CodeWord code) {
    final own = _headingAbove(page, code.left, code.y);
    if (own != null) return own;
    // There can be several threads in a row, and the heading is only above the
    // first.
    final before = [
      for (final w in words[page])
        if ((w.baseline - code.words.last.baseline).abs() < 1 &&
            w.right < code.left &&
            _codePattern.hasMatch(w.text))
          w,
    ];
    return before.isEmpty
        ? null
        : _headingAbove(page, before.first.left, code.y);
  }

  _Heading? _headingAbove(int page, double left, double y) {
    _Heading? nearest;
    for (final h in _allHeadings) {
      if (h.page != page) continue;
      final isBefore = (h.y - y).abs() < 2 && h.x < left - 5;
      final isAbove = h.y < y - 2 && h.x < left + 40 && h.x > left - 230;
      if (!isBefore && !isAbove) continue;
      if (nearest == null || h.y >= nearest.y) nearest = h;
    }
    return nearest;
  }

  void _kinds(List<ListedThread> threads) {
    for (final thread in threads) {
      final heading = _headingOf(thread.page, thread.codes.first);
      if (heading != null) thread.kind = heading.kind;
    }
  }

  void _details(List<ListedThread> threads, Map<int, int> counts) {
    // The numbers of each thread, with how far they are from its code.
    final numbers = <ListedThread, List<_Number>>{};
    for (final thread in threads) {
      final code = thread.codes.last;
      if (code.above != null) {
        numbers[thread] = _blockDetails(thread, threads);
        continue;
      }
      final row = [
        for (final w in words[thread.page])
          if ((w.y - code.y).abs() < 3 ||
              thread.codes.length > 1 && (w.y - thread.y).abs() < 3)
            w,
      ]..sort((a, b) => a.left.compareTo(b.left));
      thread.name = _nameAfter(code, row);
      for (final (i, w) in row.indexed) {
        // "(1+1)" for a blend, and "use 2 strands".
        final each = RegExp(r'^\((\d)\+(\d)\)$').firstMatch(w.text);
        if (each != null) {
          thread.strands ??= int.parse(each[1]!) + int.parse(each[2]!);
        }
        if (i > 0 && w.text.toLowerCase().startsWith('strand')) {
          thread.strands ??= int.tryParse(row[i - 1].text);
        }
        final strands = RegExp(r'^[\[(]?(\d)[\])]?$').firstMatch(w.text);
        if (strands == null || w.left > code.left && w.left < code.right) {
          continue;
        }
        final isMarked = w.text.length == 3 || _isUnder(w, 'strand');
        if (isMarked && (w.left - code.left).abs() < 160) {
          final value = int.parse(strands[1]!);
          if (value > 0 && value < 9) thread.strands ??= value;
        }
      }
      thread.line = _lineBefore(thread);
      if (thread.kind == ListKind.beads) thread.millimetres = _sizeIn(row);
      numbers[thread] = [
        for (final w in row)
          if (!code.words.contains(w))
            if (int.tryParse(
                  w.text.replaceAll(RegExp("[()]|[,.'](?=\\d{3})"), ''),
                )
                case final value?)
              _Number((w.x - code.x) / 12, value, w),
      ];
    }
    _printedCounts(threads, numbers, counts);
    _matchByCount(threads, counts);
  }

  /// If the list says how many stitches there are of each thread, that also
  /// tells which symbol belongs to the threads that are left.
  static void _matchByCount(List<ListedThread> threads, Map<int, int> counts) {
    final right = threads.where(
      (t) => t.printed != null && t.printed == counts[t.look],
    );
    if (right.length < 3) return;
    // Part stitches can be a part of what is printed, so a number that isn't
    // the same says little if the symbol is.
    final matched = {
      for (final t in right) t.look,
      for (final t in threads)
        if (t.isExact) t.look,
    };
    final looks = <int, int>{}, rows = <int, List<ListedThread>>{};
    counts.forEach((look, n) {
      if (!matched.contains(look)) looks[n] = looks.containsKey(n) ? -1 : look;
    });
    for (final t in threads) {
      if (t.isExact || t.printed == null) continue;
      if (t.printed == counts[t.look]) continue;
      // A low number can be the same by chance.
      if (t.printed! > 9 || right.length > threads.length * .8) {
        (rows[t.printed!] ??= []).add(t);
      }
    }
    rows.forEach((n, rows) {
      final look = looks[n];
      if (look == null || look < 0 || rows.length > 1) return;
      for (final t in threads) {
        if (t.look == look) t.look = null;
      }
      rows.single.look = look;
    });
  }

  /// Reads the lines below the code: a name, the strands and other numbers.
  List<_Number> _blockDetails(ListedThread thread, List<ListedThread> all) {
    final code = thread.codes.last;
    final end = [
      for (final other in all)
        if (other.page == thread.page &&
            other.y > thread.y + 1 &&
            (other.codes.last.left - code.left).abs() < 3)
          other.codes.first.above?.y ?? other.y,
    ].fold(code.words.last.y + code.words.last.size * 9, min);
    final lines = <List<Word>>[];
    for (final w in words[thread.page]) {
      if (w.y < code.words.last.y + 2 || w.y > end - 2) continue;
      if (w.left < code.left - 2 || w.left > code.left + 200) continue;
      if (lines.isNotEmpty &&
          (lines.last.first.baseline - w.baseline).abs() < 1) {
        lines.last.add(w);
      } else {
        lines.add([w]);
      }
    }
    final numbers = <_Number>[];
    for (final (i, line) in lines.indexed) {
      line.sort((a, b) => a.left.compareTo(b.left));
      final text = line.map((w) => w.text).join(' ');
      final value = int.tryParse(text);
      if (value == null) {
        if (thread.name.isEmpty) thread.name = text;
        continue;
      }
      if (value > 0 && value < 9) thread.strands ??= value;
      numbers.add(_Number(100 + i * 4, value));
    }
    return numbers;
  }

  /// The size of a bead, from a text such as “Bead, 2.5 mm”.
  static double? _sizeIn(List<Word> row) {
    final text = row.map((w) => w.text).join(' ');
    final match = RegExp(r'(\d+(?:[.,]\d+)?) ?mm\b').firstMatch(text);
    final size = double.tryParse(match?[1]!.replaceAll(',', '.') ?? '');
    return size != null && size > 0 && size < 100 ? size : null;
  }

  bool _isUnder(Word word, String heading) => words[word.page].any(
    (w) =>
        w.y < word.y &&
        w.right > word.left - 8 &&
        w.left < word.right + 8 &&
        w.text.toLowerCase().contains(heading),
  );

  static String _nameAfter(CodeWord code, List<Word> row) {
    final parts = <String>[];
    var end = code.right;
    for (final w in row) {
      if (w.left < code.right) continue;
      if (w.left - end > w.size * (parts.isEmpty ? 14 : 1.2)) break;
      end = w.right;
      if (parts.isEmpty && !w.text.contains(RegExp(r'\p{L}', unicode: true))) {
        continue;
      }
      parts.add(w.text);
    }
    return parts.join(' ');
  }

  /// The piece of line that a list shows for a thread.
  LineLook? _lineBefore(ListedThread thread) {
    final code = thread.codes.first;
    final pieces = [
      for (final s in pages[thread.page].strokes)
        if ((s.y1 - s.y2).abs() < .5 &&
            (s.y1 - code.y).abs() < 3.2 &&
            (s.x1 - s.x2).abs() > 5 &&
            (s.x1 - s.x2).abs() < 90 &&
            min(s.x1, s.x2) > code.left - 160 &&
            max(s.x1, s.x2) < code.left + 1)
          s,
    ];
    if (pieces.isNotEmpty) {
      // The nearest, if there is one of the thread before it in the same row.
      final last = pieces.map((s) => max(s.x1, s.x2)).reduce(max);
      return lookOfLine([
        for (final s in pieces)
          if (max(s.x1, s.x2) > last - 40) s,
      ]);
    }
    for (final w in words[thread.page]) {
      if ((w.y - code.y).abs() < 4 &&
          w.right < code.left &&
          w.right > code.left - 60 &&
          RegExp(r'^[-–—_]+$').hasMatch(w.text)) {
        return LineLook([w.marks.first.color], 1, '');
      }
    }
    return null;
  }

  /// If the numbers of one column of the list are mostly those of the chart,
  /// they are the number of stitches.
  static void _printedCounts(
    List<ListedThread> threads,
    Map<ListedThread, List<_Number>> numbers,
    Map<int, int> counts,
  ) {
    // How far they are from the thread number.
    final offsets = <int, int>{};

    for (final thread in threads) {
      final count = counts[thread.look];
      if (count == null || thread.kind != ListKind.stitches) continue;
      for (final _Number(:offset, :value) in numbers[thread]!) {
        if (value != count) continue;
        final key = offset.round();
        offsets[key] = (offsets[key] ?? 0) + 1;
      }
    }
    if (offsets.isEmpty) return;
    final best = offsets.entries.reduce((a, b) => b.value > a.value ? b : a);
    if (best.value < 2 && threads.length > 2) return;
    final column = <Word>[];
    for (final thread in threads) {
      for (final _Number(:offset, :value, :word) in numbers[thread]!) {
        final isThere = (offset - best.key).abs() < 1.6;
        if (!isThere || value >= 1000000) continue;
        thread.printed = value;
        if (word != null && thread.kind == ListKind.stitches) column.add(word);
      }
    }
    // The numbers of a blend are longer, so its count is further from their
    // middle. But all counts are below each other.
    for (final thread in threads) {
      if (thread.printed != null || thread.kind != ListKind.stitches) continue;
      for (final _Number(:value, :word) in numbers[thread]!) {
        if (word == null || value >= 1000000) continue;
        if (word.left < thread.codes.last.right) continue;
        final isBelow = column.any(
          (o) =>
              o.page == word.page &&
              ((o.right - word.right).abs() < 1 || (o.x - word.x).abs() < 1),
        );
        if (isBelow) thread.printed = value;
      }
    }
  }
}

/// A number in the row of a thread.
class _Number {
  const _Number(this.offset, this.value, [this.word]);

  /// How far it is from the thread number.
  final double offset;
  final int value;
  final Word? word;
}

/// Lines on top of each other are one, such as a white one on a blue one.
LineLook lookOfLine(List<Stroke> pieces) {
  final byWidth = [...pieces]..sort((a, b) => b.width.compareTo(a.width));
  final colors = <int>[];
  for (final s in byWidth) {
    if (!colors.contains(s.color)) colors.add(s.color);
  }
  return LineLook(colors, byWidth.first.width, byWidth.first.dash);
}

class _Column {
  _Column(
    this.page,
    this.words,
    this.brand,
    this.score, {
    required this.share,
    required this.isNamed,
  });

  final int page;
  final List<CodeWord> words;
  final ThreadBrand brand;

  /// How sure it is.
  double score;

  /// How many of the numbers are threads of the brand, from 0 to 1.
  final double share;

  /// The brand is written with the numbers.
  final bool isNamed;
}

class _Heading {
  const _Heading(this.page, this.x, this.y, this.kind);

  final int page;

  /// Where it starts, and the middle of its line.
  final double x, y;
  final ListKind kind;
}

class _ListedSymbol {
  _ListedSymbol(
    this.page,
    this.area, {
    this.shape,
    this.color,
    Area? part,
    this.isSample = false,
  }) : part = part ?? area,
       isInBox = part != null;

  final int page;
  final Area area;

  /// What to compare with the symbols of the chart.
  final Area part;
  final int? shape, color;

  /// It has a frame or a colour behind it.
  final bool isInBox;

  /// Shows some squares instead of a symbol.
  final bool isSample;
  int look = -1;

  /// See [ListedThread.isExact].
  bool isExact = false;
}

extension on Area {
  double get x => (left + right) / 2;
  double get y => (top + bottom) / 2;
}
