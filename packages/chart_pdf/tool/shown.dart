// Reads charts as if the user had shown roughly where they are, and compares
// that with what the app finds itself, once from the PDF and once from the
// picture of its pages.
//
// Usage: shown <file.pdf>, or shown <file.pdf> <page> <left> <top> <right>
// <bottom> for a chart that the app doesn't find.
import 'dart:io';
import 'dart:math';

import 'package:chart_pdf/chart_pdf.dart';

void main(List<String> args) {
  final file = PdfFile(File(args.first).readAsBytesSync());
  final name = args.first.split(RegExp(r'[/\\]')).last;
  if (args.length > 5) {
    final [l, t, r, b] = args.sublist(2, 6).map(double.parse).toList();
    final watch = Stopwatch()..start();
    final place = measurePlace(file, int.parse(args[1]) - 1, l, t, r, b);
    stdout.writeln('$name: $place, ${watch.elapsedMilliseconds} ms');
    if (place != null) _tell(readShownDraft(file, [place]), watch);
    return;
  }
  final watch = Stopwatch()..start();
  final drafts = readDrafts(file);
  if (drafts.isEmpty) return stdout.writeln('== $name: no charts');
  final own = drafts.first;
  stdout.writeln('== $name: ${watch.elapsedMilliseconds} ms');
  watch.reset();
  final random = Random(1);
  final places = <ChartPlace>[];
  var wrong = 0;
  for (final place in own.places) {
    double off() => (random.nextDouble() - .5) * .8 * place.grid.pitch;
    final measured = measurePlace(
      file,
      place.page,
      place.left + off(),
      place.top + off(),
      place.right + off(),
      place.bottom + off(),
      fromPicture: true,
    );
    final isRight =
        measured != null &&
        measured.columns == place.columns &&
        measured.rows == place.rows &&
        (measured.left - place.left).abs() < place.grid.pitch * .2 &&
        (measured.bottom - place.bottom).abs() < place.grid.pitch * .2;
    if (!isRight) {
      wrong++;
      if (wrong < 4) stdout.writeln('   $place, measured $measured');
    }
    places.add(
      (isRight ? measured : place).copyWith(
        column: place.column,
        row: place.row,
      ),
    );
  }
  stdout.writeln(
    '   ${wrong == 0 ? 'OK ' : 'BAD'} places: ${places.length - wrong} of '
    '${places.length} right, ${watch.elapsedMilliseconds} ms',
  );
  for (final fromPicture in [if (args.contains('-v')) false, true]) {
    watch.reset();
    final shown = readShownDraft(file, places, fromPicture: fromPicture);
    stdout.write(fromPicture ? '   picture' : '   shown');
    if (shown == null) {
      stdout.writeln(' BAD nothing');
      continue;
    }
    _compare(own, shown);
    _tell(shown, watch);
  }
}

void _tell(PdfDraft? draft, Stopwatch watch) {
  if (draft == null) return stdout.writeln('   nothing');
  stdout.writeln(
    '   ${draft.width} x ${draft.height}, '
    '${draft.full.where((s) => s > 0).length} squares, '
    '${draft.symbols.length} symbols: '
    '${draft.symbols.take(14).map((s) => '${s.count} ${s.color.toRadixString(16)}').toList()}, '
    '${watch.elapsedMilliseconds} ms, ${draft.problems}',
  );
}

/// Whether the same squares have the same symbols.
void _compare(PdfDraft a, PdfDraft b) {
  if (a.width != b.width || a.height != b.height) {
    stdout.writeln(' BAD size ${a.width} x ${a.height}');
    return;
  }
  // Which symbol of the one is which of the other.
  final pairs = <(int, int), int>{};
  for (final (i, s) in a.full.indexed) {
    pairs[(s, b.full[i])] = (pairs[(s, b.full[i])] ?? 0) + 1;
  }
  final best = <int, (int, int)>{};
  pairs.forEach((pair, n) {
    if (n > (best[pair.$2]?.$2 ?? 0)) best[pair.$2] = (pair.$1, n);
  });
  final right = best.values.fold(0, (sum, e) => sum + e.$2);
  final all = a.full.length;
  stdout.writeln(
    ' ${right == all ? 'OK ' : 'BAD'} $right of $all squares right, '
    '${a.symbols.length} symbols became ${b.symbols.length}',
  );
}
