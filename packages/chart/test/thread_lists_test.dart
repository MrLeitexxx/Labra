import 'package:chart/chart.dart';
import 'package:test/test.dart';

void main() {
  test('each brand has its threads, and no number twice', () {
    for (final (brand, least) in [
      (ThreadBrand.dmc, 480),
      (ThreadBrand.anchor, 440),
      (ThreadBrand.madeira, 365),
    ]) {
      expect(brand.threads.length, greaterThan(least));
      for (final thread in brand.threads) {
        expect(thread.code, isNotEmpty);
        expect(thread.name, isNotEmpty, reason: '$brand ${thread.code}');
        expect(
          brand.find(thread.code),
          same(thread),
          reason: '$brand ${thread.code}',
        );
      }
    }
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
    expect(ThreadBrand.named('Kreinik'), isNull);
  });
}
