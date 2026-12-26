import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// A chart that the user opened outside the app.
class IncomingFile {
  const IncomingFile(this.name, this.read);

  factory IncomingFile.at(String path) => IncomingFile(
    path.substring(path.lastIndexOf(RegExp(r'[\\/]')) + 1),
    File(path).readAsBytes,
  );

  final String name;
  final Future<Uint8List> Function() read;
}

/// Files that come from outside the app: a double-click, one that the user
/// drops on the window, or one that another app shares. It has the last one
/// until the app takes it.
class IncomingFiles extends ValueNotifier<IncomingFile?> {
  /// The [arguments] are those that the app was started with.
  IncomingFiles([List<String> arguments = const []])
    : super(switch (arguments) {
        [final path] => IncomingFile.at(path),
        _ => null,
      }) {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        // Windows gives the path.
        case 'open':
          value = IncomingFile.at(call.arguments as String);
        // Android has the content, which may come from the internet.
        case 'ready':
          await _fetch();
      }
    });
    if (Platform.isAndroid) _fetch().ignore();
  }

  static const _channel = MethodChannel('labra/files');

  Future<void> _fetch() async {
    final file = await _channel.invokeMapMethod<String, Object?>('take');
    if (file == null) return;
    final bytes = file['bytes'] as Uint8List?;
    value = IncomingFile(
      file['name'] as String? ?? '',
      () async =>
          bytes ?? (throw const FileSystemException('The app gave nothing')),
    );
  }

  /// The file that waits, if there is one. It doesn't come twice.
  IncomingFile? take() {
    final file = value;
    value = null;
    return file;
  }
}
