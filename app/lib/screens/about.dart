import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app.dart';
import '../l10n/app_localizations.dart';

const _website = 'https://mrleitexxx.github.io/Labra-site/';

/// The pages about the app. The app itself never uses the internet, so they
/// open in the browser.
List<(String, String)> aboutLinks(AppLocalizations texts) => [
  (texts.website, _website),
  (texts.reportProblem, '${_website}help.html#problem'),
  (texts.privacyPolicy, '${_website}privacy.html'),
  // The licence requires that people can get it.
  (texts.sourceCode, 'https://github.com/MrLeitexxx/Labra'),
];

/// Tells what the app is, and which version.
void showAbout(BuildContext context) {
  final texts = AppLocalizations.of(context);
  showAboutDialog(
    context: context,
    applicationName: appName,
    applicationVersion: appVersion,
    applicationIcon: Image.asset('assets/icon.png', width: 48),
    children: [
      Text(texts.aboutText),
      const SizedBox(height: 8),
      for (final (label, url) in aboutLinks(texts))
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: () => unawaited(
              launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
            ),
            child: Text(label),
          ),
        ),
    ],
  );
}
