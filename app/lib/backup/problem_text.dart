import '../l10n/app_localizations.dart';
import 'google_auth.dart';

/// What to tell the user about [error].
String textOf(AppLocalizations texts, BackupException error) {
  final detail = error.detail;
  return switch (error.problem) {
    BackupProblem.signedOut => texts.signedOut,
    BackupProblem.noBrowser => texts.noBrowser,
    BackupProblem.noAccount => texts.noAccount,
    BackupProblem.signInFailed => texts.signInFailed(detail),
    BackupProblem.accessNotGiven => texts.accessNotGiven,
    BackupProblem.unreachable => texts.driveUnreachable,
    BackupProblem.driveFull => texts.driveFull,
    BackupProblem.apiOff => texts.driveApiOff,
    BackupProblem.noAccess => texts.driveNoAccess,
    BackupProblem.fileGone => texts.driveFileGone,
    BackupProblem.incomplete => texts.driveIncomplete,
    BackupProblem.googleError => texts.googleError(detail),
    BackupProblem.damagedBackup => texts.damagedBackup,
    BackupProblem.damagedProject => texts.cantBackUpDamaged(detail),
    BackupProblem.unreadableProject => texts.cantBackUpFile(detail),
  };
}
