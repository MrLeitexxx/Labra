import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../files/open_chart.dart';
import '../l10n/app_localizations.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final styles = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: texts.about,
            icon: const Icon(Icons.info_outline),
            onPressed: () => showAboutDialog(
              context: context,
              applicationName: appName,
              applicationIcon: Image.asset('assets/icon.png', width: 48),
              children: [Text(texts.aboutText)],
            ),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            spacing: 12,
            children: [
              ExcludeSemantics(
                child: Image.asset('assets/icon.png', width: 128),
              ),
              Text(appName, style: styles.headlineLarge),
              Text(
                texts.tagline,
                style: styles.titleMedium,
                textAlign: TextAlign.center,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: FilledButton.icon(
                  onPressed: () => pickChart(context),
                  icon: const Icon(Icons.folder_open),
                  label: Text(texts.openChart),
                ),
              ),
              Text(texts.earlyVersion, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
