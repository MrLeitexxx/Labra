import 'dart:math';

import 'pdf_page.dart';

/// Letters next to each other.
class Word {
  Word(this.page, this.marks);

  /// Counted from 0.
  final int page;
  final List<Mark> marks;

  late final String text = marks.map((m) => m.text).join();
  late final double left = marks.map((m) => m.left).reduce(min);
  late final double right = marks.map((m) => m.right).reduce(max);
  double get x => (left + right) / 2;

  double get size => marks.first.size;
  double get baseline => marks.first.baseline;

  /// The middle of its capitals.
  double get y => baseline - size * .35;

  @override
  String toString() => text;
}

/// The words of a page from the top to the bottom, without the letters for
/// which [skip] is true. Text on its side isn't read.
List<Word> wordsOf(PdfPage page, bool Function(Mark mark) skip) {
  final chars = [
    for (final mark in page.chars)
      if (!skip(mark)) mark,
  ]..sort((a, b) => a.baseline.compareTo(b.baseline));
  final words = <Word>[];
  for (var i = 0; i < chars.length;) {
    // Letters of one line of text, in one size.
    var j = i + 1;
    while (j < chars.length && chars[j].baseline - chars[j - 1].baseline < .6) {
      j++;
    }
    final line = chars.sublist(i, j)..sort((a, b) => a.left.compareTo(b.left));
    i = j;
    var word = <Mark>[];
    for (final char in line) {
      if (word.isNotEmpty) {
        final last = word.last;
        final gap = char.left - last.right;
        final size = max(char.size, last.size);
        // A 1 is narrow, but takes as much room as other numbers.
        final room = _isNumber(char) && _isNumber(last) ? .38 : .24;
        if (gap > size * room ||
            gap < -size * .6 ||
            (char.size - last.size).abs() > size * .3 ||
            _isSymbolFont(char) != _isSymbolFont(last)) {
          words.add(Word(page.index, word));
          word = [];
        }
      }
      word.add(char);
    }
    if (word.isNotEmpty) words.add(Word(page.index, word));
  }
  return words;
}

bool _isNumber(Mark mark) => '0123456789'.contains(mark.text!);

/// Symbols often stand right before a number.
bool _isSymbolFont(Mark mark) {
  final code = mark.text!.codeUnitAt(0);
  return code >= 0xe000 && code < 0xf900 || code == 0xfffd;
}
