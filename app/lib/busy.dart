import 'package:flutter/foundation.dart';

/// How many things the user has to wait for. Until they are done, the app
/// can't go to another screen.
final busy = ValueNotifier(0);
