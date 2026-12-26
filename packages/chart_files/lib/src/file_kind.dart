import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// The program or format that a file comes from.
enum FileKind {
  labra,
  bizzilla,
  oxs,
  pdf,
  patternMaker,
  pcStitch,
  flossCross,
  embroiderly,
  kxStitch,

  /// Cstitch projects hold a photo and steps, but not the pattern.
  cstitch,

  /// The `.chart` files of WinStitch and MacStitch.
  winStitch,

  /// The `.xsp` files of Cross Stitch Professional.
  crossStitchProfessional,
  picture,
  unknown;

  /// Recognises a file by its contents, because names can mislead: other
  /// programs use `.xsd` and `.pat` for unrelated files.
  static FileKind of(Uint8List bytes) {
    bool starts(String text, [int at = 0]) {
      if (bytes.length < at + text.length) return false;
      for (var i = 0; i < text.length; i++) {
        if (bytes[at + i] != text.codeUnitAt(i)) return false;
      }
      return true;
    }

    if (starts('PK\x03\x04')) return _inZip(bytes);
    if (starts('PCStitch ')) return pcStitch;
    if (starts('\x10\x05')) return patternMaker;
    if (starts('KXStitchDoc')) return kxStitch;
    if (starts('Ursa Version')) return winStitch;
    if (starts('XSPPLAT')) return crossStitchProfessional;
    if (starts('\x89PNG') ||
        starts('\xff\xd8\xff') ||
        starts('GIF8') ||
        starts('WEBP', 8)) {
      return picture;
    }
    final text = beginning(bytes);
    // Some programs put a few other bytes first.
    if (text.contains('%PDF-')) return pdf;
    final start = text.trimLeft();
    if (start.startsWith('{')) {
      return text.contains('"FlossCross"') || text.contains('"flossIndexes"')
          ? flossCross
          : unknown;
    }
    if (start.startsWith('<')) {
      if (RegExp(r'<chart[\s>]').hasMatch(text)) return oxs;
      if (RegExp(r'<(cstitch|cross_stitch)[\s>]').hasMatch(text)) {
        return cstitch;
      }
    }
    return unknown;
  }

  static FileKind _inZip(Uint8List bytes) {
    try {
      final zip = ZipDecoder().decodeBytes(bytes);
      if (zip.findFile('pattern.json') != null) return embroiderly;
      final manifest = zip.findFile('manifest.json');
      if (manifest == null || manifest.size > 1 << 24) return unknown;
      // There is nothing to read if its place in the file is damaged.
      final text = manifest.readBytes();
      if (text == null) return unknown;
      final json = jsonDecode(utf8.decode(text));
      return switch (json) {
        {'format': 'labra'} => labra,
        {'format': 'bizzilla'} => bizzilla,
        _ => unknown,
      };
    } on Exception {
      return unknown;
    } on RangeError {
      return unknown;
    }
  }
}

/// The first part of a text file. XML can be in UTF-16, which has a zero in
/// every other byte.
String beginning(Uint8List bytes) => latin1
    .decode(Uint8List.sublistView(bytes, 0, bytes.length.clamp(0, 4096)))
    .replaceAll('\x00', '')
    .replaceFirst(RegExp('^(\xef\xbb\xbf|\xff\xfe|\xfe\xff)'), '');
