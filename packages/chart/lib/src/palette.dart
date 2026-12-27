/// One line of the thread list.
///
/// The same thread can have several lines, such as one for stitches with two
/// strands and one for stitches with a single strand. Each has its own symbol.
class ChartColor {
  const ChartColor({
    required this.color,
    this.threads = const [],
    this.symbol,
    this.lineColor,
    this.lineStrands,
    this.original,
  });

  /// How it looks on screen, written as `0xRRGGBB`.
  final int color;

  /// More than one for a blend. Empty for a colour that isn't a known thread.
  final List<Thread> threads;

  /// The outline of the symbol as SVG path data, in a square of 10 by 10. Null
  /// if the file didn't say.
  final String? symbol;

  /// The colour in which the designer drew the lines, if it isn't [color].
  /// Often a bright one, to make them stand out.
  final int? lineColor;

  /// The number of strands for lines, if it's known.
  final int? lineStrands;

  /// What the pattern has here, if the user chose other threads.
  final OriginalThreads? original;

  ChartColor withSymbol(String? symbol) => ChartColor(
    color: color,
    threads: threads,
    symbol: symbol,
    lineColor: lineColor,
    lineStrands: lineStrands,
    original: original,
  );

  /// The same line of the list with other threads. Remembers those of the
  /// pattern.
  ChartColor replacedBy(List<Thread> threads, int color) => ChartColor(
    color: color,
    threads: threads,
    symbol: symbol,
    lineStrands: lineStrands,
    original:
        original ??
        OriginalThreads(
          color: this.color,
          threads: this.threads,
          lineColor: lineColor,
        ),
  );

  /// With the threads of the pattern again.
  ChartColor get restored => switch (original) {
    null => this,
    final original => ChartColor(
      color: original.color,
      threads: original.threads,
      symbol: symbol,
      lineColor: original.lineColor,
      lineStrands: lineStrands,
    ),
  };

  /// Such as `DMC 310`, or `DMC 823 + DMC 3799` for a blend.
  String get code => threads.map((thread) => thread.fullCode).join(' + ');
}

class OriginalThreads {
  const OriginalThreads({
    required this.color,
    required this.threads,
    this.lineColor,
  });

  final int color;
  final List<Thread> threads;
  final int? lineColor;

  String get code => threads.map((thread) => thread.fullCode).join(' + ');
}

class Thread {
  const Thread({
    this.brand = '',
    required this.code,
    this.name = '',
    this.strands,
  });

  /// Such as `DMC`. Empty if the file didn't say.
  final String brand;

  /// Such as `310`. Not always a number.
  final String code;
  final String name;

  /// Null if it isn't known.
  final int? strands;

  String get fullCode => brand.isEmpty ? code : '$brand $code';

  /// Whether both are the same to buy, whatever the number of strands.
  bool isSameAs(Thread other) =>
      brand.toLowerCase() == other.brand.toLowerCase() &&
      code.toLowerCase() == other.code.toLowerCase();
}

class Fabric {
  const Fabric({this.name = '', this.countPerInch = 14, this.color = 0xffffff});

  final String name;
  final double countPerInch;

  /// Written as `0xRRGGBB`.
  final int color;
}
