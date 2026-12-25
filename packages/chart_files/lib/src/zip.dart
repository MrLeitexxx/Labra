import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Reads a ZIP file without trusting it.
class SafeZip {
  SafeZip(Uint8List bytes) {
    // Checks sizes and checksums as files are read.
    final archive = ZipDecoder().decodeBytes(
      bytes,
      verify: true,
      throwOnError: true,
    );
    var total = 0;
    for (final file in archive) {
      if (!file.isFile) continue;
      total += file.size;
      if (file.size < 0 || total > _maxSize || _files.length > 10000) {
        throw const FormatException('The file is unreasonably large');
      }
      _files[file.name] = file;
    }
  }

  static const _maxSize = 1 << 30;

  final _files = <String, ArchiveFile>{};
  final _read = <String>{};

  bool contains(String name) => _files.containsKey(name);

  /// The files that nobody asked for yet.
  List<String> get unread => [
    for (final name in _files.keys)
      if (!_read.contains(name)) name,
  ];

  Uint8List read(String name) {
    final file = _files[name];
    if (file == null) throw FormatException('"$name" is missing');
    _read.add(name);
    return file.readBytes() ?? Uint8List(0);
  }
}

/// Turns every error that damaged data can cause into a [FormatException].
T guard<T>(T Function() read) {
  try {
    return read();
  } on ArchiveException catch (e) {
    throw FormatException('The file is damaged: ${e.message}');
  } on RangeError catch (e) {
    throw FormatException('The file is damaged: $e');
  }
}
