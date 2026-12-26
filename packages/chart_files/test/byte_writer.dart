import 'dart:typed_data';

/// Makes the binary files that the tests read.
class ByteWriter {
  final _bytes = BytesBuilder();

  Uint8List get bytes => _bytes.toBytes();

  void uint8(int value) => _bytes.addByte(value);

  void uint16(int value) => _bytes.add([value & 0xff, value >> 8 & 0xff]);

  void int32(int value) {
    uint16(value & 0xffff);
    uint16(value >> 16 & 0xffff);
  }

  void rgb(int color) =>
      _bytes.add([color >> 16, color >> 8 & 0xff, color & 0xff]);

  void zeros(int count) => _bytes.add(Uint8List(count));

  /// A text in a field of [length] bytes, filled up with [filler].
  void text(String text, int length, {int filler = 0}) => _bytes.add([
    ...text.codeUnits,
    for (var i = text.length; i < length; i++) filler,
  ]);

  /// A text with its length before it.
  void text16(String text) {
    uint16(text.length);
    this.text(text, text.length);
  }

  void text32(String text) {
    int32(text.length);
    this.text(text, text.length);
  }
}
