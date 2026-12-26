import 'dart:async';

import 'backup/backup.dart';
import 'backup/drive.dart';
import 'saving/project_store.dart';
import 'saving/settings.dart';

/// Everything that stays after the app is closed.
class AppData {
  AppData(this.store, this.settings, {this.backup});

  /// Keeps it in [folder], which only this app uses. Without a [drive] there is
  /// no backup.
  static Future<AppData> load(String folder, {Drive? drive}) async {
    final store = ProjectStore(folder);
    unawaited(store.cleanUp());
    final settings = await Settings.load(folder);
    return AppData(
      store,
      settings,
      backup: drive == null ? null : Backup(store, settings, drive),
    );
  }

  final ProjectStore store;
  final Settings settings;

  /// Null if this build or platform has no Google Drive backup.
  final Backup? backup;
}
