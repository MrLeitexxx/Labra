import 'palette.dart';
import 'thread_data.dart';

/// A thread that a brand sells.
class KnownThread {
  const KnownThread(this.brand, this.code, this.name, this.color);

  final ThreadBrand brand;
  final String code;
  final String name;

  /// About how it looks, written as `0xRRGGBB`.
  final int color;

  Thread withStrands(int? strands) =>
      Thread(brand: brand.label, code: code, name: name, strands: strands);
}

enum ThreadBrand {
  dmc('DMC', dmcCsv),
  anchor('Anchor', anchorCsv),
  madeira('Madeira', madeiraCsv);

  const ThreadBrand(this.label, this._csv);

  final String label;
  final String _csv;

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

final _lists = <ThreadBrand, List<KnownThread>>{};
final _byCode = <ThreadBrand, Map<String, KnownThread>>{};

String _plain(String code) {
  final plain = code.trim().toLowerCase();
  if (plain == 'blanc' || plain == 'blanc/white') return 'white';
  return plain.replaceFirst(RegExp(r'^0+(?=.)'), '');
}
