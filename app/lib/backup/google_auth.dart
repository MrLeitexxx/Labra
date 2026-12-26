import 'dart:io';

import 'package:http/http.dart' as http;

import 'google_auth_android.dart';
import 'google_auth_desktop.dart';
import 'protected_file.dart';

/// Gives access to files that this app created, and to no others.
const driveScope = 'https://www.googleapis.com/auth/drive.file';

/// Why a backup didn't work. The screen has the words for it.
enum BackupProblem {
  signedOut,
  noBrowser,
  noAccount,
  signInFailed,
  accessNotGiven,
  unreachable,
  driveFull,
  apiOff,
  noAccess,
  fileGone,
  incomplete,
  googleError,
  damagedBackup,
  damagedProject,
  unreadableProject,
}

/// Something went wrong with a backup.
class BackupException implements Exception {
  const BackupException(
    this.problem, {
    this.detail = '',
    this.mayRetry = false,
  });

  final BackupProblem problem;

  /// Such as the number of an error, or the title of a project.
  final String detail;

  /// Whether it may work later without the user doing anything.
  final bool mayRetry;

  @override
  String toString() => 'BackupException: ${problem.name} $detail';
}

/// The user has to connect Google Drive again.
class SignedOutException implements Exception {
  const SignedOutException();
}

/// Signs the user in with Google and gets access to their Drive.
abstract interface class GoogleAuth {
  /// Null if this build or platform has no Google Drive backup. The values
  /// come from `config/google.json`, see `docs/GOOGLE_SETUP.md`.
  static GoogleAuth? forThisDevice(Directory folder, http.Client client) {
    const webId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
    const desktopId = String.fromEnvironment('GOOGLE_DESKTOP_CLIENT_ID');
    const desktopSecret = String.fromEnvironment(
      'GOOGLE_DESKTOP_CLIENT_SECRET',
    );
    if (Platform.isAndroid && webId.isNotEmpty) {
      return GoogleAuthAndroid(webClientId: webId);
    }
    if (Platform.isWindows && desktopId.isNotEmpty) {
      return GoogleAuthDesktop(
        client,
        ProtectedFile(File('${folder.path}/google_sign_in.bin')),
        clientId: desktopId,
        clientSecret: desktopSecret,
      );
    }
    return null;
  }

  /// Asks the user to sign in and give access. Returns an access token and the
  /// email address if it is known, or null if the user cancelled.
  ///
  /// If this uses the browser, [page] gives the text for the end, which says
  /// whether it worked.
  Future<({String token, String? email})?> connect(SignInPage page);

  /// Stops waiting for the user, if [connect] still does.
  void cancel();

  /// An access token for the account of [email]. Pass the [expired] token to
  /// get another one. Throws a [SignedOutException] if there is no access.
  Future<String> accessToken(String email, {String? expired});

  /// Forgets the account on this device only.
  Future<void> disconnect();
}

/// What the browser shows after signing in, in the language of the app.
typedef SignInPage = ({
  String language,
  String connected,
  String notConnected,
  String close,
});
