import 'dart:convert';
import 'dart:typed_data';

/// Reads the numbers and texts of a binary file, one after the other. The
/// lowest byte of a number comes first, as on every Windows PC.
///
/// Throws a [FormatException] where the file is shorter than it says.
class ByteReader {
  ByteReader(this.bytes) : _data = ByteData.sublistView(bytes);

  final Uint8List bytes;
  final ByteData _data;

  var _offset = 0;
  int get offset => _offset;
  int get left => bytes.length - _offset;

  int _next(int count) {
    if (count < 0 || count > left) {
      throw FormatException('The file ends too early', null, _offset);
    }
    final start = _offset;
    _offset += count;
    return start;
  }

  void skip(int count) => _next(count);

  int uint8() => bytes[_next(1)];
  int uint16() => _data.getUint16(_next(2), Endian.little);
  int uint32() => _data.getUint32(_next(4), Endian.little);
  int int32() => _data.getInt32(_next(4), Endian.little);

  Uint8List take(int count) {
    final start = _next(count);
    return Uint8List.sublistView(bytes, start, start + count);
  }

  /// A colour as three bytes, red first.
  int rgb() => uint8() << 16 | uint8() << 8 | uint8();

  /// How many items of at least [size] bytes follow. A damaged file could say
  /// billions, and fill the memory.
  int count(int number, int size) {
    if (number < 0 || number * size > left) {
      throw FormatException('$number items can’t fit', null, _offset);
    }
    return number;
  }

  /// A text in a field of [length] bytes. It ends at the first zero.
  String text(int length) => decodeWindowsText(take(length));
}

/// Decodes a text from a Windows program, which doesn't say its alphabet.
///
/// It ends at the first zero. Newer programs use UTF-8. Older ones use the
/// alphabet of the PC: this tells Cyrillic from Western European by whether
/// most letters are outside ASCII.
String decodeWindowsText(Uint8List bytes) {
  final end = bytes.indexOf(0);
  final text = end < 0 ? bytes : Uint8List.sublistView(bytes, 0, end);
  if (text.every((byte) => byte < 0x80)) return String.fromCharCodes(text);
  if (_decodeUtf8(text) case final decoded?) return decoded;

  bool isAsciiLetter(int byte) =>
      (byte | 0x20) >= 0x61 && (byte | 0x20) <= 0x7a;
  final others = text.where((byte) => byte >= 0xc0).length;
  final isCyrillic = others > text.where(isAsciiLetter).length;
  return String.fromCharCodes([
    for (final byte in text)
      if (byte < 0x80)
        byte
      else if (!isCyrillic)
        byte < 0xa0 ? _western.codeUnitAt(byte - 0x80) : byte
      else if (byte >= 0xc0)
        0x410 + byte - 0xc0
      else
        _cyrillic.codeUnitAt(byte - 0x80),
  ]);
}

String? _decodeUtf8(Uint8List bytes) {
  try {
    return const Utf8Decoder().convert(bytes);
  } on FormatException {
    return null;
  }
}

/// Windows-1252 from 0x80 to 0x9F. The rest is the same as in Latin-1.
const _western =
    '€\x81‚ƒ„…†‡ˆ‰Š‹Œ\x8dŽ\x8f'
    '\x90‘’“”•–—˜™š›œ\x9džŸ';

/// Windows-1251 from 0x80 to 0xBF. The rest are the letters А to я, in order.
const _cyrillic =
    'ЂЃ‚ѓ„…†‡€‰Љ‹ЊЌЋЏђ‘’“”•–—\x98™љ›њќћџ'
    '\xa0ЎўЈ¤Ґ¦§Ё©Є«¬\xad®Ї°±Ііґµ¶·ё№є»јЅѕї';
