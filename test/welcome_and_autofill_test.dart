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

class _MemoryStorage extends _NoStorage {
  String? id;
  @override
  Future<String?> getSessionId() async => id;
  @override
  Future<void> saveSessionId(String sessionId) async => id = sessionId;
}

/// Autofill-Hinweise aller Textfelder im Baum.
List<Iterable<String>?> _hints(WidgetTester tester) => [
  for (final field in tester.widgetList<TextField>(find.byType(TextField)))
    field.autofillHints,
];

(String, String)? loginPageShown;

/// IServ, das nur mit dem Passwort "richtig" anmeldet (kein Netzwerk).
IservSession _fakeIserv() => IservSession(
  client: MockClient((request) async {
    if (request.method == 'GET' && request.url.path.endsWith('/login')) {
      return http.Response(
        '<html><body><form><input name="_username">'
        '<input name="_password"><input name="_token" value="t"></form>'
        '</body></html>',
        200,
      );
    }
    if (request.method == 'GET') {
      return http.Response('<html><body>Dashboard</body></html>', 200);
    }
    final ok = request.bodyFields['_password'] == 'richtig';
    return ok
        ? http.Response('', 302, headers: {'location': '/iserv/'})
        : http.Response(
            '<html><body><form><input name="_username">'
            '<input name="_password"><div class="alert">falsch</div></form>'
            '</body></html>',
            200,
          );
  }),
  baseUrl: 'https://schule.example.de/iserv',
);

