// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get tagline => 'Ricama seguendo lo schema e segna ciò che hai fatto';

  @override
  String get earlyVersion =>
      'Questa è una versione iniziale. Non può ancora aprire gli schemi.';

  @override
  String get about => 'Informazioni su Labra';

  @override
  String get aboutText =>
      'Labra significa ago in maltese. L’app è software libero, distribuito con la GNU General Public License, versione 3 o successiva. Non ha alcuna garanzia.';
}
