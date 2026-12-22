import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    SharedPreferences.setMockInitialValues({'flutter.welcome_done': true});
    FlutterSecureStorage.setMockInitialValues({});
  });

  Future<void> pumpAt(
    WidgetTester tester,
    Size size,
    TargetPlatform platform,
  ) async {
    debugDefaultTargetPlatformOverride = platform;
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MyApp(
        sessionManager: SessionManager(storage: _NoStorage()),
        teacherDirectory: TeacherDirectoryProvider(
          directory: TeacherDirectory(),
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('Desktop, breites Fenster: Leiste unten mit Woche', (
    tester,
  ) async {
    try {
      await pumpAt(tester, const Size(1200, 800), TargetPlatform.linux);
      // Wie am Handy unten, keine Seitenleiste.
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(ErrorWidget), findsNothing);
      final labels = tester
          .widgetList<NavigationDestination>(find.byType(NavigationDestination))
          .map((d) => d.label)
          .toList();
      expect(labels, ['Woche', 'Tagesansicht', 'Hausaufgaben', 'Mensa']);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('Desktop, schmales Fenster: Handy-Layout', (tester) async {
    try {
      await pumpAt(tester, const Size(420, 800), TargetPlatform.linux);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(ErrorWidget), findsNothing);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('Android-Tablet bleibt beim bisherigen Layout', (tester) async {
    try {
      await pumpAt(tester, const Size(1200, 800), TargetPlatform.android);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(ErrorWidget), findsNothing);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
