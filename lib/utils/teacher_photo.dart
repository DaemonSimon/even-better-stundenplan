import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../l10n/l10n.dart';
import 'platform.dart';
import 'package:flutter_custom_tabs/flutter_custom_tabs.dart';
import 'package:flutter_custom_tabs_platform_interface/flutter_custom_tabs_platform_interface.dart';

import '../services/teacher_directory.dart';

/// Adresse der Lehrkraft auf der öffentlichen Kollegiumsseite. Die
/// Sprungmarke `kuerzel-<KÜRZEL>` scrollt zur Person, das Text-Fragment
/// lässt den Browser den Namen farbig markieren.
///
/// Bewusst ein String: [Uri] würde das nötige `%2D` (Bindestrich in
/// Doppelnamen) zurückverwandeln, und die Markierung fiele weg.
String teacherPageUrl(String kuerzel, String fullName) {
  String text(String value) =>
      Uri.encodeComponent(value).replaceAll('-', '%2D');
  return 'https://start.bbs-papenburg.de/kollegium.php'
      '#kuerzel-${Uri.encodeComponent(kuerzel.toUpperCase())}'
      ':~:text=${text(fullName)}';
}

/// Öffnet die Seite als Custom Tab: Der Browser zeigt sie unverändert als
/// Blatt über der App, nur die Leiste bekommt die App-Farbe. Browser ohne
/// Teilansicht zeigen sie bildschirmfüllend.
///
/// Über die Plattform-Schnittstelle, weil sie die Adresse als String
/// annimmt (siehe [teacherPageUrl]).
Future<void> _openCustomTab(String url, double height, Color toolbarColor) =>
    CustomTabsPlatform.instance.launch(
      url,
      customTabsOptions: CustomTabsOptions.partial(
        configuration: PartialCustomTabsConfiguration(initialHeight: height),
        colorSchemes: CustomTabsColorSchemes.defaults(
          toolbarColor: toolbarColor,
        ),
        showTitle: true,
      ),
    );

const MethodChannel _linuxWebView = MethodChannel('better_stundenplan/webview');

/// Linux: Custom Tabs gibt es dort nicht. Die Seite erscheint in einem
/// eigenen Fenster mit WebKitGTK (siehe linux/runner/teacher_webview.cc);
/// fehlt WebKit, öffnet sie der normale Browser.
Future<void> _openOnLinux(String url, String title) async {
  try {
    await _linuxWebView.invokeMethod<bool>('open', {
      'url': url,
      'title': title,
    });
  } on PlatformException {
    await _openInBrowser(url);
  } on MissingPluginException {
    await _openInBrowser(url);
  }
}

/// Als String übergeben, damit die Markierung im Link erhalten bleibt
/// (siehe [teacherPageUrl]).
Future<void> _openInBrowser(String url) async {
  if (!await launchUrlString(url, mode: LaunchMode.externalApplication)) {
    throw Exception('Browser konnte nicht geöffnet werden');
  }
}

/// Dialog mit einem Link zur Lehrkraft auf der Schulwebsite.
void showTeacherPhotoDialog(
  BuildContext context,
  String teacherDisplay,
  TeacherEntry teacher,
) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(teacherDisplay),
      content: Text(context.l10n.teacherPhotoHint),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(context.l10n.cancel),
        ),
        FilledButton.icon(
          icon: const Icon(Icons.open_in_new),
          label: Text(context.l10n.viewPhoto),
          onPressed: () async {
            final messenger = ScaffoldMessenger.maybeOf(context);
            final browserFailed = context.l10n.browserOpenFailed;
            final height = MediaQuery.sizeOf(context).height * 0.8;
            final color = Theme.of(context).colorScheme.primaryContainer;
            Navigator.of(dialogContext).pop();
            final url = teacherPageUrl(teacher.kuerzel, teacher.fullName);
            try {
              if (isLinuxDesktop) {
                await _openOnLinux(url, teacher.fullName);
              } else if (isDesktop) {
                // Windows/macOS: im normalen Browser.
                await _openInBrowser(url);
              } else {
                await _openCustomTab(url, height, color);
              }
            } on Exception {
              messenger?.showSnackBar(SnackBar(content: Text(browserFailed)));
            }
          },
        ),
      ],
    ),
  );
}
