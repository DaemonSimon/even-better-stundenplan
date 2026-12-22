import '../l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Öffnet die in der App mitgelieferte Datenschutzerklärung.
void openPrivacyPolicy(BuildContext context) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const PrivacyPolicyPage()));
}

bool _appLicenseRegistered = false;

/// Zeigt die Lizenzen der App und aller verwendeten Pakete.
void openLicenses(BuildContext context) {
  if (!_appLicenseRegistered) {
    _appLicenseRegistered = true;
    LicenseRegistry.addLicense(() async* {
      yield LicenseEntryWithLineBreaks(const [
        'better_stundenplan',
      ], await rootBundle.loadString('LICENSE'));
    });
  }
  showLicensePage(context: context, applicationName: 'Better Stundenplan');
}

final RegExp _headingMarker = RegExp(r'^#+\s*');

class PrivacyPolicyPage extends StatefulWidget {
  const PrivacyPolicyPage({super.key});

  static const String asset = 'assets/datenschutz.md';

  @override
  State<PrivacyPolicyPage> createState() => _PrivacyPolicyPageState();
}

class _PrivacyPolicyPageState extends State<PrivacyPolicyPage> {
  late final Future<String> _text = rootBundle.loadString(
    PrivacyPolicyPage.asset,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.privacyPolicy)),
      body: FutureBuilder<String>(
        future: _text,
        builder: (context, snapshot) {
          final text = snapshot.data;
          if (text == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return SelectionArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                16 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final line in text.split('\n'))
                    // Nur Überschriften und Absätze: mehr nutzt die Datei nicht.
                    if (line.startsWith('#'))
                      Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 4),
                        child: Text(
                          line.replaceFirst(_headingMarker, ''),
                          style: theme.textTheme.titleMedium,
                        ),
                      )
                    else if (line.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(line),
                      ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
