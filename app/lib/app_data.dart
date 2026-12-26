import 'dart:async';

import 'saving/project_store.dart';
import 'saving/settings.dart';

/// Everything that stays after the app is closed.
class AppData {
  AppData(this.store, this.settings);

  /// Keeps it in [folder], which only this app uses.
  static Future<AppData> load(String folder) async {
    final store = ProjectStore(folder);
    unawaited(store.cleanUp());
    return AppData(store, await Settings.load(folder));
  }

  final ProjectStore store;
  final Settings settings;
}
