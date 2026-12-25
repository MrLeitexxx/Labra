// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get tagline => 'Stitch from your chart, and mark what is done';

  @override
  String get earlyVersion =>
      'This is an early version. It can’t open charts yet.';

  @override
  String get about => 'About Labra';

  @override
  String get aboutText =>
      'Labra is Maltese for needle. The app is free software, under the GNU General Public License, version 3 or later. It comes without any warranty.';
}
