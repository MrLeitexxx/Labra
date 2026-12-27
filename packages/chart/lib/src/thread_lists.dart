import 'palette.dart';
import 'thread_data.dart';

/// A thread that a brand sells.
class KnownThread {
  const KnownThread(this.brand, this.code, this.name, this.color);

  final ThreadBrand brand;
  final String code;

  /// Empty if nobody has listed it, as for Cosmo.
  final String name;

  /// About how it looks, written as `0xRRGGBB`.
  final int color;

  Thread withStrands(int? strands) =>
      Thread(brand: brand.label, code: code, name: name, strands: strands);
}

enum ThreadBrand {
  dmc('DMC', dmcCsv),
  anchor('Anchor', anchorCsv),
  madeira('Madeira', madeiraCsv),
  cosmo('Cosmo', cosmoCsv);

  const ThreadBrand(this.label, this._csv);

  final String label;
  final String _csv;

  /// Those to look for if a chart doesn't say the brand. Cosmo has so many
  /// numbers of the others that it would only cause mistakes.
  static const guessed = [dmc, anchor, madeira];

  /// In the order in which a shop has them.
  List<KnownThread> get threads => _lists[this] ??= [
    for (final line in _csv.split('\n').skip(1))
      if (line.split(',') case [final code, final name, final color])
        KnownThread(this, code, name, int.parse(color, radix: 16)),
  ];

  /// The thread with this number, however it is written: `02`, `2` and `0002`
  /// are the same. Null if this brand has no such thread.
  KnownThread? find(String code) => (_byCode[this] ??= {
    for (final thread in threads) _plain(thread.code): thread,
  })[_plain(code)];

  /// The brand that a chart calls [text], or null.
  static ThreadBrand? named(String text) {
    final name = text.trim().toLowerCase();
    for (final brand in values) {
      if (name == brand.name || name.startsWith('${brand.name} ')) return brand;
    }
    return null;
  }
}

/// The threads of all brands with [text] in their number or name. The number
/// itself comes first, and not each one that has it inside.
List<KnownThread> searchThreads(String text) {
  final wanted = text.trim().toLowerCase();
  int? rank(KnownThread thread) {
    final code = thread.code.toLowerCase();
    if (code == wanted) return 0;
    if (code.startsWith(wanted)) return 1;
    final whole = '${thread.brand.label} $code ${thread.name}'.toLowerCase();
    return whole.contains(wanted) ? 2 : null;
  }

  final found = [
    for (final brand in ThreadBrand.values)
      for (final thread in brand.threads)
        if (rank(thread) case final rank?) (rank, thread),
  ];
  return [
    for (final wanted in [0, 1, 2])
      for (final (rank, thread) in found)
        if (rank == wanted) thread,
  ];
}

/// The order in which a shop has them: by brand, and then by number.
int compareThreads(Thread a, Thread b) {
  int numberOf(Thread thread) =>
      int.tryParse(RegExp(r'^\d+').stringMatch(thread.code) ?? '') ?? 1 << 30;
  final byBrand = a.brand.toLowerCase().compareTo(b.brand.toLowerCase());
  if (byBrand != 0) return byBrand;
  final byNumber = numberOf(a).compareTo(numberOf(b));
  return byNumber != 0 ? byNumber : a.code.compareTo(b.code);
}

/// The threads of [brand] that look most like [color], the nearest first.
List<KnownThread> nearestThreads(
  int color, {
  ThreadBrand brand = ThreadBrand.dmc,
  int count = 8,
}) {
  double distance(int other) {
    final r = (color >> 16) - (other >> 16);
    final g = (color >> 8 & 0xff) - (other >> 8 & 0xff);
    final b = (color & 0xff) - (other & 0xff);
    // The eye sees red differently in dark and light colours.
    final red = ((color >> 16) + (other >> 16)) / 2 / 256;
    return (2 + red) * r * r + 4 * g * g + (3 - red) * b * b;
  }

  return (brand.threads.toList()
        ..sort((a, b) => distance(a.color).compareTo(distance(b.color))))
      .take(count)
      .toList();
}

final _lists = <ThreadBrand, List<KnownThread>>{};
final _byCode = <ThreadBrand, Map<String, KnownThread>>{};

String _plain(String code) {
  final plain = code.trim().toLowerCase();
  if (plain == 'blanc' || plain == 'blanc/white') return 'white';
  return plain.replaceFirst(RegExp(r'^0+(?=.)'), '');
}
