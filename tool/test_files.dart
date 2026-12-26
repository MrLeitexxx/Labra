import 'dart:convert';
import 'dart:io';

/// A pattern in the [folder] `test_files`, on the development PC.
///
/// Many of these patterns belong to others, so the repository has neither the
/// files nor their names. Tests call them `Chart D.pdf` or `PCStitch/5.pat`,
/// and `test_files/names.json` says which file that is:
///
///     {"Chart D": "The file's own name", "5": "…"}
File testFile(String folder, String name) {
  final file = File('$folder/$name');
  final list = File('$folder/names.json');
  if (file.existsSync() || !list.existsSync()) return file;
  final names = jsonDecode(list.readAsStringSync()) as Map;
  final start = name.lastIndexOf('/') + 1, end = name.lastIndexOf('.');
  final real = names[name.substring(start, end)];
  return real == null
      ? file
      : File('$folder/${name.replaceRange(start, end, real as String)}');
}
