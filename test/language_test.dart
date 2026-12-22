import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:better_stundenplan/l10n/l10n.dart';
import 'package:better_stundenplan/main.dart';
import 'package:better_stundenplan/providers/teacher_directory_provider.dart';
import 'package:better_stundenplan/services/secure_storage.dart';
import 'package:better_stundenplan/services/session_manager.dart';
import 'package:better_stundenplan/services/teacher_directory.dart';

class _NoStorage implements CredentialStorage {
  @override
  Future<String?> getSessionId() async => null;
  @override
  Future<String?> getEmail() async => null;
  @override
  Future<String?> getPassword() async => null;
  @override
  Future<void> saveSessionId(String sessionId) async {}
  @override
  Future<void> saveCredentials({
    required String email,
    required String password,
  }) async {}
  @override
  Future<void> clear() async {}
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    LocaleStore.language.value = null;
  });

  tearDown(() => LocaleStore.language.value = null);

  Future<void> frames(WidgetTester tester, [int count = 10]) async {
    for (var i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpApp(WidgetTester tester, {bool showWelcome = false}) async {
    tester.view.physicalSize = const Size(400 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MyApp(
        sessionManager: SessionManager(storage: _NoStorage()),
        teacherDirectory: TeacherDirectoryProvider(
          directory: TeacherDirectory(),
        ),
        showWelcome: showWelcome,
      ),
    );
    await frames(tester, 5);
  }

  void setDeviceLocale(WidgetTester tester, Locale locale) {
    tester.platformDispatcher.localesTestValue = [locale];
    tester.platformDispatcher.localeTestValue = locale;
    addTearDown(() {
      tester.platformDispatcher.localesTestValue = const [Locale('de', 'DE')];
      tester.platformDispatcher.localeTestValue = const Locale('de', 'DE');
    });
  }

  testWidgets('Sprache in den Einstellungen wechselt sofort, ohne Hinweis', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'flutter.welcome_done': true});
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Einstellungen'));
    await frames(tester, 20);
    expect(find.text('Sprache'), findsOneWidget);

    await tester.ensureVisible(find.text('English'));
    await tester.tap(find.text('English'));
    // Schon im nächsten Bild englisch – das Sheet bleibt offen.
    await tester.pump();
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Sprache'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(Intl.defaultLocale, 'en');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_language'), 'en');

    // Hinter dem Sheet ist die App ebenfalls englisch.
    expect(find.byTooltip('Settings'), findsOneWidget);

    await tester.tap(find.text('Deutsch'));
    await tester.pump();
    expect(find.text('Sprache'), findsOneWidget);
    expect(Intl.defaultLocale, 'de_DE');

    // "System" entfernt die feste Wahl wieder.
    await tester.tap(find.text('System').last);
    await tester.pump();
    expect(LocaleStore.language.value, isNull);
    expect(prefs.getString('app_language'), isNull);
  });

  testWidgets('Willkommensseite: Handy auf Englisch -> App auf Englisch', (
    tester,
  ) async {
    setDeviceLocale(tester, const Locale('en', 'US'));
    SharedPreferences.setMockInitialValues({});
    await pumpApp(tester, showWelcome: true);

    expect(find.text('Welcome to Better Stundenplan'), findsOneWidget);
    final picker = tester.widget<SegmentedButton<String>>(
      find.byType(SegmentedButton<String>),
    );
    expect(picker.selected, {'en'});
  });

  testWidgets('Willkommensseite: Handy auf Deutsch -> Deutsch vorausgewählt', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await pumpApp(tester, showWelcome: true);

    expect(find.text('Willkommen bei Better Stundenplan'), findsOneWidget);
    final picker = tester.widget<SegmentedButton<String>>(
      find.byType(SegmentedButton<String>),
    );
    expect(picker.selected, {'de'});

    // Umschalten im Setup wirkt sofort.
    await tester.tap(find.text('English'));
    await tester.pump();
    expect(find.text('Welcome to Better Stundenplan'), findsOneWidget);
    expect(LocaleStore.language.value, 'en');
  });

  testWidgets('Unbekannte Handysprache -> Englisch', (tester) async {
    setDeviceLocale(tester, const Locale('fr', 'FR'));
    SharedPreferences.setMockInitialValues({});
    await pumpApp(tester, showWelcome: true);
    expect(find.text('Welcome to Better Stundenplan'), findsOneWidget);
  });

  test('Beide Sprachen haben dieselben Texte', () {
    final de = lookupAppLocalizations(const Locale('de'));
    final en = lookupAppLocalizations(const Locale('en'));
    expect(de.settings, 'Einstellungen');
    expect(en.settings, 'Settings');
    expect(de.daysBefore(1), '1 Tag vorher');
    expect(de.daysBefore(3), '3 Tage vorher');
    expect(en.daysBefore(1), '1 day before');
  });
}
