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

  ChartColor withSymbol(String symbol) => ChartColor(
    color: color,
    threads: threads,
    symbol: symbol,
    lineColor: lineColor,
    lineStrands: lineStrands,
  );

  /// Such as `DMC 310`, or `DMC 823 + DMC 3799` for a blend.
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
}

class Fabric {
  const Fabric({this.name = '', this.countPerInch = 14, this.color = 0xffffff});

  final String name;
  final double countPerInch;

  /// Written as `0xRRGGBB`.
  final int color;
}