void main() {
  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> tapFilledButton(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.widgetWithText(FilledButton, text));
    await tester.tap(find.widgetWithText(FilledButton, text));
    await tester.pumpAndSettle();
  }

  Future<void> tapTextButton(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.widgetWithText(TextButton, text));
    await tester.tap(find.widgetWithText(TextButton, text));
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
    loginPageShown = null;
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final sessionManager = SessionManager(
      storage: loggedIn ? _LoggedInStorage() : _MemoryStorage(),
      client: MockClient(
        (_) async => http.Response(
          '',
          200,
          headers: {'set-cookie': 'PHPSESSID=neu; path=/'},
        ),
      ),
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
            iservSession: _fakeIserv(),
            loginPageBuilder: (ctx, sm, user, pw) {
              loginPageShown = (user, pw);
              return Scaffold(
                body: TextButton(
                  onPressed: () async {
                    await sm.loginWithSessionId('PHPSESSID=neu');
                    if (ctx.mounted) Navigator.of(ctx).pop(true);
                  },
                  child: const Text('Web fertig'),
                ),
              );
            },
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

  testWidgets('Rundgang: Stundenplan-Login zwingend, IServ optional', (
    tester,
  ) async {
    await pumpWelcome(tester, loadGroups: () async => <String>{});
    expect(await WelcomePage.isDone(), isFalse);

    expect(find.text('Willkommen bei Better Stundenplan'), findsOneWidget);
    await tapFilledButton(tester, "Los geht's");

    // Schritt 1: Stundenplan verbinden (E-Mail + Passwort)
    expect(find.text('Stundenplan verbinden'), findsOneWidget);
    expect(find.text('E-Mail'), findsOneWidget);
    expect(find.text('Passwort'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'a@b.de');
    await tester.enterText(find.byType(TextFormField).last, 'code');
    await tapFilledButton(tester, 'Anmelden');

    // Schritt 2: IServ anmelden anmelden - "Ohne IServ weiter" ist möglich
    expect(find.widgetWithText(FilledButton, 'Anmelden'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Ohne IServ weiter'));
    await tester.pumpAndSettle();

    // Ohne Gruppen: direkt Erinnerungen
    expect(find.text('Erinnerungen'), findsOneWidget);
    await tapFilledButton(tester, 'Weiter');

    expect(find.text('Fertig!'), findsOneWidget);
    await tapFilledButton(tester, 'Zum Stundenplan');

    expect(find.text('Start'), findsOneWidget);
    expect(await WelcomePage.isDone(), isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('homework_reminders_enabled'), isTrue);
    expect(prefs.getBool('timetable_only'), isTrue);
  });

  testWidgets('Rundgang mit IServ: Stundenplan dann IServ dann Kalender', (
    tester,
  ) async {
    await pumpWelcome(tester, loadGroups: () async => {'A', 'B'});
    await tapFilledButton(tester, "Los geht's");

    // Schritt 1: Stundenplan
    await tester.enterText(find.byType(TextFormField).first, 'a@b.de');
    await tester.enterText(find.byType(TextFormField).last, 'code');
    await tapFilledButton(tester, 'Anmelden');

    // Schritt 2: IServ anmelden - IServ-Account-Felder sind sichtbar
    expect(find.byType(TextField), findsNWidgets(2));
    await tester.enterText(find.byType(TextField).first, 'max.muster');
    await tester.enterText(find.byType(TextField).last, 'richtig');
    await tapFilledButton(tester, 'Anmelden');

    // Stundenplan-Web-Login wird aufgerufen
    expect(loginPageShown, ('max.muster', 'richtig'));
    await tap(tester, 'Web fertig');

    // Schritt 3: Kalender (nur mit IServ)
    expect(find.text('IServ Kalender & Aufgaben'), findsOneWidget);
    await tapFilledButton(tester, 'Weiter');

    // Schritt 4: Gruppe
    expect(find.text('Deine Kursgruppe'), findsOneWidget);
    expect(find.textContaining('die Gruppen A und B'), findsOneWidget);
    await tap(tester, 'Gruppe B');
    await tapFilledButton(tester, 'Weiter');

    // Schritt 5: Erinnerungen
    expect(find.text('Erinnerungen'), findsOneWidget);
    await tapFilledButton(tester, 'Weiter');

    expect(find.text('Fertig!'), findsOneWidget);
    await tapFilledButton(tester, 'Zum Stundenplan');

    expect(find.text('Start'), findsOneWidget);
    expect(await WelcomePage.isDone(), isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('timetable_only'), isFalse);
    expect(prefs.getString('timetable.group'), 'B');
  });

  testWidgets('Falsches IServ-Passwort bleibt im IServ-Schritt', (tester) async {
    await pumpWelcome(tester);
    await tapFilledButton(tester, "Los geht's");

    // Stundenplan-Login
    await tester.enterText(find.byType(TextFormField).first, 'a@b.de');
    await tester.enterText(find.byType(TextFormField).last, 'code');
    await tapFilledButton(tester, 'Anmelden');

    // IServ-Schritt
    expect(find.widgetWithText(FilledButton, 'Anmelden'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'max.muster');
    await tester.enterText(find.byType(TextField).last, 'falsch');
    await tapFilledButton(tester, 'Anmelden');

    expect(loginPageShown, isNull);
    expect(find.widgetWithText(FilledButton, 'Anmelden'), findsOneWidget);
    expect(find.textContaining('abgelehnt'), findsOneWidget);
  });

  testWidgets('Ohne IServ: keine Kalender- und Mensa-Features, Gruppe A/B-Fallback', (
    tester,
  ) async {
    await pumpWelcome(tester, loadGroups: () async => null);
    await tapFilledButton(tester, "Los geht's");

    // Stundenplan-Login
    await tester.enterText(find.byType(TextFormField).first, 'a@b.de');
    await tester.enterText(find.byType(TextFormField).last, 'code');
    await tapFilledButton(tester, 'Anmelden');

    // IServ überspringen
    await tapTextButton(tester, 'Ohne IServ weiter');

    // Kein Kalender-Schritt, aber Gruppe A/B-Fallback weil Plan nicht lädt
    expect(find.text('IServ Kalender & Aufgaben'), findsNothing);
    expect(find.text('Deine Kursgruppe'), findsOneWidget);
    expect(find.text('Gruppe A'), findsOneWidget);
    expect(find.text('Gruppe B'), findsOneWidget);
    await tap(tester, 'Gruppe B');
    await tapFilledButton(tester, 'Weiter');

    expect(find.text('Erinnerungen'), findsOneWidget);
    await tapFilledButton(tester, 'Weiter');

    expect(find.text('Fertig!'), findsOneWidget);
    await tapFilledButton(tester, 'Zum Stundenplan');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('timetable_only'), isTrue);
    expect(prefs.getString('timetable.group'), 'B');
  });

  testWidgets('Rundgang fragt nach den Gruppen aus dem Stundenplan', (
    tester,
  ) async {
    await pumpWelcome(
      tester,
      loggedIn: true,
      loadGroups: () async => {'B', 'A'},
    );
    await tapFilledButton(tester, "Los geht's");
    // Stundenplan schon verbunden -> "Angemeldet" → Weiter → IServ-Schritt
    expect(find.text('Angemeldet'), findsOneWidget);
    await tapFilledButton(tester, 'Weiter');
    expect(find.widgetWithText(FilledButton, 'Anmelden'), findsOneWidget);
    await tapTextButton(tester, 'Ohne IServ weiter');

    expect(find.text('Deine Kursgruppe'), findsOneWidget);
    expect(find.textContaining('die Gruppen A und B'), findsOneWidget);
    await tap(tester, 'Gruppe B');
    await tapFilledButton(tester, 'Weiter');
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
    await tapFilledButton(tester, "Los geht's");
    await tapFilledButton(tester, 'Weiter');
    await tapTextButton(tester, 'Ohne IServ weiter');

    expect(find.text('Deine Kursgruppe'), findsNothing);
    expect(find.text('Erinnerungen'), findsOneWidget);
  });

  testWidgets('Rundgang fragt nach A/B, wenn der Plan nicht lädt', (
    tester,
  ) async {
    await pumpWelcome(tester, loggedIn: true, loadGroups: () async => null);
    await tapFilledButton(tester, "Los geht's");
    await tapFilledButton(tester, 'Weiter');
    await tapTextButton(tester, 'Ohne IServ weiter');

    expect(find.text('Deine Kursgruppe'), findsOneWidget);
    expect(find.text('Gruppe A'), findsOneWidget);
    expect(find.text('Gruppe B'), findsOneWidget);
  });

  testWidgets('Anmeldeseite: Stundenplan zuerst, IServ danach optional', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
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

    // Default: Stundenplan-Login (E-Mail + Passwort)
    expect(find.byType(AutofillGroup), findsOneWidget);
    expect(_hints(tester), [
      [AutofillHints.email, AutofillHints.username],
      [AutofillHints.password],
    ]);
    expect(find.text('E-Mail'), findsOneWidget);
    expect(find.text('Passwort'), findsOneWidget);

    // Wechsel zu IServ
    await tester.tap(find.text('Anmelden'));
    await tester.pump();
    expect(find.byType(AutofillGroup), findsOneWidget);
    expect(find.text('IServ-Account der BBS Papenburg'), findsOneWidget);
    expect(find.text('Passwort'), findsOneWidget);

    // Zurück zum Stundenplan-Login
    await tester.tap(find.text('Stundenplan verbinden'));
    await tester.pump();
    expect(find.text('E-Mail'), findsOneWidget);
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