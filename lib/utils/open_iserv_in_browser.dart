import 'package:flutter/material.dart';
import 'package:flutter_custom_tabs/flutter_custom_tabs.dart';

import '../services/demo_mode.dart';

/// Öffnet eine IServ-Seite (z. B. eine Aufgabe zum Abgeben) im Browser als
/// Custom Tab. Dort meldet man sich selbst bei IServ an und lädt Dateien
/// hoch; die App bekommt davon nichts mit.
Future<void> openIservInBrowser(BuildContext context, String url) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  void showError(String text) =>
      messenger?.showSnackBar(SnackBar(content: Text(text)));

  // Im Demo-Modus gibt es keine echte IServ-Seite.
  if (DemoMode.active.value) {
    showError(
      'Demo-Modus: Hier würde sich IServ im Browser öffnen, '
      'zum Beispiel um Dateien abzugeben.',
    );
    return;
  }

  final uri = Uri.tryParse(url);
  if (uri == null) {
    showError('Link konnte nicht geöffnet werden');
    return;
  }
  final toolbarColor = Theme.of(context).colorScheme.surface;
  try {
    await launchUrl(
      uri,
      customTabsOptions: CustomTabsOptions(
        colorSchemes: CustomTabsColorSchemes.defaults(
          toolbarColor: toolbarColor,
        ),
        showTitle: true,
      ),
    );
  } on Exception {
    showError('Browser konnte nicht geöffnet werden.');
  }
}
