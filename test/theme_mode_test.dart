import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:better_stundenplan/main.dart';
import 'package:better_stundenplan/providers/teacher_directory_provider.dart';
import 'package:better_stundenplan/services/secure_storage.dart';
import 'package:better_stundenplan/services/session_manager.dart';
import 'package:better_stundenplan/services/teacher_directory.dart';
import 'package:better_stundenplan/theme/app_palette.dart';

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
    ThemeModeStore.mode.value = ThemeMode.system;
  });

  tearDown(() => ThemeModeStore.mode.value = ThemeMode.system);

  Future<void> frames(WidgetTester tester, [int count = 10]) async {
    for (var i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Color sheetColor(WidgetTester tester) {
    final sheet = tester.widget<Material>(
      find
          .descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(Material),
          )
          .first,
    );
    return sheet.color!;
  }

  /// Helligkeit der tatsächlich gezeichneten Textfarbe eines Texts.
  double textLuminance(WidgetTester tester, String text) {
    final rich = tester.widget<RichText>(
      find
          .descendant(of: find.text(text), matching: find.byType(RichText))
          .first,
    );
    return rich.text.style!.color!.computeLuminance();
  }

  testWidgets(
    'Hell/Dunkel wechselt sofort – auch im offenen Sheet, ohne Hinweis',
    (tester) async {
      // Systemdesign hell, damit "System" und "Hell" gleich aussehen.
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

      await tester.pumpWidget(
        MyApp(
          sessionManager: SessionManager(storage: _NoStorage()),
          teacherDirectory: TeacherDirectoryProvider(
            directory: TeacherDirectory(),
          ),
        ),
      );
      await frames(tester, 5);

      await tester.tap(find.byTooltip('Einstellungen'));
      await frames(tester, 20);
      expect(find.text('Darstellung'), findsOneWidget);
      expect(sheetColor(tester), AppPalette.light.background);

      BuildContext sheetContext() => tester.element(find.text('Darstellung'));
      expect(Theme.of(sheetContext()).brightness, Brightness.light);

      // Dunkel antippen: Das Sheet bleibt offen und ist sofort dunkel.
      expect(textLuminance(tester, 'Erinnerungen aktivieren'), lessThan(0.2));

      await tester.tap(find.text('Dunkel'));
      // Schon im ersten Bild danach: helle, gut lesbare Schrift.
      await tester.pump();
      expect(
        textLuminance(tester, 'Erinnerungen aktivieren'),
        greaterThan(0.6),
      );
      expect(textLuminance(tester, 'System'), greaterThan(0.4));
      await frames(tester, 5);
      expect(ThemeModeStore.mode.value, ThemeMode.dark);
      expect(Theme.of(sheetContext()).brightness, Brightness.dark);
      expect(sheetColor(tester), AppPalette.dark.background);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);

      // Und zurück zu Hell.
      await tester.tap(find.text('Hell'));
      await tester.pump();
      expect(textLuminance(tester, 'Erinnerungen aktivieren'), lessThan(0.2));
      await frames(tester, 5);
      expect(Theme.of(sheetContext()).brightness, Brightness.light);
      expect(sheetColor(tester), AppPalette.light.background);
      expect(find.byType(SnackBar), findsNothing);

      // Die Wahl wird gespeichert.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('theme_mode'), 'light');
    },
  );

  testWidgets('System folgt dem Systemdesign ohne Neustart', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(
      MyApp(
        sessionManager: SessionManager(storage: _NoStorage()),
        teacherDirectory: TeacherDirectoryProvider(
          directory: TeacherDirectory(),
        ),
      ),
    );
    await frames(tester, 5);
    BuildContext ctx() => tester.element(find.byType(Scaffold).first);
    expect(Theme.of(ctx()).brightness, Brightness.light);

    // Systemdesign wechselt, während die App läuft.
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await frames(tester, 5);
    expect(Theme.of(ctx()).brightness, Brightness.dark);
  });
}
