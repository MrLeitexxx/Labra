import 'package:chart/chart.dart';
import 'package:test/test.dart';

void main() {
  test('sorts threads by brand and number, as in a shop', () {
    final threads = [
      for (final (brand, code) in const [
        ('DMC', '3865'), ('DMC', 'B5200'), ('Anchor', '403'), ('DMC', '310'), //
        ('DMC', '08'), ('dmc', '99'), ('Anchor', '1'), ('DMC', '99a'),
      ])
        Thread(brand: brand, code: code),
    ]..sort(compareThreads);
    expect(threads.map((thread) => thread.code), [
      '1', '403', '08', '99', '99a', '310', '3865', 'B5200', //
    ]);
  });

  test('each brand has its threads, and no number twice', () {
    for (final (brand, least) in [
      (ThreadBrand.dmc, 480),
      (ThreadBrand.anchor, 440),
      (ThreadBrand.madeira, 365),
      (ThreadBrand.cosmo, 499),
    ]) {
      expect(brand.threads.length, greaterThan(least));
      for (final thread in brand.threads) {
        expect(thread.code, isNotEmpty);
        // The list of Cosmo has no names.
        expect(
          thread.name.isEmpty,
          brand == ThreadBrand.cosmo,
          reason: '$brand ${thread.code}',
        );
        expect(
          brand.find(thread.code),
          same(thread),
          reason: '$brand ${thread.code}',
        );
      }
    }
  });

  test('light threads look light and dark ones dark', () {
    int light(String code) {
      final color = ThreadBrand.anchor.find(code)!.color;
      return (color >> 16) + (color >> 8 & 0xff) + (color & 0xff);
    }

    // Older lists show these two nearly black.
    expect(light('1043'), greaterThan(500));
    expect(light('1050'), greaterThan(150));
    expect(light('403'), lessThan(10));
  });

  test('finds a number however it is written', () {
    final black = ThreadBrand.dmc.find('310')!;
    expect(black.name.toLowerCase(), contains('black'));
    expect(ThreadBrand.dmc.find('02'), same(ThreadBrand.dmc.find('2')));
    expect(ThreadBrand.dmc.find('ECRU'), isNotNull);
    expect(ThreadBrand.dmc.find('Blanc'), same(ThreadBrand.dmc.find('white')));
    expect(ThreadBrand.dmc.find('99999'), isNull);
    expect(
      black.withStrands(2),
      isA<Thread>()
          .having((t) => t.brand, 'brand', 'DMC')
          .having((t) => t.strands, 'strands', 2),
    );
  });

  test('knows the brand by its name', () {
    expect(ThreadBrand.named('DMC'), ThreadBrand.dmc);
    expect(ThreadBrand.named('dmc mouliné'), ThreadBrand.dmc);
    expect(ThreadBrand.named('Anchor Stranded'), ThreadBrand.anchor);
    expect(ThreadBrand.named('Cosmo'), ThreadBrand.cosmo);
    expect(ThreadBrand.named('Cosmos'), isNull);
    expect(ThreadBrand.named('Kreinik'), isNull);
  });
}
