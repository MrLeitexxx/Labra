import 'dart:ffi';
import 'dart:io';

import 'package:flutter/services.dart';

const _channel = MethodChannel('labra/screen');

/// Keeps the screen on while a chart is open. Nobody touches it while they
/// stitch, and with a needle in hand it's hard to wake it up again.
void keepAwake(bool isAwake) {
  if (Platform.isAndroid) {
    _channel.invokeMethod<void>('keepAwake', isAwake).ignore();
  } else if (Platform.isWindows) {
    // ES_CONTINUOUS alone goes back to normal, and ES_DISPLAY_REQUIRED keeps
    // the screen on.
    _setState?.call(isAwake ? 0x80000002 : 0x80000000);
  }
}

final int Function(int)? _setState = () {
  try {
    return DynamicLibrary.open('kernel32.dll')
        .lookupFunction<Uint32 Function(Uint32), int Function(int)>(
          'SetThreadExecutionState',
        );
  } on ArgumentError {
    return null;
  }
}();
