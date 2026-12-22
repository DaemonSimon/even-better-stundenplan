import '../l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_custom_tabs/flutter_custom_tabs.dart';
import 'package:url_launcher/url_launcher.dart' as url_launcher;

import 'platform.dart';

import '../services/demo_mode.dart';

/// Öffnet eine IServ-Seite (z. B. eine Aufgabe zum Abgeben) im Browser als
/// Custom Tab. Dort meldet man sich selbst bei IServ an und lädt Dateien
/// hoch; die App bekommt davon nichts mit.
Future<void> openIservInBrowser(BuildContext context, String url) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l10n = context.l10n;
  void showError(String text) =>
      messenger?.showSnackBar(SnackBar(content: Text(text)));

  // Im Demo-Modus gibt es keine echte IServ-Seite.
  if (DemoMode.active.value) {
    showError(context.l10n.demoIservBrowser);
    return;
  }

  final uri = Uri.tryParse(url);
  if (uri == null) {
    showError(context.l10n.linkOpenFailed);
    return;
  }
  final toolbarColor = Theme.of(context).colorScheme.surface;
  try {
    // Desktop (Linux, Windows): keine Custom Tabs – normaler Browser.
    if (isDesktop) {
      final opened = await url_launcher.launchUrl(
        uri,
        mode: url_launcher.LaunchMode.externalApplication,
      );
      if (!opened) showError(l10n.browserOpenFailed);
      return;
    }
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
    showError(l10n.browserOpenFailed);
  }
}
