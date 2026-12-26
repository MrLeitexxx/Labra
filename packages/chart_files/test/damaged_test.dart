import 'dart:math';
import 'dart:typed_data';

import 'package:chart_files/chart_files.dart';
import 'package:chart_files/src/byte_reader.dart';
import 'package:test/test.dart';

import 'floss_cross_test.dart' show flossCrossFile;
import 'pattern_maker_test.dart' show patternMakerFile;
import 'pc_stitch_test.dart' show newFile, oldFile;

/// Opens it if possible. Any other error than these would be a crash.
bool _opens(Uint8List bytes) {
  try {
    openCharts(bytes);
    return true;
  } on FormatException {
    return false;
  } on UnsupportedFileException {
    return false;
  }
}

void main() {
  final files = {
    for (final version in [5, 6, 7]) 'PCStitch $version': oldFile(version),
    'PCStitch 8': newFile(),
    'Pattern Maker': patternMakerFile(special: true),
    'FlossCross': flossCrossFile(),
  };

  for (final MapEntry(key: name, value: bytes) in files.entries) {
    test('$name: a file that is cut off', () {
      expect(_opens(bytes), isTrue);
      final step = bytes.length > 5000 ? 7 : 1;
      // Pattern Maker has settings at the end that Labra doesn't need, and
      // PCStitch 7 has a number there.
      final end = switch (name) {
        'Pattern Maker' => 104,
        'PCStitch 7' => 4,
        _ => 0,
      };
      for (var length = 0; length < bytes.length - end; length += step) {
        expect(
          _opens(Uint8List.sublistView(bytes, 0, length)),
          isFalse,
          reason: '$length of ${bytes.length} bytes',
        );
      }
    });

    test('$name: a file with wrong bytes', () {
      final random = Random(1);
      for (var i = 0; i < 1500; i++) {
        final damaged = Uint8List.fromList(bytes);
        for (var j = random.nextInt(4); j >= 0; j--) {
          final value = const [0, 1, 0x7f, 0x80, 0xff];
          damaged[random.nextInt(bytes.length)] = random.nextBool()
              ? value[random.nextInt(value.length)]
              : random.nextInt(256);
        }
        // It may open, but it may not crash or take all memory.
        _opens(damaged);
      }
    });
  }

  test('texts from Windows programs', () {
    String decode(List<int> bytes) =>
        decodeWindowsText(Uint8List.fromList(bytes));
    expect(decode('Caf\xe9 \x96 \x80'.codeUnits), 'Café – €');
    expect(decode([0x41, 0, 0x42]), 'A');
    expect(decode([0xd1, 0xe8, 0xed, 0xfc, 0xee]), 'Синьо');
    expect(decode([0xd0, 0xa1]), 'С');
    expect(decode([]), '');
  });
}
