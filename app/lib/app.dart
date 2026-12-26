import 'package:material_ui/material_ui.dart';

import 'app_data.dart';
import 'files/incoming_files.dart';
import 'l10n/app_localizations.dart';
import 'screens/home_screen.dart';

/// The app's name. Screens use this, so that it is easy to change.
const appName = 'Labra';

/// The same as in pubspec.yaml, which a test checks.
const appVersion = '0.9.0';

class LabraApp extends StatelessWidget {
  const LabraApp({super.key, required this.data, this.files});

  final AppData data;
  final IncomingFiles? files;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: appName,
    debugShowCheckedModeBanner: false,
    theme: appTheme(Brightness.light),
    darkTheme: appTheme(Brightness.dark),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    home: HomeScreen(data: data, files: files),
  );
}

ThemeData appTheme(Brightness brightness) {
  final colors = ColorScheme.fromSeed(
    seedColor: const Color(0xFF4A429E),
    brightness: brightness,
  );
  return ThemeData(
    colorScheme: colors,
    appBarTheme: AppBarTheme(
      backgroundColor: colors.surface,
      scrolledUnderElevation: 0,
    ),
  );
}
