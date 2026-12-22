import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:better_stundenplan/components/class_card.dart';
import 'package:better_stundenplan/components/day_selector.dart';
import 'package:better_stundenplan/components/week_grid_view.dart';
import 'package:better_stundenplan/theme/app_palette.dart';
import 'package:better_stundenplan/components/group_settings_sheet.dart';
import 'package:better_stundenplan/components/stundenplan_widget.dart';
import 'package:better_stundenplan/models/timetable.dart';
import 'package:better_stundenplan/providers/teacher_directory_provider.dart';
import 'package:better_stundenplan/services/school_account.dart';
import 'package:better_stundenplan/services/group_preference.dart';
import 'package:better_stundenplan/services/iserv_calendar.dart';
import 'package:better_stundenplan/services/iserv_mapping.dart';
import 'package:better_stundenplan/services/secure_storage.dart';
import 'package:better_stundenplan/services/session_manager.dart';
import 'package:better_stundenplan/services/stundenplan_api.dart';
import 'package:better_stundenplan/services/stundenplan_repository.dart';
import 'package:better_stundenplan/services/teacher_directory.dart';
import 'package:better_stundenplan/services/timetable_cache.dart';

String fixture(String name) => File('test/fixtures/$name').readAsStringSync();

/// Plattencache, der path_provider nicht anspricht – path_provider
/// MethodChannel-Aufrufe werden unter Fake-Async nie aufgelöst und
/// würden den Test hängen lassen.
class _NoopDiskCache extends TimetableDiskCache {
  @override
  Future<void> save(String weekKey, WeeklyTimetable value) async {}

  @override
  Future<WeeklyTimetable?> load(String weekKey) async => null;
}

class InMemoryCredentialStorage implements CredentialStorage {
  String? sessionId;
  String? email;
  String? password;

  @override
  Future<String?> getSessionId() async => sessionId;

  @override
  Future<String?> getEmail() async => email;

  @override
  Future<String?> getPassword() async => password;

  @override
  Future<void> saveSessionId(String sessionId) async {
    this.sessionId = sessionId;
  }

  @override
  Future<void> saveCredentials({
    required String email,
    required String password,
  }) async {
    this.email = email;
    this.password = password;
  }

  @override
  Future<void> clear() async {
    sessionId = null;
    email = null;
    password = null;
  }
}

/// Wochenstart Montag, 10.08.2026 – Freitag ist der 14.08.2026 (Index 4).
Widget buildTestWidget(
  StundenplanRepository repository, {
  TimetableViewMode mode = TimetableViewMode.daily,
  int day = 4,
  DateTime Function()? clock,
  TeacherDirectoryProvider? teacherDirectory,
  String? group,
  List<IservCalendarEvent> calendarEvents = const [],
}) {
  return MaterialApp(
    home: Scaffold(
      body: StundenplanWidget(
        weekStart: DateTime(2026, 8, 10),
        viewMode: mode,
        selectedDayIndex: day,
        onDaySelected: (_) {},
        repository: repository,
        teacherDirectory: teacherDirectory,
        clock: clock,
        group: group,
        calendarEvents: calendarEvents,
      ),
    ),
  );
}

StundenplanRepository fixtureRepository(
  SessionManager manager,
  String fixtureName,
) {
  return StundenplanRepository(
    sessionManager: manager,
    api: StundenplanApi(
      client: MockClient(
        (request) async => http.Response(fixture(fixtureName), 200),
      ),
    ),
    cache: TimetableCache(disk: _NoopDiskCache()),
  );
}

/// Die Test-Apps nutzen das helle Standard-Theme.
final Color substituteRed = AppPalette.light.substitute;
final Color replacementOrange = AppPalette.light.replacement;

