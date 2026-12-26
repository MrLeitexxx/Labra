import 'chart.dart';
import 'marks.dart';
import 'palette.dart';
import 'stitches.dart';
import 'thread_lists.dart';

/// How someone stitches, which decides how much thread it takes.
class StitchingStyle {
  const StitchingStyle({
    required this.countPerInch,
    this.strands,
    this.lineStrands,
  });

  /// Stitches per inch. Over two threads of a fine fabric, that is half the
  /// count of the fabric.
  final double countPerInch;

  /// For crosses and for backstitch. Null for what the pattern says, or
  /// otherwise [usualStrands] and [usualLineStrands].
  final int? strands, lineStrands;

  static const usualStrands = 2, usualLineStrands = 1;
}

/// How much of a thread, or how many beads, a chart takes.
class ThreadNeed {
  ThreadNeed._(this.thread, this.color, this.number);

  /// Null for a colour without a known thread.
  final Thread? thread;

  /// How it looks, written as `0xRRGGBB`.
  final int color;

  /// Where it's first in the palette, counted from 1.
  final int number;

  /// In metres of a single strand, for everything and for what isn't done.
  double metres = 0, metresLeft = 0;

  /// Beads, sequins and buttons. If there are any, this isn't a thread.
  int beads = 0, beadsLeft = 0;

  double get _skein => _skeinOf(thread);

  /// Skeins to buy, for everything and for what isn't done.
  int get skeins => (metres / _skein).ceil();
  int get skeinsLeft => (metresLeft / _skein).ceil();

  /// The same without rounding.
  double get exactSkeins => metres / _skein;
}

/// How long the thread of each kind of stitch is, as many times the side of a
/// square.
///
/// The thread of a cross itself is 4.8 sides: two diagonals in front, and two
/// sides at the back. The way to the next one, the ends and the rest in the
/// needle come on top. In the one trial that I found, a skein was enough for
/// 1,650 to 1,850 crosses with two strands on 14 count, which is about 8
/// sides. A careful table for planning says 1,050 to 1,200, or 12 sides.
/// Running out is worse than having some left, so this is in between, and
/// gives 1,323.
const _cross = 10.0, _backstitch = 5.0;

/// In metres. A knot hardly depends on the fabric.
const _knot = 0.05;

double _partLength(PartKind kind) => switch (kind) {
  PartKind.quarter => 3,
  PartKind.half || PartKind.petite => 5,
  PartKind.threeQuarter => 8,
};

/// What to buy for the chart of [marks]. The same thread is only there once,
/// also if it has several symbols or is a part of blends.
List<ThreadNeed> needsOf(Marks marks, StitchingStyle style) {
  final chart = marks.chart, palette = chart.palette;
  // In sides of a square, for one strand.
  final crosses = List.filled(palette.length, 0.0);
  final crossesLeft = List.filled(palette.length, 0.0);
  final counts = marks.counts;
  for (final (i, ColorCount(:all, :done)) in counts.indexed) {
    crosses[i] = all.full * _cross;
    crossesLeft[i] = (all.full - done.full) * _cross;
  }
  for (final (i, part) in chart.parts.indexed) {
    final length = _partLength(part.kind);
    crosses[part.color - 1] += length;
    if (!marks.isDone(chart.firstPart + i)) {
      crossesLeft[part.color - 1] += length;
    }
  }

  final needs = <String, ThreadNeed>{};
  ThreadNeed need(int i, Thread? thread, {bool isBead = false}) {
    // Those of a blend look different from their mix.
    final isMixed = thread != null && palette[i].threads.length > 1;
    final known = isMixed
        ? ThreadBrand.named(thread.brand)?.find(thread.code)
        : null;
    final key = thread == null
        ? '#$i $isBead'
        : '${thread.fullCode.toLowerCase()} $isBead';
    return needs[key] ??= ThreadNeed._(
      thread,
      known?.color ?? palette[i].color,
      i + 1,
    );
  }

  final side = 0.0254 / style.countPerInch;
  for (final (i, color) in palette.indexed) {
    final ColorCount(:all, :done) = counts[i];
    final threads = color.threads;
    final List<Thread?> shares = threads.isEmpty ? [null] : threads;
    if (all.beads > 0) {
      need(i, shares.first, isBead: true)
        ..beads += all.beads
        ..beadsLeft += all.beads - done.beads;
    }
    final knots = all.knots * _knot;
    final knotsLeft = (all.knots - done.knots) * _knot;
    final whole = crosses[i] * side + knots;
    final left = crossesLeft[i] * side + knotsLeft;
    if (whole > 0) {
      for (final thread in shares) {
        final int strands;
        if (shares.length > 1) {
          // A blend is one strand of each, unless something else is known.
          final chosen = style.strands;
          strands = chosen == null
              ? thread!.strands ?? 1
              : (chosen / shares.length).ceil();
        } else {
          strands =
              style.strands ?? thread?.strands ?? StitchingStyle.usualStrands;
        }
        need(i, thread)
          ..metres += whole * strands
          ..metresLeft += left * strands;
      }
    }
    if (all.length > 0) {
      for (final thread in shares) {
        final strands = _lineStrands(style, color, all, thread);
        final perSquare = _backstitch * side * strands;
        need(i, thread)
          ..metres += all.length * perSquare
          // It's counted up and down again, so nothing may look like a bit.
          ..metresLeft += done.lines == all.lines
              ? 0
              : (all.length - done.length) * perSquare;
      }
    }
  }
  return needs.values.toList();
}

int _lineStrands(
  StitchingStyle style,
  ChartColor color,
  Tally all,
  Thread? thread,
) {
  final onlyLines = all.total == all.lines + all.beads;
  return style.lineStrands ??
      color.lineStrands ??
      (onlyLines ? thread?.strands : null) ??
      StitchingStyle.usualLineStrands;
}

/// How much backstitch isn't done yet, and how many skeins it takes. A part of
/// a skein counts, whatever its colour.
({double squares, double skeins}) linesLeftOf(
  Marks marks,
  StitchingStyle style,
) {
  var squares = 0.0, skeins = 0.0;
  for (final (i, ColorCount(:all, :done)) in marks.counts.indexed) {
    if (done.lines == all.lines) continue;
    final color = marks.chart.palette[i];
    final left = all.length - done.length;
    squares += left;
    for (final thread
        in color.threads.isEmpty ? const <Thread?>[null] : color.threads) {
      skeins +=
          left *
          _backstitch *
          0.0254 /
          style.countPerInch *
          _lineStrands(style, color, all, thread) /
          _skeinOf(thread);
    }
  }
  return (squares: squares, skeins: skeins);
}

/// The metres of single strands in a skein.
double _skeinOf(Thread? thread) =>
    6 * (thread?.brand.toLowerCase().startsWith('madeira') ?? false ? 10 : 8);
