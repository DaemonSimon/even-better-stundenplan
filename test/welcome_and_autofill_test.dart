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
    expect(find.text('Mit IServ anmelden'), findsOneWidget);
    await tap(tester, 'Überspringen');
    // Ohne Anmeldung lässt sich keine Gruppe prüfen und es gibt keinen
    // Kalender: weiter mit den Erinnerungen.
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

  testWidgets('Rundgang fragt genau einmal nach der Anmeldung (IServ)', (
    tester,
  ) async {
    await pumpWelcome(tester, loadGroups: () async => {'A', 'B'});
    await tap(tester, "Los geht's");
    // Ein einziger Schritt "Mit IServ anmelden": ein Konto, ein Passwort.
    expect(find.byType(TextField), findsNWidgets(2));
    await tester.enterText(find.byType(TextField).first, 'max.muster');
    await tester.enterText(find.byType(TextField).last, 'richtig');
    await tap(tester, 'Anmelden');

    // Die Stundenplan-Anmeldung läuft automatisch mit denselben Daten.
    expect(loginPageShown, ('max.muster', 'richtig'));
    await tap(tester, 'Web fertig');
    // Weiter mit dem Kalender, nie wieder eine Anmeldung.
    expect(find.text('Klausuren im Plan'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tap(tester, 'Weiter');
    expect(find.text('Deine Kursgruppe'), findsOneWidget);
  });

  testWidgets('Falsches IServ-Passwort bleibt im Schritt', (tester) async {
    await pumpWelcome(tester);
    await tap(tester, "Los geht's");
    await tester.enterText(find.byType(TextField).first, 'max.muster');
    await tester.enterText(find.byType(TextField).last, 'falsch');
    await tap(tester, 'Anmelden');
    expect(loginPageShown, isNull);
    expect(find.text('Mit IServ anmelden'), findsOneWidget);
    expect(find.textContaining('abgelehnt'), findsOneWidget);
  });

  testWidgets('Nur Stundenplan: alter Login, kein IServ-Schritt', (
    tester,
  ) async {
    await pumpWelcome(tester, loadGroups: () async => null);
    await tap(tester, "Los geht's");
    await tap(tester, 'Nur Stundenplan');
    expect(find.text('Schülercode'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'a@b.de');
    await tester.enterText(find.byType(TextFormField).last, 'code');
    await tap(tester, 'Anmelden');

    // Kein Kalender-Schritt, direkt zur Gruppe.
    expect(find.text('Klausuren im Plan'), findsNothing);
    expect(find.text('Deine Kursgruppe'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('timetable_only'), isTrue);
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
    expect(find.text('Angemeldet'), findsOneWidget);
    await tap(tester, 'Weiter');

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

    expect(find.text('Deine Kursgruppe'), findsNothing);
    expect(find.text('Erinnerungen'), findsOneWidget);
  });

  testWidgets('Rundgang fragt nach A/B, wenn der Plan nicht lädt', (
    tester,
  ) async {
    await pumpWelcome(tester, loggedIn: true, loadGroups: () async => null);
    await tap(tester, "Los geht's");
    await tap(tester, 'Weiter');

    expect(find.text('Deine Kursgruppe'), findsOneWidget);
    expect(find.text('Gruppe A'), findsOneWidget);
    expect(find.text('Gruppe B'), findsOneWidget);
  });

  testWidgets('Anmeldeseite: IServ zuerst, Stundenplan-Login nur separat', (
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

    expect(find.byType(AutofillGroup), findsOneWidget);
    expect(_hints(tester), [
      [AutofillHints.username],
      [AutofillHints.password],
    ]);
    await tester.tap(find.text('Nur Stundenplan'));
    await tester.pump();
    expect(find.byType(AutofillGroup), findsOneWidget);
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