void main() {
  late SessionManager sessionManager;

  setUpAll(() async {
    await initializeDateFormatting('de_DE');
  });

  setUp(() async {
    // Kein echter Keystore in Tests: keine gespeicherten IServ-Zugangsdaten.
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    final storage = InMemoryCredentialStorage()..sessionId = 'valid-session';
    sessionManager = SessionManager(
      storage: storage,
      client: MockClient((request) async => http.Response('', 200)),
    );
    await sessionManager.checkAuthentication();
  });

  testWidgets('double hours are one card, parallel courses stay side by side', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    await tester.pumpWidget(buildTestWidget(repository));
    await tester.pumpAndSettle();

    // Block 1 = Doppelstunde Mathe (Stunde 1+2) -> EINE Karte, 90 Minuten.
    expect(find.text('Mathe'), findsOneWidget);
    expect(find.text('Müller'), findsWidgets);
    expect(find.text('101'), findsOneWidget);
    expect(find.text('1+2'), findsOneWidget);
    expect(find.text('08:10'), findsOneWidget);
    expect(find.text('09:40'), findsOneWidget);

    // Einzelstunden 3 (Deutsch) und 4 (Englisch) mit eigenen 45-Minuten-Zeiten.
    expect(find.text('Deutsch'), findsNWidgets(2)); // Stunde 3 und 8
    expect(find.text('102'), findsNWidgets(2));
    expect(
      find.text('Englisch'),
      findsNWidgets(2),
    ); // Stunde 4 und Doppelstunde 5+6
    expect(find.text('3'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('10:00'), findsOneWidget);
    expect(
      find.text('10:45'),
      findsNWidgets(2),
    ); // Ende Stunde 3, Beginn Stunde 4

    // Block 3 = Doppelstunde mit Parallelkursen (Englisch + Politik) -> eine Zeile.
    expect(find.text('5+6'), findsOneWidget);
    expect(find.text('Politik [Kl. 10]'), findsOneWidget);
    expect(find.text('201'), findsNWidgets(2));
    expect(find.text('202'), findsOneWidget);

    // Stunde 7 ist frei -> gestrichelte Free-Period-Karte.
    expect(find.text('Freie Stunde'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);

    // Mittagspause zwischen 6. und 7. Stunde.
    expect(find.textContaining('Mittagspause'), findsOneWidget);
  });

  testWidgets(
    'teacher shortcuts are replaced with full names from the directory',
    (tester) async {
      final repository = fixtureRepository(
        sessionManager,
        'week_with_double_hours.html',
      );
      final teacherDirectory = TeacherDirectoryProvider(
        initialEntries: const {
          'MÜLLER': TeacherEntry(kuerzel: 'Müller', fullName: 'Helga Müller'),
          'SCHMIDT': TeacherEntry(
            kuerzel: 'Schmidt',
            fullName: 'Peter Schmidt',
          ),
          'WEBER': TeacherEntry(kuerzel: 'Weber', fullName: 'Klaus Weber'),
        },
      );

      await tester.pumpWidget(
        buildTestWidget(repository, teacherDirectory: teacherDirectory),
      );
      await tester.pumpAndSettle();

      // Mathe (Block 1) und Politik (Block 3) haben Müller -> 2 volle Namen.
      expect(find.text('Helga Müller'), findsNWidgets(2));
      expect(find.text('Müller'), findsNothing);
      expect(find.text('Peter Schmidt'), findsNWidgets(2));
      expect(find.text('Schmidt'), findsNothing);
      expect(find.text('Klaus Weber'), findsNWidgets(2));
      expect(find.text('Weber'), findsNothing);

      // Detail-Modal: voller Name mit Kürzel in Klammern.
      await tester.tap(find.text('Mathe'));
      await tester.pumpAndSettle();

      expect(find.text('Helga Müller (Müller)'), findsOneWidget);
    },
  );

  testWidgets('keeps raw shortcuts when the directory has no entry', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    await tester.pumpWidget(buildTestWidget(repository));
    await tester.pumpAndSettle();

    expect(find.text('Müller'), findsNWidgets(2));
    expect(find.text('Schmidt'), findsNWidgets(2));
    expect(find.text('Weber'), findsNWidgets(2));
  });

  testWidgets('prefixed shortcuts keep the prefix and resolve the name', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_prefixed_teacher.html',
    );
    final teacherDirectory = TeacherDirectoryProvider(
      initialEntries: const {
        'KREP': TeacherEntry(kuerzel: 'KREP', fullName: 'Maren Krep'),
        'MÜLLER': TeacherEntry(kuerzel: 'Müller', fullName: 'Helga Müller'),
      },
    );

    await tester.pumpWidget(
      buildTestWidget(repository, teacherDirectory: teacherDirectory),
    );
    await tester.pumpAndSettle();

    // Präfix "A:" bleibt erhalten, Kürzel wird zum vollen Namen aufgelöst.
    expect(find.text('A: Maren Krep'), findsOneWidget);
    expect(find.text('A:KREP'), findsNothing);
    expect(find.text('Helga Müller'), findsOneWidget);

    // Detail-Modal zeigt Präfix + vollen Namen (Kürzel ohne Präfix).
    await tester.tap(find.text('Mathe'));
    await tester.pumpAndSettle();
    expect(find.text('A: Maren Krep (KREP)'), findsOneWidget);
  });

  testWidgets('group filter shows only the chosen group and strips prefixes', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_groups.html',
    );
    final teacherDirectory = TeacherDirectoryProvider(
      initialEntries: const {
        'KREP': TeacherEntry(kuerzel: 'KREP', fullName: 'Maren Krep'),
        'KRAUS': TeacherEntry(kuerzel: 'KRAUS', fullName: 'Knut Krause'),
      },
    );
    Widget base(String? group) => buildTestWidget(
      repository,
      teacherDirectory: teacherDirectory,
      group: group,
    );

    // Ohne Gruppe: beide Kurse nebeneinander, Präfixe bleiben erhalten.
    await tester.pumpWidget(base(null));
    await tester.pumpAndSettle();
    expect(find.text('A: Maren Krep'), findsOneWidget);
    expect(find.text('B: Knut Krause'), findsOneWidget);
    expect(find.text('Mathe'), findsOneWidget);
    expect(find.text('Englisch'), findsOneWidget);

    // Gruppe A: nur A-Kurs, Präfix aus Fach/Lehrkraft entfernt (Regel 5).
    await tester.pumpWidget(base('A'));
    await tester.pumpAndSettle();
    expect(find.text('Maren Krep'), findsOneWidget);
    expect(find.text('A: Maren Krep'), findsNothing);
    expect(find.text('B: Knut Krause'), findsNothing);
    expect(find.text('Englisch'), findsNothing);
    expect(find.text('Mathe'), findsOneWidget);

    // Gruppe B: nur B-Kurs.
    await tester.pumpWidget(base('B'));
    await tester.pumpAndSettle();
    expect(find.text('Knut Krause'), findsOneWidget);
    expect(find.text('A: Maren Krep'), findsNothing);
    expect(find.text('Mathe'), findsNothing);
  });

  testWidgets('detail modal strips group prefixes when a group is active', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_groups.html',
    );
    final teacherDirectory = TeacherDirectoryProvider(
      initialEntries: const {
        'KREP': TeacherEntry(kuerzel: 'KREP', fullName: 'Maren Krep'),
      },
    );

    await tester.pumpWidget(
      buildTestWidget(
        repository,
        teacherDirectory: teacherDirectory,
        group: 'A',
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mathe'));
    await tester.pumpAndSettle();

    expect(find.text('Maren Krep (KREP)'), findsOneWidget);
    expect(find.text('A: Maren Krep (KREP)'), findsNothing);
  });

  test('SharedPreferencesGroupStore persists and clears the group', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SharedPreferencesGroupStore();

    expect(await store.getGroup(), isNull);

    await store.saveGroup('a');
    expect(await store.getGroup(), 'A');

    await store.saveGroup(null);
    expect(await store.getGroup(), isNull);
  });

  testWidgets(
    'group settings sheet offers flat A/B buttons and reports the choice',
    (tester) async {
      String? chosen;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showGroupSettingsSheet(
                  context,
                  group: 'A',
                  onChanged: (value) => chosen = value,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('Einstellungen'), findsOneWidget);
      expect(find.text('Kursgruppe'), findsOneWidget);
      expect(find.text('Hausaufgaben'), findsOneWidget);
      expect(find.text('Kalendertermine'), findsOneWidget);

      await tester.tap(find.text('B'));
      await tester.pumpAndSettle();

      expect(chosen, 'B');
    },
  );

  testWidgets('live-lesson highlight only shows on the current day', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );
    // Freitag 14.08.2026, 08:30 -> laufende Stunde 1+2 (08:10-09:40).
    DateTime clock() => DateTime(2026, 8, 14, 8, 30);

    // Anderer Tag (Montag) bei gleicher Uhrzeit: keine blaue Markierung.
    await tester.pumpWidget(buildTestWidget(repository, day: 0, clock: clock));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.radio_button_checked), findsNothing);

    // Heute (Freitag): die laufende Stunde ist markiert.
    await tester.pumpWidget(buildTestWidget(repository, day: 4, clock: clock));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.radio_button_checked), findsWidgets);
  });

  testWidgets('settings sheet logs out after confirmation', (tester) async {
    var loggedOut = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showGroupSettingsSheet(
                context,
                group: null,
                onChanged: (_) {},
                onLogout: () => loggedOut++,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final logout = find.text('Vom Stundenplan abmelden');
    await tester.scrollUntilVisible(logout, 100);
    await tester.tap(logout);
    await tester.pumpAndSettle();
    expect(loggedOut, 0); // erst nach Bestätigung

    await tester.tap(find.widgetWithText(FilledButton, 'Abmelden'));
    await tester.pumpAndSettle();

    expect(loggedOut, 1);
    expect(find.text('Einstellungen'), findsNothing); // Sheet geschlossen
  });

  testWidgets('settings sheet shows the installed app version', (tester) async {
    PackageInfo.setMockInitialValues(
      appName: 'Better Stundenplan',
      packageName: 'app.betterstundenplan',
      version: '9.8.7',
      buildNumber: '42',
      buildSignature: '',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showGroupSettingsSheet(
                context,
                group: null,
                onChanged: (_) {},
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final version = find.text('Version 9.8.7');
    await tester.scrollUntilVisible(version, 100);
    expect(version, findsOneWidget);
  });

  testWidgets('tapping the teacher name offers the school website link', (
    tester,
  ) async {
    SchoolAccount.active.value = true;
    addTearDown(() => SchoolAccount.active.value = false);
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );
    final teacherDirectory = TeacherDirectoryProvider(
      initialEntries: const {
        'MÜLLER': TeacherEntry(
          kuerzel: 'Müller',
          fullName: 'Helga Müller',
          photoUrl: 'https://start.bbs-papenburg.de/images/mueller.jpg',
        ),
      },
    );

    await tester.pumpWidget(
      buildTestWidget(repository, teacherDirectory: teacherDirectory),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mathe'));
    await tester.pumpAndSettle();

    expect(find.text('Helga Müller (Müller)'), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);

    // Name antippen -> Dialog mit Link zur Schulwebsite.
    await tester.tap(find.text('Helga Müller (Müller)'));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text('Foto ansehen'), findsOneWidget);
  });

  testWidgets('teacher name is a link when photo URL is available', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );
    final teacherDirectory = TeacherDirectoryProvider(
      initialEntries: const {
        'MÜLLER': TeacherEntry(
          kuerzel: 'Müller',
          fullName: 'Helga Müller',
          photoUrl: 'https://start.bbs-papenburg.de/images/mueller.jpg',
        ),
      },
    );

    await tester.pumpWidget(
      buildTestWidget(repository, teacherDirectory: teacherDirectory),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mathe'));
    await tester.pumpAndSettle();

    expect(find.text('Helga Müller (Müller)'), findsOneWidget);
    // Mit photoUrl: Link zum Foto-Dialog.
    await tester.tap(find.text('Helga Müller (Müller)'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text('Foto ansehen'), findsOneWidget);
  });

  testWidgets('teacher row is not tappable without a photo', (tester) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );
    final teacherDirectory = TeacherDirectoryProvider(
      initialEntries: const {
        'MÜLLER': TeacherEntry(kuerzel: 'Müller', fullName: 'Helga Müller'),
      },
    );

    await tester.pumpWidget(
      buildTestWidget(repository, teacherDirectory: teacherDirectory),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mathe'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Helga Müller (Müller)'));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets(
    'full substitution card shows orange substitute and struck original',
    (tester) async {
      final repository = fixtureRepository(
        sessionManager,
        'week_vertretung.html',
      );
      final teacherDirectory = TeacherDirectoryProvider(
        initialEntries: const {
          'BSMT': TeacherEntry(kuerzel: 'BSMT', fullName: 'Bernd Smit'),
          'BDET': TeacherEntry(
            kuerzel: 'BDET',
            fullName: 'Birgit Deut',
            photoUrl: 'https://start.bbs-papenburg.de/images/bdet.jpg',
          ),
        },
      );

      await tester.pumpWidget(
        buildTestWidget(
          repository,
          day: 0, // Montag: Stunde 3+4 ist vertreten (BSMT -> BDET).
          teacherDirectory: teacherDirectory,
        ),
      );
      await tester.pumpAndSettle();

      // Bei einer Vertretung werden Vertreter und Originallehrkraft angezeigt.
      expect(find.text('Birgit Deut'), findsOneWidget);
      expect(find.text('Bernd Smit'), findsOneWidget);

      // Vertreter und durchgestrichene Originallehrkraft sind rot.
      final subText = tester.widget<Text>(find.text('Birgit Deut'));
      expect(subText.style?.color, replacementOrange);
      final oldText = tester.widget<Text>(find.text('Bernd Smit'));
      expect(oldText.style?.color, substituteRed);
      expect(oldText.style?.decoration, TextDecoration.lineThrough);
      expect(oldText.style?.decorationColor, substituteRed);
      // Ganzer Block vertreten: die Stunden stehen nur in der Zeitspalte.
      expect(find.textContaining('. Std'), findsNothing);
    },
  );

  group('team teaching without subject (Do/Fr 7+8)', () {
    TeacherDirectoryProvider directory() => TeacherDirectoryProvider(
      initialEntries: const {
        'SWET': TeacherEntry(kuerzel: 'SWET', fullName: 'Jens Schwede'),
        'SYEP': TeacherEntry(kuerzel: 'SYEP', fullName: 'Sylvia Eppen'),
      },
    );

    testWidgets('two teachers in one room are one 7+8 card', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          fixtureRepository(sessionManager, 'week_team_teaching.html'),
          day: 3, // Donnerstag
          teacherDirectory: directory(),
          clock: () => DateTime(2026, 8, 13, 7),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('7+8'), findsOneWidget);
      expect(find.text('7'), findsNothing);
      expect(find.text('8'), findsNothing);
      // Eine Karte mit beiden Lehrkräften, nicht zwei Karten.
      expect(find.text('Jens Schwede, Sylvia Eppen'), findsOneWidget);
      expect(find.text('B004'), findsOneWidget);
    });

    testWidgets('a substituted team teacher stays in the same 7+8 card', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestWidget(
          fixtureRepository(sessionManager, 'week_team_teaching.html'),
          day: 4, // Freitag: SYEP wird von SWET vertreten.
          teacherDirectory: directory(),
          clock: () => DateTime(2026, 8, 14, 7),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('7+8'), findsOneWidget);
      expect(find.text('B004'), findsOneWidget);
      // Je Lehrkraft eine Zeile über beide Stunden.
      expect(find.text('7+8. Std'), findsNWidgets(2));
      final struck = tester.widget<Text>(find.text('Sylvia Eppen'));
      expect(struck.style?.decoration, TextDecoration.lineThrough);
      expect(find.text('Jens Schwede'), findsNWidgets(2));
    });
  });

  group('homework entry from a lesson', () {
    Future<void> enterHomework(WidgetTester tester, Finder card) async {
      await tester.tap(card);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Hausaufgaben'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hausaufgabe eintragen'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Seite 42');
      await tester.tap(find.text('Speichern'));
      await tester.pumpAndSettle();
    }

    testWidgets('works for a lesson with a subject', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          fixtureRepository(sessionManager, 'week_vertretung.html'),
          day: 0,
        ),
      );
      await tester.pumpAndSettle();

      await enterHomework(tester, find.text('Sport'));

      expect(find.text('Seite 42'), findsOneWidget);
      expect((await TempAssignmentStore().load()).single.title, 'Seite 42');
    });

    testWidgets('works for a lesson without a subject', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          fixtureRepository(sessionManager, 'week_team_teaching.html'),
          day: 3, // Donnerstag 7+8: Teamteaching ohne Fach
          clock: () => DateTime(2026, 8, 13, 7),
        ),
      );
      await tester.pumpAndSettle();

      await enterHomework(tester, find.text('B004'));

      expect(find.text('Seite 42'), findsOneWidget);
      final stored = (await TempAssignmentStore().load()).single;
      expect(stored.title, 'Seite 42');
      expect(stored.periods, [7, 8]);
    });
  });

  testWidgets('tapping a substitute in the detail modal offers its link', (
    tester,
  ) async {
    SchoolAccount.active.value = true;
    addTearDown(() => SchoolAccount.active.value = false);
    final repository = fixtureRepository(
      sessionManager,
      'week_vertretung.html',
    );
    final teacherDirectory = TeacherDirectoryProvider(
      initialEntries: const {
        'BSMT': TeacherEntry(kuerzel: 'BSMT', fullName: 'Bernd Smit'),
        'BDET': TeacherEntry(
          kuerzel: 'BDET',
          fullName: 'Birgit Deut',
          photoUrl: 'https://start.bbs-papenburg.de/images/bdet.jpg',
        ),
      },
    );

    await tester.pumpWidget(
      buildTestWidget(repository, day: 0, teacherDirectory: teacherDirectory),
    );
    await tester.pumpAndSettle();

    // Karte antippen -> Detail-Modal; im Modal ist der Vertreter rot und
    // per Tap auf sein Portrait-Foto klickbar.
    await tester.tap(find.text('Sport'));
    await tester.pumpAndSettle();

    final subName = find.text('Birgit Deut (BDET)');
    expect(subName, findsOneWidget);

    await tester.tap(subName);
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text('Foto ansehen'), findsOneWidget);
  });

  testWidgets('detail modal shows substitute left and struck original right', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_vertretung.html',
    );
    final teacherDirectory = TeacherDirectoryProvider(
      initialEntries: const {
        'BSMT': TeacherEntry(kuerzel: 'BSMT', fullName: 'Bernd Smit'),
        'BDET': TeacherEntry(
          kuerzel: 'BDET',
          fullName: 'Birgit Deut',
          photoUrl: 'https://start.bbs-papenburg.de/images/bdet.jpg',
        ),
      },
    );

    await tester.pumpWidget(
      buildTestWidget(repository, day: 0, teacherDirectory: teacherDirectory),
    );
    await tester.pumpAndSettle();

    // Karte (am Fach-Label) antippen -> Detail-Modal, das Fach Sport.
    await tester.tap(find.text('Sport'));
    await tester.pumpAndSettle();

    // Modal ist offen, beide Lehrer sichtbar: Vertreter links (rot),
    // Original rechts (durchgestrichen).
    final substitute = tester.widget<Text>(find.text('Birgit Deut (BDET)'));
    final original = tester.widget<Text>(find.text('Bernd Smit (BSMT)'));

    expect(substitute.style?.color, replacementOrange);
    expect(original.style?.decoration, TextDecoration.lineThrough);
  });

  testWidgets('shows the network error state', (tester) async {
    final repository = StundenplanRepository(
      sessionManager: sessionManager,
      api: StundenplanApi(
        client: MockClient((_) async => throw http.ClientException('boom')),
      ),
      cache: TimetableCache(disk: _NoopDiskCache()),
    );

    await tester.pumpWidget(buildTestWidget(repository));
    await tester.pumpAndSettle();

    expect(find.textContaining('Netzwerkfehler'), findsOneWidget);
  });

  testWidgets('shows the expired-session state with a login button', (
    tester,
  ) async {
    final repository = StundenplanRepository(
      sessionManager: sessionManager,
      api: StundenplanApi(
        client: MockClient(
          (_) async => http.Response(
            '',
            302,
            headers: {'location': '/'},
            isRedirect: true,
          ),
        ),
      ),
      cache: TimetableCache(disk: _NoopDiskCache()),
    );

    await tester.pumpWidget(buildTestWidget(repository));
    await tester.pumpAndSettle();

    expect(find.textContaining('Sitzung abgelaufen'), findsOneWidget);
    // Der Retry-Button führt zur erneuten Anmeldung (/authenticate)
    expect(find.textContaining('Erneut versuchen'), findsOneWidget);
  });

  testWidgets('weekly mode shows the IServ tasks view', (tester) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    await tester.pumpWidget(
      buildTestWidget(repository, mode: TimetableViewMode.weekly),
    );
    await tester.pumpAndSettle();

    // Lokale Aufgaben bleiben ohne IServ-Login erreichbar.
    expect(find.text('IServ-Anmeldung'), findsNothing);
    expect(find.text('Keine offenen Aufgaben'), findsOneWidget);
    expect(find.byTooltip('Hausaufgabe eintragen'), findsNothing);
    expect(find.widgetWithText(TextButton, 'Anmelden'), findsOneWidget);
    expect(find.text('Von IServ abmelden'), findsNothing);

    await tester.tap(find.widgetWithText(TextButton, 'Anmelden'));
    await tester.pumpAndSettle();
    expect(find.text('Zurück zu lokalen Aufgaben'), findsNothing);
  });

  testWidgets('weekly mode shows the tasks view even if the timetable fails', (
    tester,
  ) async {
    final repository = StundenplanRepository(
      sessionManager: sessionManager,
      api: StundenplanApi(
        client: MockClient((_) async => throw http.ClientException('offline')),
      ),
      cache: TimetableCache(disk: _NoopDiskCache()),
    );

    await tester.pumpWidget(
      buildTestWidget(repository, mode: TimetableViewMode.weekly),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Netzwerkfehler'), findsNothing);
    expect(find.text('Keine offenen Aufgaben'), findsOneWidget);
  });

  testWidgets('tasks view lists calendar events of the next two weeks', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    await tester.pumpWidget(
      buildTestWidget(
        repository,
        mode: TimetableViewMode.weekly,
        clock: () => DateTime(2026, 8, 10, 7),
        calendarEvents: [
          IservCalendarEvent(
            id: 'past-event',
            title: 'Vorbei',
            start: DateTime(2026, 8, 7, 8),
          ),
          IservCalendarEvent(
            id: 'soon-event',
            title: 'Wandertag',
            start: DateTime(2026, 8, 12, 8),
            description: 'Treffen am Haupteingang',
          ),
          IservCalendarEvent(
            id: 'exam',
            title: 'Klausur Mathe',
            start: DateTime(2026, 8, 20, 8, 10),
          ),
          IservCalendarEvent(
            id: 'far-event',
            title: 'Zu weit weg',
            start: DateTime(2026, 8, 30, 8),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    // Klausuren stehen in einem eigenen Bereich vor den übrigen Terminen.
    expect(find.text('Klausuren (nächste 2 Wochen: 1)'), findsOneWidget);
    expect(find.text('Weitere Termine'), findsOneWidget);
    expect(find.text('Wandertag'), findsOneWidget);
    expect(find.text('Treffen am Haupteingang'), findsOneWidget);
    expect(find.text('Klausur Mathe'), findsOneWidget);
    expect(find.text('Vorbei'), findsNothing);
    expect(find.text('Zu weit weg'), findsNothing);
  });

  testWidgets(
    'a lesson shows one calendar icon and opens full same-day event details',
    (tester) async {
      final repository = fixtureRepository(
        sessionManager,
        'week_with_double_hours.html',
      );

      await tester.pumpWidget(
        buildTestWidget(
          repository,
          day: 4,
          calendarEvents: [
            IservCalendarEvent(
              id: 'event-one',
              title: 'Mathearbeit',
              start: DateTime(2026, 8, 14, 8, 15),
              end: DateTime(2026, 8, 14, 8, 45),
              description: 'Kapitel 2 bis 5',
            ),
            IservCalendarEvent(
              id: 'event-two',
              title: 'Abgabe',
              start: DateTime(2026, 8, 14, 9),
              end: DateTime(2026, 8, 14, 9, 20),
              description: 'Arbeitsblatt vollständig bearbeiten',
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      final calendarButton = find.byTooltip('Kalendereinträge anzeigen');
      expect(calendarButton, findsOneWidget);
      await tester.tap(calendarButton);
      await tester.pumpAndSettle();

      expect(find.text('Mathearbeit'), findsOneWidget);
      expect(find.text('Kapitel 2 bis 5'), findsOneWidget);
      expect(find.text('Abgabe'), findsOneWidget);
      expect(find.text('Arbeitsblatt vollständig bearbeiten'), findsOneWidget);
    },
  );

  testWidgets('an exam turns the lesson card red and shows its description', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    await tester.pumpWidget(
      buildTestWidget(
        repository,
        day: 4,
        calendarEvents: [
          IservCalendarEvent(
            id: 'exam',
            title: 'Klausur Deutsch (Klausur) - ITA26-1',
            start: DateTime(2026, 8, 14, 8, 10),
            end: DateTime(2026, 8, 14, 9, 40),
            description: 'Erörterung, Wörterbuch erlaubt',
            calendar: 'Klausurplan',
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    // Karten im Block 1+2 sind als Klausur markiert, die übrigen nicht.
    final cards = tester.widgetList<ClassCard>(find.byType(ClassCard));
    expect(cards.where((c) => c.isExam), isNotEmpty);
    expect(cards.where((c) => !c.isExam), isNotEmpty);
    for (final card in cards.where((c) => c.isExam)) {
      expect(card.blockTime.start, const TimeOfDay(hour: 8, minute: 10));
    }

    await tester.tap(find.byTooltip('Kalendereinträge anzeigen'));
    await tester.pumpAndSettle();

    // Ein einzelner Termin öffnet direkt die ganze Termin-Seite.
    expect(find.text('Klausur Deutsch'), findsOneWidget);
    expect(
      find.text('Erörterung, Wörterbuch erlaubt', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.text('Kalender: Klausurplan', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('live double hour gets the live frame, no JETZT badge', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    // 08:30 -> Block 1 (08:10–09:40) läuft.
    await tester.pumpWidget(
      buildTestWidget(repository, clock: () => DateTime(2026, 8, 14, 8, 30)),
    );
    await tester.pumpAndSettle();

    // Das "JETZT"-Badge existiert nicht mehr; die Zeit zeigt die rote Linie.
    expect(find.text('JETZT'), findsNothing);
    // Kein Minuten-Badge/Fortschrittsleiste an Live-Karten.
    expect(find.textContaining('MIN'), findsNothing);
  });

  testWidgets('single-hour lessons track their own 45-minute window', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    // 10:30 -> Stunde 3 (10:00–10:45) läuft; Stunde 4 (10:45) ist
    // dringend -> Puls-Glow animiert endlos, daher kein pumpAndSettle.
    await tester.pumpWidget(
      buildTestWidget(repository, clock: () => DateTime(2026, 8, 14, 10, 30)),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    // Kein "JETZT"-Badge, kein Minuten-Badge/Fortschrittsleiste.
    expect(find.text('JETZT'), findsNothing);
    expect(find.textContaining('MIN'), findsNothing);
  });

  testWidgets('no live badge outside school hours', (tester) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    // 15:30 -> nach Stunde 8, kein Unterricht mehr.
    await tester.pumpWidget(
      buildTestWidget(repository, clock: () => DateTime(2026, 8, 14, 15, 30)),
    );
    await tester.pumpAndSettle();

    expect(find.text('JETZT'), findsNothing);
  });

  testWidgets('red now line marks the current position in the day', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );
    var clock = DateTime(2026, 8, 14, 9, 0); // Freitag, Block 1 läuft

    await tester.pumpWidget(buildTestWidget(repository, clock: () => clock));
    await tester.pumpAndSettle();

    // Linie sichtbar, mit Uhrzeit-Pille der aktuellen Zeit.
    expect(find.byKey(const Key('now-line')), findsOneWidget);
    expect(find.text('09:00'), findsOneWidget);
    final top1 = tester.getTopLeft(find.byKey(const Key('now-line'))).dy;
    expect(top1, greaterThan(0));

    // 12:50 -> Block 3 (5+6) läuft: Linie ist weiter unten.
    clock = DateTime(2026, 8, 14, 12, 50);
    await tester.pumpWidget(buildTestWidget(repository, clock: () => clock));
    await tester.pumpAndSettle();

    final top2 = tester.getTopLeft(find.byKey(const Key('now-line'))).dy;
    expect(top2, greaterThan(top1));
    expect(find.text('12:50'), findsOneWidget);
  });

  testWidgets('no now line before the school day starts', (tester) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    // 07:30 -> vor Block 1 (08:10): keine Linie, keine Uhrzeit-Pille.
    await tester.pumpWidget(
      buildTestWidget(repository, clock: () => DateTime(2026, 8, 14, 7, 30)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('now-line')), findsNothing);
    expect(find.text('07:30'), findsNothing);
  });

  testWidgets('now line appears exactly at the start of the first lesson', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    // 08:10 -> Block 1 beginnt: Linie wird sichtbar (oben).
    await tester.pumpWidget(
      buildTestWidget(repository, clock: () => DateTime(2026, 8, 14, 8, 10)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('now-line')), findsOneWidget);
  });

  testWidgets('no now line after the school day ends', (tester) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    // 15:30 -> nach Stunde 8 (15:00): keine Linie, keine Uhrzeit-Pille.
    await tester.pumpWidget(
      buildTestWidget(repository, clock: () => DateTime(2026, 8, 14, 15, 30)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('now-line')), findsNothing);
    expect(find.text('15:30'), findsNothing);
  });

  testWidgets('no now line on a day that is not today', (tester) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    // Dienstag gewählt (Index 1), Uhrzeit am Freitag -> nicht "heute".
    await tester.pumpWidget(
      buildTestWidget(
        repository,
        day: 1,
        clock: () => DateTime(2026, 8, 14, 9, 0),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('now-line')), findsNothing);
    expect(find.text('09:00'), findsNothing);
  });

  testWidgets(
    'a day without afternoon shows no Mittagspause and ends at lunch',
    (tester) async {
      final repository = fixtureRepository(
        sessionManager,
        'week_ends_at_lunch.html',
      );

      await tester.pumpWidget(buildTestWidget(repository));
      await tester.pumpAndSettle();

      // Kein Nachmittagsunterricht: die Mittagspause entfällt komplett,
      // nach der letzten Stunde endet der Tag: keine "Freie Stunde"-Karten,
      // keine 7./8. Stunde.
      expect(find.textContaining('Mittagspause'), findsNothing);
      expect(find.text('Freie Stunde'), findsNothing);
      expect(find.text('7'), findsNothing);
      expect(find.text('8'), findsNothing);
      expect(find.text('Englisch'), findsOneWidget); // Block 3 (5+6) noch da
    },
  );

  testWidgets('a late start shows one "Frei bis" line instead of free cards', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_starts_late.html',
    );

    await tester.pumpWidget(buildTestWidget(repository, day: 0));
    await tester.pumpAndSettle();

    // Montag beginnt erst mit der 7. Stunde: keine sechs Freistunden-Karten,
    // keine Mittagspause, sondern eine Zeile.
    expect(
      find.text('Frei bis 13:45 · Unterricht ab der 7. Stunde'),
      findsOneWidget,
    );
    expect(find.text('Freie Stunde'), findsNothing);
    expect(find.textContaining('Mittagspause'), findsNothing);
    expect(find.text('7+8'), findsOneWidget);
  });

  testWidgets('a holiday shows one line instead of the lessons', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_ends_at_lunch.html',
    );

    // Freitag, 14.08.2026 liegt in erfundenen Ferien.
    await tester.pumpWidget(
      buildTestWidget(
        repository,
        calendarEvents: [
          IservCalendarEvent(
            id: 'f1',
            title: 'Sommerferien',
            start: DateTime(2026, 8, 13),
            end: DateTime(2026, 8, 25),
            source: 'holiday',
          ),
          IservCalendarEvent(
            id: 'f2',
            title: 'Feiertag',
            start: DateTime(2026, 8, 14),
            end: DateTime(2026, 8, 15),
            source: 'holiday',
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sommerferien'), findsOneWidget);
    expect(find.textContaining('bis Mo., 24.08.'), findsOneWidget);
    expect(find.textContaining('Feiertag'), findsOneWidget);
    expect(find.text('Mathe'), findsNothing);
    expect(find.text('1+2'), findsNothing);
  });

  testWidgets('few blocks stretch evenly to fill the screen height', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_ends_at_lunch.html',
    );

    await tester.pumpWidget(buildTestWidget(repository));
    await tester.pumpAndSettle();

    // Nur 3 Blöcke (1+2, 3+4, 5+6) auf dem Test-Screen: Die Karten werden
    // deutlich über ihre natürliche Höhe gestreckt ...
    final cardHeights = [
      for (final card in tester.widgetList<ClassCard>(find.byType(ClassCard)))
        tester.getSize(find.byWidget(card)).height,
    ];
    expect(cardHeights, isNotEmpty);
    for (final h in cardHeights) {
      expect(h, greaterThan(100));
    }

    // ... und füllen den Screen bis fast ganz unten (kein leerer Raum).
    final lastBottom = tester.getBottomLeft(find.byType(ClassCard).last).dy;
    expect(lastBottom, greaterThan(480));

    // Gleichmäßige Aufteilung: alle Zeilen exakt gleich hoch.
    for (final h in cardHeights) {
      expect(h, closeTo(cardHeights.first, 0.5));
    }
  });

  testWidgets('now line hides during the Mittagspause, no countdown pill', (
    tester,
  ) async {
    // Tag MIT Nachmittagsunterricht (8. Stunde): Mittagspause sichtbar.
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    // Block 3 läuft noch (12:50) -> Linie sichtbar, kein Countdown.
    await tester.pumpWidget(
      buildTestWidget(repository, clock: () => DateTime(2026, 8, 14, 12, 50)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('now-line')), findsOneWidget);
    expect(find.textContaining('Endet in'), findsNothing);

    // Während der Mittagspause: Linie weg, kein Countdown-Pill mehr.
    await tester.pumpWidget(
      buildTestWidget(repository, clock: () => DateTime(2026, 8, 14, 13, 25)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('now-line')), findsNothing);
    expect(find.textContaining('Endet in'), findsNothing);

    await tester.pumpWidget(
      buildTestWidget(repository, clock: () => DateTime(2026, 8, 14, 13, 40)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('now-line')), findsNothing);
    expect(find.textContaining('Endet in'), findsNothing);

    // Nach der Pause läuft die 8. Stunde (14:30):
    // Linie wieder da, Countdown verschwunden.
    await tester.pumpWidget(
      buildTestWidget(repository, clock: () => DateTime(2026, 8, 14, 14, 30)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('now-line')), findsOneWidget);
    expect(find.textContaining('Endet in'), findsNothing);
  });

  testWidgets('now line sits exactly on the card top at block start', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    // Exakt 08:10 -> Block 1 beginnt: Linie auf der Oberkante der Karte.
    await tester.pumpWidget(
      buildTestWidget(repository, clock: () => DateTime(2026, 8, 14, 8, 10)),
    );
    await tester.pumpAndSettle();

    final lineDy = tester.getTopLeft(find.byKey(const Key('now-line'))).dy;
    // Exakte Ausrichtung mit der Oberkante der Karte.
    final cardTop = tester.getRect(find.byType(ClassCard).first).top;
    expect(lineDy, closeTo(cardTop, 0.5));
  });

  testWidgets('now line moves proportionally to the elapsed minutes', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    double lineAt(DateTime t) {
      return tester.getTopLeft(find.byKey(const Key('now-line'))).dy;
    }

    Future<void> pumpAt(DateTime t) async {
      await tester.pumpWidget(buildTestWidget(repository, clock: () => t));
      await tester.pumpAndSettle();
    }

    // Block 1: 08:10 – 09:40 (90 min). 08:25 = 15/90, 08:55 = 45/90.
    await pumpAt(DateTime(2026, 8, 14, 8, 10));
    final atStart = lineAt(DateTime(2026, 8, 14, 8, 10));

    await pumpAt(DateTime(2026, 8, 14, 8, 25));
    final atQuarter = lineAt(DateTime(2026, 8, 14, 8, 25));

    await pumpAt(DateTime(2026, 8, 14, 8, 55));
    final atHalf = lineAt(DateTime(2026, 8, 14, 8, 55));

    // 15 min ist genau 1/3 der ersten 45 Minuten.
    expect((atQuarter - atStart) * 3, closeTo(atHalf - atStart, 2));
  });

  testWidgets('Mittagspause text has a solid background to mask the now line', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    await tester.pumpWidget(buildTestWidget(repository));
    await tester.pumpAndSettle();

    // Der Text liegt in einem Container mit deckender App-Hintergrundfarbe
    // (plus Innenabstand), damit die rote Jetzt-Linie ihn nicht kreuzt.
    final lunchText = find.text('Mittagspause 13:15 – 13:45');
    expect(lunchText, findsOneWidget);
    final mask = find.ancestor(
      of: lunchText,
      matching: find.byWidgetPredicate(
        (w) => w is Container && w.color != null && w.padding != null,
      ),
    );
    expect(mask, findsOneWidget);
  });

  testWidgets(
    'left column times have a solid background to mask the now line',
    (tester) async {
      final repository = fixtureRepository(
        sessionManager,
        'week_with_double_hours.html',
      );

      await tester.pumpWidget(buildTestWidget(repository));
      await tester.pumpAndSettle();

      // Die statischen Uhrzeiten der linken Spalte liegen in Containern
      // mit deckender App-Hintergrundfarbe + Innenabstand.
      for (final time in ['08:10', '09:40']) {
        final mask = find.ancestor(
          of: find.text(time),
          matching: find.byWidgetPredicate(
            (w) => w is Container && w.color != null && w.padding != null,
          ),
        );
        expect(mask, findsOneWidget, reason: '$time muss maskiert sein');
      }
    },
  );

  testWidgets('now line time pill sits on the right side', (tester) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    await tester.pumpWidget(
      buildTestWidget(repository, clock: () => DateTime(2026, 8, 14, 9, 0)),
    );
    await tester.pumpAndSettle();

    // Pille nicht mehr über der linken Zeit-Spalte (Breite 76), sondern
    // im rechten Kartenbereich.
    final pillLeft = tester.getTopLeft(find.text('09:00')).dx;
    expect(pillLeft, greaterThan(76));
  });

  group('Wochenansicht', () {
    Future<({List<int> tapped, List<String> weekCalls})> pumpWeek(
      WidgetTester tester,
      String fixture,
    ) async {
      tester.view.physicalSize = const Size(1200 * 2, 800 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final tapped = <int>[];
      final weekCalls = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StundenplanWidget(
              weekStart: DateTime(2026, 8, 10),
              viewMode: TimetableViewMode.week,
              selectedDayIndex: 0,
              onDaySelected: (_) {},
              onDayTap: tapped.add,
              onNextWeek: () => weekCalls.add('next'),
              onPreviousWeek: () => weekCalls.add('previous'),
              repository: fixtureRepository(sessionManager, fixture),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return (tapped: tapped, weekCalls: weekCalls);
    }

    testWidgets('zeigt Montag bis Freitag nebeneinander', (tester) async {
      await pumpWeek(tester, 'week_with_double_hours.html');
      expect(find.byType(WeekGridView), findsOneWidget);
      for (final day in [
        'Montag',
        'Dienstag',
        'Mittwoch',
        'Donnerstag',
        'Freitag',
      ]) {
        expect(find.text(day), findsOneWidget);
      }
      expect(find.byType(ClassCard), findsWidgets);
      // Die Tagesauswahl unten gibt es nur in der Tagesansicht.
      expect(find.byType(DaySelector), findsNothing);
    });

    testWidgets('Klick auf einen Tag öffnet ihn', (tester) async {
      final r = await pumpWeek(tester, 'week_with_double_hours.html');
      await tester.tap(find.text('Mittwoch'));
      expect(r.tapped, [2]);
    });

    testWidgets('Mausrad blättert wochenweise', (tester) async {
      final r = await pumpWeek(tester, 'week_with_double_hours.html');
      final pointer = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(
        pointer.hover(tester.getCenter(find.byType(WeekGridView))),
      );
      await tester.sendEventToBinding(pointer.scroll(const Offset(0, 100)));
      await tester.pump();
      expect(r.weekCalls, ['next']);
    });

    testWidgets('Desktop: Details öffnen als eigenes Fenster', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      try {
        await pumpWeek(tester, 'week_with_double_hours.html');
        await tester.tap(find.byType(ClassCard).first);
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), findsOneWidget);
        expect(find.byType(BottomSheet), findsNothing);
        // Schließen-Knopf schließt das Fenster.
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), findsNothing);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('Handy: Details weiterhin als Blatt von unten', (tester) async {
      await pumpWeek(tester, 'week_with_double_hours.html');
      await tester.tap(find.byType(ClassCard).first);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
    });

    testWidgets('Vertretungen erscheinen auch in der Woche', (tester) async {
      await pumpWeek(tester, 'week_vertretung.html');
      final struck = tester
          .widgetList<Text>(find.byType(Text))
          .where((t) => t.style?.decoration == TextDecoration.lineThrough);
      expect(struck, isNotEmpty);
    });
  });

  group('Mausrad wechselt den Tag', () {
    Future<({List<int> selected, List<String> weekCalls})> pumpDaily(
      WidgetTester tester,
      int day,
    ) async {
      final repository = fixtureRepository(
        sessionManager,
        'week_with_double_hours.html',
      );
      final selected = <int>[];
      final weekCalls = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StundenplanWidget(
              weekStart: DateTime(2026, 8, 10),
              viewMode: TimetableViewMode.daily,
              selectedDayIndex: day,
              onDaySelected: selected.add,
              onNextWeek: () => weekCalls.add('next'),
              onPreviousWeek: () => weekCalls.add('previous'),
              repository: repository,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return (selected: selected, weekCalls: weekCalls);
    }

    Future<void> wheel(WidgetTester tester, double dy) async {
      final pointer = TestPointer(1, PointerDeviceKind.mouse);
      final center = tester.getCenter(find.byType(PageView));
      await tester.sendEventToBinding(pointer.hover(center));
      await tester.sendEventToBinding(pointer.scroll(Offset(0, dy)));
      await tester.pump();
    }

    testWidgets('runter = nächster Tag, Seite bleibt nicht hängen', (
      tester,
    ) async {
      final r = await pumpDaily(tester, 1);
      final before = tester.getTopLeft(find.byType(PageView));
      await wheel(tester, 100);
      expect(r.selected, [2]);
      expect(r.weekCalls, isEmpty);
      // Die Seitenansicht selbst hat das Rad nicht verarbeitet.
      final page = tester.state<ScrollableState>(
        find.descendant(
          of: find.byType(PageView),
          matching: find.byType(Scrollable),
        ),
      );
      expect(page.position.pixels % page.position.viewportDimension, 0);
      expect(tester.getTopLeft(find.byType(PageView)), before);
    });

    testWidgets('hoch = Tag davor', (tester) async {
      final r = await pumpDaily(tester, 2);
      await wheel(tester, -100);
      expect(r.selected, [1]);
    });

    testWidgets('Freitag runter = nächste Woche', (tester) async {
      final friday = await pumpDaily(tester, 4);
      await wheel(tester, 100);
      expect(friday.weekCalls, ['next']);
      expect(friday.selected, isEmpty);
    });

    testWidgets('Montag hoch = vorige Woche', (tester) async {
      final monday = await pumpDaily(tester, 0);
      await wheel(tester, -100);
      expect(monday.weekCalls, ['previous']);
      expect(monday.selected, isEmpty);
    });

    testWidgets('viele kleine Touchpad-Schritte ergeben genau einen Tag', (
      tester,
    ) async {
      final r = await pumpDaily(tester, 0);
      for (var i = 0; i < 12; i++) {
        await wheel(tester, 6);
      }
      expect(r.selected, [1]);
    });
  });

  testWidgets('swiping left on Friday jumps to the next week', (tester) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );
    var nextWeekCalls = 0;
    final selected = <int>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StundenplanWidget(
            weekStart: DateTime(2026, 8, 10),
            viewMode: TimetableViewMode.daily,
            selectedDayIndex: 4, // Freitag
            onDaySelected: selected.add,
            onNextWeek: () => nextWeekCalls++,
            repository: repository,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(PageView), const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(nextWeekCalls, 1);
    expect(selected, isEmpty);
  });

  testWidgets('swiping right on Monday jumps to the previous week', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );
    var previousWeekCalls = 0;
    var nextWeekCalls = 0;
    final selected = <int>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StundenplanWidget(
            weekStart: DateTime(2026, 8, 10),
            viewMode: TimetableViewMode.daily,
            selectedDayIndex: 0, // Montag
            onDaySelected: selected.add,
            onNextWeek: () => nextWeekCalls++,
            onPreviousWeek: () => previousWeekCalls++,
            repository: repository,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Mit Übergangsseite davor startet die Ansicht trotzdem am Montag.
    expect(find.text('Vorherige Woche'), findsNothing);

    await tester.drag(find.byType(PageView), const Offset(600, 0));
    await tester.pumpAndSettle();

    expect(previousWeekCalls, 1);
    expect(nextWeekCalls, 0);
    expect(selected, isEmpty);
  });

  testWidgets('with both week pages, day swipes still select the right day', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );
    final selected = <int>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StundenplanWidget(
            weekStart: DateTime(2026, 8, 10),
            viewMode: TimetableViewMode.daily,
            selectedDayIndex: 0,
            onDaySelected: selected.add,
            onNextWeek: () {},
            onPreviousWeek: () {},
            repository: repository,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Montag -> nach links -> Dienstag (Index 1).
    await tester.drag(find.byType(PageView), const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(selected, [1]);
  });

  testWidgets('without onNextWeek Friday is the last page', (tester) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    await tester.pumpWidget(buildTestWidget(repository)); // Freitag
    await tester.pumpAndSettle();

    await tester.drag(find.byType(PageView), const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(find.text('Nächste Woche'), findsNothing);
    expect(find.text('Mathe'), findsOneWidget);
  });

  testWidgets(
    'swiping right goes from Friday to Thursday, left back to Friday',
    (tester) async {
      final repository = fixtureRepository(
        sessionManager,
        'week_with_double_hours.html',
      );
      int? selectedIndex;
      late StateSetter setState;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setter) {
                setState = setter;
                return StundenplanWidget(
                  weekStart: DateTime(2026, 8, 10),
                  viewMode: TimetableViewMode.daily,
                  selectedDayIndex: selectedIndex ?? 4,
                  onDaySelected: (index) {
                    setState(() => selectedIndex = index);
                  },
                  repository: repository,
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mathe'), findsOneWidget); // Freitag

      // Nach rechts wischen -> Donnerstag (vorheriger Tag).
      await tester.drag(find.byType(PageView), const Offset(600, 0));
      await tester.pumpAndSettle();

      expect(selectedIndex, 3);
      expect(find.text('Mathe'), findsOneWidget); // Fixture zeigt jeden Tag

      // Nach links wischen -> zurück zu Freitag.
      await tester.drag(find.byType(PageView), const Offset(-600, 0));
      await tester.pumpAndSettle();

      expect(selectedIndex, 4);
    },
  );

  testWidgets('tapping a day pill jumps the page view', (tester) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );
    int? selectedIndex;
    late StateSetter setState;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setter) {
              setState = setter;
              return StundenplanWidget(
                weekStart: DateTime(2026, 8, 10),
                viewMode: TimetableViewMode.daily,
                selectedDayIndex: selectedIndex ?? 4,
                onDaySelected: (index) {
                  setState(() => selectedIndex = index);
                },
                repository: repository,
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Montag-Pille antippen (Tag "10" der Woche; Locale-neutral).
    await tester.tap(find.text('10'));
    await tester.pumpAndSettle();

    expect(selectedIndex, 0);
  });

  testWidgets('upcoming classes get an urgency badge with countdown', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    // 08:00 -> Block 1 beginnt in 10 Minuten (08:10).
    await tester.pumpWidget(
      buildTestWidget(repository, clock: () => DateTime(2026, 8, 14, 8, 6)),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('Beginnt in 4m'), findsOneWidget);
    expect(find.byIcon(Icons.directions_run), findsOneWidget);
    expect(_urgentCardCount(tester), 1);
    expect(find.text('JETZT'), findsNothing);

    // Kurz vor Beginn zählt der Countdown herunter.
    await tester.pumpWidget(
      buildTestWidget(repository, clock: () => DateTime(2026, 8, 14, 8, 9)),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Beginnt in 1m'), findsOneWidget);
  });

  testWidgets('urgency applies only in the 5 minutes before a class', (
    tester,
  ) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    // 08:05 -> exakt 5 Minuten vorher: urgent.
    await tester.pumpWidget(
      buildTestWidget(repository, clock: () => DateTime(2026, 8, 14, 8, 5)),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Beginnt in 5m'), findsOneWidget);

    // 08:04 -> außerhalb des Fensters: kein Badge, kein Urgency-Balken.
    await tester.pumpWidget(
      buildTestWidget(repository, clock: () => DateTime(2026, 8, 14, 8, 4)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Beginnt in'), findsNothing);
    expect(_urgentCardCount(tester), 0);

    // 08:10 -> Unterricht läuft: kein Urgency-Badge mehr.
    await tester.pumpWidget(
      buildTestWidget(repository, clock: () => DateTime(2026, 8, 14, 8, 10)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Beginnt in'), findsNothing);
  });

  testWidgets('split classes both get the urgency state', (tester) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    // 11:40 -> Block 3 (11:45) mit En + PO [Kl. 10] als Split.
    await tester.pumpWidget(
      buildTestWidget(repository, clock: () => DateTime(2026, 8, 14, 11, 40)),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('Beginnt in 5m'), findsNWidgets(2));
    expect(find.byIcon(Icons.directions_run), findsNWidgets(2));
    expect(_urgentCardCount(tester), 2);
  });

  testWidgets('no urgency badge on days that are not today', (tester) async {
    final repository = fixtureRepository(
      sessionManager,
      'week_with_double_hours.html',
    );

    // Dienstag gewählt, Uhrzeit Freitag 08:00 -> nicht "heute".
    await tester.pumpWidget(
      buildTestWidget(
        repository,
        day: 1,
        clock: () => DateTime(2026, 8, 14, 8, 0),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Beginnt in'), findsNothing);
    expect(find.byIcon(Icons.directions_run), findsNothing);
  });

  testWidgets('a day without any lessons shows the empty state', (
    tester,
  ) async {
    final repository = fixtureRepository(sessionManager, 'week_empty.html');

    await tester.pumpWidget(buildTestWidget(repository));
    await tester.pumpAndSettle();

    expect(find.text('Kein Unterricht an diesem Tag'), findsOneWidget);
  });
}

/// Anzahl der Karten im Urgency-Zustand (Amber-Balken links).
int _urgentCardCount(WidgetTester tester) {
  return tester
      .widgetList<ClassCard>(find.byType(ClassCard))
      .where((card) => card.isUrgent)
      .length;
}
