import 'dart:math';

import 'cells.dart';
import 'pdf_file.dart';
import 'pictures.dart';

/// Gives squares that look the same the same look.
///
/// Some programs draw a symbol in pieces, each at a slightly other place or in
/// another size in each square. The shapes differ then, but the picture
/// doesn't.
void uniteLooks(CellMap cells, PdfFile file) {
  bool hasPieces(Look look) => look.shapes.length > 1;
  final isColored = _splitByColor(cells);
  final counts = <int, int>{};
  for (final look in cells.whole.values) {
    counts[look] = (counts[look] ?? 0) + 1;
  }
  final looks = [
    for (final look in cells.looks)
      if (look.squares.isNotEmpty && counts.containsKey(look.id)) look,
  ];
  if (looks.every((look) => look.isLetter)) return;
  final pieces = {
    for (final look in looks)
      if (hasPieces(look)) ...look.shapes,
  };
  gatherSamples(looks);
  // The most common are the most complete.
  looks.sort((a, b) => counts[b.id]! - counts[a.id]!);

  final squares = {
    for (final look in looks) look: look.squares.take(3).toList(),
  };
  final drawn = drawAreas(
    file,
    {for (final two in squares.values) ...two},
    48,
    edge: -.09,
  );
  final pictures = {
    for (final MapEntry(key: look, value: two) in squares.entries)
      look: [
        for (final s in two)
          ?SymbolPicture.of(drawn[s]!, isSquare: true, isWhole: true),
      ],
  };

  final backgrounds = {for (final look in looks) look: look.background};
  final kept = <Look>[];
  final into = <int, int>{};
  for (final look in looks) {
    final background = backgrounds[look]!;
    // Only whole shapes can be told apart by the shape alone.
    final isLoose = look.shapes.any(pieces.contains);
    Look? same;
    var best = .0;
    for (final other in kept) {
      if (look.isLetter && other.isLetter) continue;
      if (backgrounds[other] != background) continue;
      final least = isColored && background != 0xffffff
          ? .45
          : !isLoose && !other.shapes.any(pieces.contains)
          ? (background == 0xffffff && (look.ink == 0 || look.ink != other.ink)
                ? 1
                : .92)
          : background == 0xffffff
          ? .8
          : .6;
      for (final a in pictures[look]!) {
        for (final b in pictures[other]!) {
          final likeness = a.likenessMoved(b);
          if (likeness > least && likeness > best) {
            (same, best) = (other, likeness);
          }
        }
      }
    }
    if (same == null) {
      kept.add(look);
    } else {
      into[look.id] = same.id;
      same.shapes.addAll(look.shapes);
      same.forms.addAll(look.forms);
      look.inks.forEach(
        (ink, n) => same!.inks[ink] = (same.inks[ink] ?? 0) + n,
      );
      look.backgrounds.forEach(
        (color, n) =>
            same!.backgrounds[color] = (same.backgrounds[color] ?? 0) + n,
      );
    }
  }
  if (isColored) {
    // A symbol can be drawn as one line through many squares, so that only the
    // colour is found in some of them.
    final byColor = <int, List<int>>{};
    for (final look in kept) {
      (byColor[backgrounds[look]!] ??= []).add(look.id);
    }
    for (final look in cells.looks) {
      if (look.fill == null || look.fill == 0xffffff) continue;
      final same = byColor[look.fill];
      if (same != null && same.length == 1) into[look.id] = same.single;
    }
  }
  cells.whole.updateAll((_, look) => into[look] ?? look);
}

/// Puts samples first that are near those of other [looks], because each part of
/// a page that has to be drawn takes time.
void gatherSamples(List<Look> looks) {
  const wanted = 3;
  final byTile = <PictureTile, Map<Look, List<int>>>{};
  for (final look in looks) {
    for (final (i, square) in look.squares.indexed) {
      ((byTile[tileOf(square, 48, edge: -.09)] ??= {})[look] ??= []).add(i);
    }
  }
  final chosen = {for (final look in looks) look: <int>[]};
  int useOf(Map<Look, List<int>> tile) {
    var use = 0;
    tile.forEach((look, own) {
      // The first one matters most.
      final open = wanted - chosen[look]!.length;
      use += min(open, own.length) + (open == wanted ? wanted : 0);
    });
    return use;
  }

  while (byTile.isNotEmpty) {
    PictureTile? best;
    var most = 0;
    byTile.forEach((tile, own) {
      final use = useOf(own);
      if (use > most) (best, most) = (tile, use);
    });
    if (best == null) break;
    byTile.remove(best)!.forEach((look, own) {
      final have = chosen[look]!;
      have.addAll(own.take(max(0, wanted - have.length)));
    });
  }
  for (final MapEntry(key: look, value: first) in chosen.entries) {
    final squares = [for (final i in first) look.squares[i]];
    final samples = [for (final i in first) look.samples[i]];
    look.squares
      ..clear()
      ..addAll(squares);
    look.samples
      ..clear()
      ..addAll(samples);
  }
}

/// If nearly each symbol has its own colour behind it, the same piece on
/// another colour is another symbol. Returns whether that is so.
bool _splitByColor(CellMap cells) {
  final seen = <int, Map<int, List<(int, int)>>>{};
  cells.whole.forEach((cell, look) {
    if (cells.looks[look].fill != null) return;
    ((seen[look] ??= {})[cells.fills[cell] ?? 0xffffff] ??= []).add(cell);
  });
  // Not if there are only a few colours, such as grey for each second ten.
  final counts = <int, int>{};
  for (final cell in cells.whole.keys) {
    final color = cells.fills[cell] ?? 0xffffff;
    counts[color] = (counts[color] ?? 0) + 1;
  }
  final white = counts.remove(0xffffff) ?? 0;
  if (white > cells.whole.length * .2) return false;
  if (counts.values.where((n) => n > 4).length < 6) return false;

  seen.forEach((id, byColor) {
    final look = cells.looks[id];
    if (look.isLetter || byColor.length < 2) return;
    final most = byColor.values.map((c) => c.length).reduce(max);
    byColor.forEach((color, own) {
      if (own.length == most || color == 0xffffff) return;
      final next = Look(cells.looks.length, look.name, {...look.shapes}, [])
        ..backgrounds[color] = own.length
        ..inks.addAll(look.inks);
      for (final cell in own) {
        cells.whole[cell] = next.id;
        if (next.squares.length < 40) {
          final square = cells.squares[cell];
          if (square != null) {
            next.samples.add(square);
            next.squares.add(square);
          }
        }
      }
      look.backgrounds.remove(color);
      cells.looks.add(next);
    });
    // Its samples can be of the others.
    final own = byColor.values.firstWhere((c) => c.length == most);
    look.samples.clear();
    look.squares.clear();
    for (final cell in _spread(own)) {
      final square = cells.squares[cell];
      if (square == null) continue;
      look.samples.add(square);
      look.squares.add(square);
    }
  });
  return true;
}

/// Not more than 40, from everywhere.
Iterable<T> _spread<T>(List<T> all) => all.length <= 40
    ? all
    : [for (var i = 0; i < 40; i++) all[i * all.length ~/ 40]];
