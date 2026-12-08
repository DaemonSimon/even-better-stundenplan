import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:better_stundenplan/components/iserv_tasks_view.dart';
import 'package:better_stundenplan/pages/authentication_page.dart';
import 'package:better_stundenplan/pages/welcome_page.dart';
import 'package:better_stundenplan/services/iserv_session.dart';
import 'package:better_stundenplan/services/secure_storage.dart';
import 'package:better_stundenplan/services/session_manager.dart';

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

class _LoggedInStorage extends _NoStorage {
  @override
  Future<String?> getSessionId() async => 'sitzung';
}

/// Autofill-Hinweise aller Textfelder im Baum.
List<Iterable<String>?> _hints(WidgetTester tester) => [
  for (final field in tester.widgetList<TextField>(find.byType(TextField)))
    field.autofillHints,
];

void main() {
  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  /// Startet den Rundgang; mit [loggedIn] ist der Stundenplan schon
  /// angemeldet.
  Future<void> pumpWelcome(
    WidgetTester tester, {
    bool loggedIn = false,
    Future<Set<String>?> Function()? loadGroups,
    Future<bool> Function()? requestPermission,
  }) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final sessionManager = SessionManager(
      storage: loggedIn ? _LoggedInStorage() : _NoStorage(),
      client: MockClient((_) async => http.Response('', 200)),
    );
    await sessionManager.restoreSession();
    final router = GoRouter(
      initialLocation: '/welcome',
      routes: [
        GoRoute(
          path: '/welcome',
          builder: (_, __) => WelcomePage(
            sessionManager: sessionManager,
            showWidgetStep: false,
            loadGroups: loadGroups,
            requestNotificationPermission:
                requestPermission ?? () async => true,
          ),
        ),
        GoRoute(path: '/', builder: (_, __) => const Text('Start')),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  testWidgets('Rundgang ohne Anmeldung: überspringen, Erinnerung, fertig', (
    tester,
  ) async {
    var permissionAsked = false;
    await pumpWelcome(
      tester,
      requestPermission: () async {
        permissionAsked = true;
        return true;
      },
    );
    expect(await WelcomePage.isDone(), isFalse);

    expect(find.text('Willkommen bei Better Stundenplan'), findsOneWidget);
    await tap(tester, "Los geht's");
    expect(find.text('Dein Stundenplan'), findsOneWidget);
    await tap(tester, 'Überspringen');
    expect(find.text('IServ (freiwillig)'), findsOneWidget);
    await tap(tester, 'Überspringen');
    // Ohne Stundenplan lässt sich keine Gruppe prüfen, ohne IServ gibt es
    // keinen Kalender: weiter mit den Erinnerungen.
    expect(find.text('Erinnerungen'), findsOneWidget);
    await tap(tester, 'Weiter');
    expect(permissionAsked, isTrue);
    expect(find.text('Fertig!'), findsOneWidget);
    await tap(tester, 'Zum Stundenplan');

    expect(find.text('Start'), findsOneWidget);
    expect(await WelcomePage.isDone(), isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('homework_reminders_enabled'), isTrue);
  });

  testWidgets('Rundgang fragt nach den Gruppen aus dem Stundenplan', (
    tester,
  ) async {
    await pumpWelcome(
      tester,
      loggedIn: true,
      loadGroups: () async => {'B', 'A'},
    );
    await tap(tester, "Los geht's");
    expect(find.text('Stundenplan verbunden'), findsOneWidget);
    await tap(tester, 'Weiter');
    await tap(tester, 'Überspringen'); // IServ

    expect(find.text('Deine Kursgruppe'), findsOneWidget);
    expect(find.textContaining('die Gruppen A und B'), findsOneWidget);
    await tap(tester, 'Gruppe B');
    await tap(tester, 'Weiter');
    expect(find.text('Erinnerungen'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('timetable.group'), 'B');
  });

  testWidgets('Rundgang überspringt die Gruppe, wenn es keine gibt', (
    tester,
  ) async {
    await pumpWelcome(
      tester,
      loggedIn: true,
      loadGroups: () async => <String>{},
    );
    await tap(tester, "Los geht's");
    await tap(tester, 'Weiter');
    await tap(tester, 'Überspringen'); // IServ

    expect(find.text('Deine Kursgruppe'), findsNothing);
    expect(find.text('Erinnerungen'), findsOneWidget);
  });

  testWidgets('Rundgang fragt nach A/B, wenn der Plan nicht lädt', (
    tester,
  ) async {
    await pumpWelcome(tester, loggedIn: true, loadGroups: () async => null);
    await tap(tester, "Los geht's");
    await tap(tester, 'Weiter');
    await tap(tester, 'Überspringen'); // IServ

    expect(find.text('Deine Kursgruppe'), findsOneWidget);
    expect(find.text('Gruppe A'), findsOneWidget);
    expect(find.text('Gruppe B'), findsOneWidget);
  });

  testWidgets('Stundenplan-Login meldet E-Mail und Passwort an Autofill', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AuthenticationPage(
          sessionManager: SessionManager(
            storage: _NoStorage(),
            client: MockClient((_) async => http.Response('', 200)),
          ),
        ),
      ),
    );

    expect(find.byType(AutofillGroup), findsOneWidget);
    expect(_hints(tester), [
      [AutofillHints.email, AutofillHints.username],
      [AutofillHints.password],
    ]);
  });

  testWidgets('IServ-Login meldet Benutzername und Passwort an Autofill', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final session = IservSession(
      client: MockClient(
        (_) async => http.Response(
          '<html><body><input name="_username"></body></html>',
          200,
        ),
      ),
      baseUrl: 'https://schule.example.de/iserv',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: IservTasksView(session: session)),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }
    await tester.tap(find.widgetWithText(TextButton, 'Anmelden'));
    await tester.pump();

    expect(find.byType(AutofillGroup), findsOneWidget);
    expect(_hints(tester), [
      [AutofillHints.username],
      [AutofillHints.password],
    ]);
  });
}
