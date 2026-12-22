import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:better_stundenplan/l10n/l10n.dart';
import 'package:better_stundenplan/pages/details_page.dart';
import 'package:better_stundenplan/services/subject_names.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocaleStore.language.value = null;
  });

  tearDown(() => LocaleStore.language.value = null);

  Future<void> pumpDetails(WidgetTester tester, {Locale? locale}) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: locale ?? const Locale('de'),
        supportedLocales: kAppLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const DetailsPage(
          lesson: 'PH',
          teacher: 'LAKE',
          room: 'B007',
          date: '04.12.2026',
          hour: '5',
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('nur Fach und Raum sind bearbeitbar – ohne Stift, Kopieren '
      'und Vorschläge', (tester) async {
    await pumpDetails(tester);

    // Zwei Eingabefelder: Fach und Raum. Die Lehrkraft ist nur Text.
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.widgetWithText(TextField, 'Physik'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'B007'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'LAKE'), findsNothing);
    expect(find.text('LAKE'), findsOneWidget);

    expect(find.byIcon(Icons.edit), findsNothing);
    expect(find.byIcon(Icons.save), findsNothing);
    expect(find.byIcon(Icons.copy), findsNothing);
    expect(find.text('Vorschläge'), findsNothing);
    expect(find.text('5. Stunde - 04.12.2026'), findsOneWidget);
  });

  testWidgets('Antippen bearbeitet direkt, Verlassen speichert', (
    tester,
  ) async {
    await pumpDetails(tester);

    await tester.tap(find.widgetWithText(TextField, 'Physik'));
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextField, 'Physik'), 'Optik');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(
      await SubjectNames.displayName('PH', stripGroup: true, teacher: 'LAKE'),
      'Optik',
    );

    await tester.tap(find.widgetWithText(TextField, 'B007'));
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextField, 'B007'), 'B104');
    // Antippen außerhalb beendet die Bearbeitung ebenfalls.
    await tester.tapAt(const Offset(5, 400));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('alias:raum:B007'), 'B104');

    // "Zurücksetzen" stellt beides wieder her.
    await tester.tap(find.byIcon(Icons.restart_alt));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Physik'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'B007'), findsOneWidget);
    expect(prefs.getString('alias:raum:B007'), isNull);
  });

  testWidgets('Fachnamen erscheinen auf Englisch übersetzt', (tester) async {
    LocaleStore.language.value = 'en';
    await pumpDetails(tester, locale: const Locale('en'));
    expect(find.widgetWithText(TextField, 'Physics'), findsOneWidget);
    expect(find.text('Subject'), findsOneWidget);
  });
}
