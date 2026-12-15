import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:better_stundenplan/components/group_settings_sheet.dart';
import 'package:better_stundenplan/components/iserv_login_form.dart';
import 'package:better_stundenplan/pages/home_page.dart';
import 'package:better_stundenplan/providers/teacher_directory_provider.dart';
import 'package:better_stundenplan/services/app_settings.dart';
import 'package:better_stundenplan/services/iserv_session.dart';
import 'package:better_stundenplan/services/session_manager.dart';
import 'package:better_stundenplan/services/teacher_directory.dart';
import 'session_manager_test.dart' show InMemoryCredentialStorage;

IservSession _fakeIserv() => IservSession(
  client: MockClient((request) async {
    if (request.method == 'GET' && request.url.path.endsWith('/login')) {
      return http.Response(
        '<html><body><form><input name="_username"></form></body></html>',
        200,
      );
    }
    if (request.method == 'GET') return http.Response('<p>Start</p>', 200);
    return http.Response('', 302, headers: {'location': '/iserv/'});
  }),
  baseUrl: 'https://schule.example.de/iserv',
);

void main() {
  setUpAll(() => initializeDateFormatting('de_DE'));

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('Hintergrund-Anmeldung', () {
    SessionManager manager(
      InMemoryCredentialStorage storage, {
      required Future<String?> Function(String, String) headless,
      bool timetableOnly = false,
      bool withIserv = true,
    }) => SessionManager(
      storage: storage,
      client: MockClient((_) async => http.Response('ok', 200)),
      headlessLogin: headless,
      iservCredentials: () async =>
          withIserv ? (username: 'max', password: 'geheim') : null,
      timetableOnly: () async => timetableOnly,
    );

    test('IServ-Modus meldet mit der unsichtbaren Web-Ansicht an', () async {
      final storage = InMemoryCredentialStorage();
      String? seen;
      final m = manager(
        storage,
        headless: (user, password) async {
          seen = '$user/$password';
          return 'PHPSESSID=neu';
        },
      );
      expect(await m.tryReAuthenticate(), isTrue);
      expect(seen, 'max/geheim');
      expect(storage.sessionId, 'PHPSESSID=neu');
      expect(m.interactiveLoginRequests.value, 0);
    });

    test('Scheitert sie, wird die sichtbare Anmeldung angefordert', () async {
      final m = manager(
        InMemoryCredentialStorage(),
        headless: (_, __) async => null,
      );
      expect(await m.tryReAuthenticate(), isFalse);
      expect(m.interactiveLoginRequests.value, 1);
    });

    test(
      'Nur Stundenplan und alte Anmeldungen nutzen E-Mail/Schülercode',
      () async {
        var headlessCalled = false;
        Future<String?> headless(String _, String __) async {
          headlessCalled = true;
          return null;
        }

        for (final onlyTimetable in [true, false]) {
          final storage = InMemoryCredentialStorage()
            ..email = 'a@b.de'
            ..password = 'code';
          final m = SessionManager(
            storage: storage,
            client: MockClient(
              (_) async => http.Response(
                '',
                200,
                headers: {'set-cookie': 'PHPSESSID=alt; path=/'},
              ),
            ),
            headlessLogin: headless,
            iservCredentials: () async =>
                onlyTimetable ? (username: 'max', password: 'x') : null,
            timetableOnly: () async => onlyTimetable,
          );
          expect(await m.tryReAuthenticate(), isTrue);
          expect(storage.sessionId, 'alt');
        }
        expect(headlessCalled, isFalse);
      },
    );
  });

  testWidgets('Einstellungen: Nur Stundenplan zeigt "Mit IServ anmelden"', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'timetable_only': true});
    var login = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GroupSettingsSheet(
            group: null,
            onChanged: (_) {},
            onIservLogin: () => login++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mit IServ-Kalender synchronisieren'), findsNothing);
    expect(find.text('Aufgaben-Dateien vorab laden'), findsNothing);
    expect(find.text('Kalendertermine'), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('iservLoginTile')));
    await tester.tap(find.byKey(const Key('iservLoginTile')));
    await tester.pumpAndSettle();
    expect(login, 1);
  });

  testWidgets('Einstellungen im IServ-Modus zeigen die IServ-Optionen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GroupSettingsSheet(group: null, onChanged: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mit IServ-Kalender synchronisieren'), findsOneWidget);
    expect(find.byKey(const Key('iservLoginTile')), findsNothing);
  });

  testWidgets('Mit IServ anmelden schaltet Nur Stundenplan aus', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'timetable_only': true});
    final manager = SessionManager(
      storage: InMemoryCredentialStorage()..sessionId = 'x',
    );
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => IservLoginPage(
                    sessionManager: manager,
                    iservSession: _fakeIserv(),
                    pageBuilder: (ctx, sm, user, pw) => Scaffold(
                      body: TextButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: Text('Web $user'),
                      ),
                    ),
                  ),
                ),
              );
            },
            child: const Text('öffnen'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('öffnen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'max');
    await tester.enterText(find.byType(TextField).last, 'pw');
    await tester.tap(find.text('Anmelden'));
    await tester.pumpAndSettle();
    expect(find.text('Web max'), findsOneWidget);
    await tester.tap(find.text('Web max'));
    await tester.pumpAndSettle();

    expect(result, isTrue);
    expect((await AppSettingsStore().load()).timetableOnly, isFalse);
  });

  testWidgets('Nur Stundenplan: keine untere Navigation', (tester) async {
    SharedPreferences.setMockInitialValues({'timetable_only': true});
    final manager = SessionManager(
      storage: InMemoryCredentialStorage()..sessionId = 'x',
      client: MockClient((_) async => http.Response('', 200)),
    );
    await manager.restoreSession();
    Future<void> pump() async {
      await tester.pumpWidget(
        MaterialApp(
          home: HomePage(
            title: 'Stundenplan',
            sessionManager: manager,
            teacherDirectory: TeacherDirectoryProvider(
              directory: TeacherDirectory(),
            ),
          ),
        ),
      );
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await pump();
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Mensa'), findsNothing);
    expect(find.text('Hausaufgaben'), findsNothing);

    // Gegenprobe: im IServ-Modus ist die Navigation da.
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const SizedBox());
    await pump();
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
