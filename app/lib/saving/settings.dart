import 'dart:convert';
import 'dart:io';

import 'safe_file.dart';

/// What the user chose for every chart, such as how the squares look.
class Settings {
  Settings._(this._path, this._values);

  /// Keeps it in [folder]. Starts empty if there is nothing yet, or if it can't
  /// be read.
  static Future<Settings> load(String folder) async {
    final path = '$folder/settings.json';
    Map<String, Object?> values = {};
    try {
      if (jsonDecode(await File(path).readAsString())
          case final Map<String, Object?> json) {
        values = json;
      }
    } on Exception {
      // Everything is as in a new app, then.
    }
    return Settings._(path, values);
  }

  final String _path;
  final Map<String, Object?> _values;
  Future<void> _saving = Future.value();

  /// It comes from a file, so check what it is.
  Object? operator [](String key) => _values[key];

  void set(String key, Object? value) {
    if (jsonEncode(value) == jsonEncode(_values[key])) return;
    _values[key] = value;
    final bytes = utf8.encode(jsonEncode(_values));
    _saving = _saving.then((_) async {
      try {
        await Directory(File(_path).parent.path).create(recursive: true);
        await writeSafely(_path, bytes);
      } on FileSystemException {
        // It only means choosing it again next time.
      }
    });
  }

  /// Ends when everything is saved.
  Future<void> finish() => _saving;
}
