import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'pages/home_page.dart';
import 'pages/authentication_page.dart';
import 'pages/welcome_page.dart';
import 'pages/mensa_page.dart';
import 'providers/teacher_directory_provider.dart';
import 'services/demo_mode.dart';
import 'services/school_account.dart';
import 'services/session_manager.dart';
import 'services/secure_storage.dart';
import 'services/teacher_directory.dart';
import 'routes.dart';
import 'l10n/l10n.dart';
import 'theme/app_palette.dart';
import 'components/max_width_frame.dart';
import 'services/home_widget_service.dart';
import 'services/homework_attachments.dart';
import 'services/iserv_mapping.dart';

const Color _seedColor = Color(0xFFC59B31);

/// Auf Desktop-Plattformen (Linux, Windows, macOS).
final bool _isDesktop =
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS);

/// Desktop: Listen lassen sich zusätzlich mit gedrückter Maustaste ziehen;
/// Scrollbalken bleiben wie am Desktop üblich sichtbar.
class _DesktopScrollBehavior extends MaterialScrollBehavior {
  const _DesktopScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    ...super.dragDevices,
    PointerDeviceKind.mouse,
  };
}

ThemeData _buildTheme(ColorScheme scheme, AppPalette palette) => ThemeData(
  colorScheme: scheme,
  brightness: scheme.brightness,
  useMaterial3: true,
  scaffoldBackgroundColor: palette.background,
  canvasColor: palette.background,
  cardColor: palette.card,
  // Über das Theme statt beim Öffnen gesetzt: So wechselt ein offenes
  // Sheet beim Umschalten von Hell/Dunkel sofort mit.
  bottomSheetTheme: BottomSheetThemeData(
    backgroundColor: palette.background,
    modalBackgroundColor: palette.background,
  ),
  extensions: [palette],
  // Desktop: Material-Optik (Schriftbild, Übergänge) wie auf Android.
  platform: _isDesktop ? TargetPlatform.android : null,
  pageTransitionsTheme: const PageTransitionsTheme(
    builders: <TargetPlatform, PageTransitionsBuilder>{
      TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
    },
  ),
);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Hochformat nur auf Handys: Auf Tablets und aufgeklappten Foldables
  // ignoriert Android 16 die Sperre ohnehin.
  await applyDefaultOrientation();
  // Datumsformate für alle App-Sprachen laden.
  await initializeDateFormatting();
  await ThemeModeStore.load();
  await LocaleStore.load();
  L10n.applyIntlLocale(LocaleStore.effectiveLocale);
  await _purgeExpiredHomework();
  await DemoMode.restore();
  final storage = SecureCredentialStorage();
  final sessionManager = SessionManager(storage: storage);
  try {
    await storage.migrateFromSharedPreferences();
    SchoolAccount.update(await storage.getEmail());
    // Ohne Netzwerk-Anfrage: Die Startseite prüft die Sitzung direkt nach
    // dem ersten Bild. So hängt die App bei schlechtem Netz nicht bis zu
    // 20 Sekunden im Startbildschirm.
    await sessionManager.restoreSession();
  } catch (error) {
    // Keystore nicht lesbar: abgemeldet starten statt im Startbildschirm
    // hängen zu bleiben.
    debugPrint('Gespeicherte Anmeldung nicht lesbar: $error');
  }

  // Kollegiums-Verzeichnis (Kürzel -> volle Namen) im Hintergrund laden.
  final teacherDirectory = TeacherDirectoryProvider(
    directory: TeacherDirectory(),
  );
  unawaited(teacherDirectory.load());
  DemoMode.active.addListener(() => unawaited(teacherDirectory.reset()));

  unawaited(HomeWidgetService.init());

  // Willkommensbildschirm nur beim allerersten Start – wer schon
  // angemeldet ist (z. B. nach einem Update), bekommt ihn nicht.
  final showWelcome = !sessionManager.isLoggedIn && !await WelcomePage.isDone();

  runApp(
    MyApp(
      sessionManager: sessionManager,
      teacherDirectory: teacherDirectory,
      showWelcome: showWelcome,
    ),
  );
}

Future<void> _purgeExpiredHomework() async {
  try {
    final expired = await TempAssignmentStore().purgeCompleted();
    for (final task in expired) {
      await HomeworkAttachments.deleteOwned(task.imagePaths);
    }
  } catch (error) {
    debugPrint(
      'Abgelaufene Hausaufgaben konnten nicht gelöscht werden: $error',
    );
  }
}

class MyApp extends StatefulWidget {
  const MyApp({
    super.key,
    required this.sessionManager,
    required this.teacherDirectory,
    this.showWelcome = false,
  });

  final SessionManager sessionManager;
  final TeacherDirectoryProvider teacherDirectory;

  /// Mit dem Willkommensbildschirm starten (erster App-Start).
  final bool showWelcome;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  static final _defaultLightColorScheme = ColorScheme.fromSeed(
    seedColor: _seedColor,
    brightness: Brightness.light,
  );

  static final _defaultDarkColorScheme = ColorScheme.fromSeed(
    seedColor: _seedColor,
    brightness: Brightness.dark,
  );

  // Router nur einmal anlegen: Ein neuer GoRouter bei jedem Rebuild
  // (z. B. durch DynamicColorBuilder) würde den Navigationsstand verwerfen.
  late final GoRouter _router = GoRouter(
    initialLocation: widget.showWelcome ? '/welcome' : '/',
    routes: <RouteBase>[
      GoRoute(
        path: '/welcome',
        builder: (context, state) =>
            WelcomePage(sessionManager: widget.sessionManager),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => HomePage(
          title: "Stundenplan",
          sessionManager: widget.sessionManager,
          teacherDirectory: widget.teacherDirectory,
        ),
      ),
      GoRoute(
        path: '/authenticate',
        builder: (context, state) =>
            AuthenticationPage(sessionManager: widget.sessionManager),
      ),
      GoRoute(path: '/mensa', builder: (context, state) => const MensaPage()),
      GoRouteData.$route(path: '/details', factory: DetailsRoute.fromState),
    ],
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (lightColorScheme, darkColorScheme) {
        // Auf dem Desktop liefert dynamic_color die Akzentfarbe des Systems;
        // dort stattdessen das App-eigene Farbschema verwenden.
        if (_isDesktop) {
          lightColorScheme = null;
          darkColorScheme = null;
        }
        // Hell/Dunkel und Sprache wirken sofort, ohne Neustart.
        return ListenableBuilder(
          listenable: Listenable.merge([
            ThemeModeStore.mode,
            LocaleStore.language,
          ]),
          builder: (context, _) => MaterialApp.router(
            debugShowCheckedModeBanner: false,
            routerConfig: _router,
            scrollBehavior: _isDesktop ? const _DesktopScrollBehavior() : null,
            builder: (context, child) {
              // Datumsformate ("Freitag" / "Friday") an die Sprache anpassen.
              L10n.applyIntlLocale(Localizations.localeOf(context));
              // Im Demo-Modus deutlich machen, dass die Daten erfunden sind.
              final page = ValueListenableBuilder<bool>(
                valueListenable: DemoMode.active,
                child: child,
                builder: (context, demo, child) => demo
                    ? Banner(
                        message: 'DEMO',
                        location: BannerLocation.topStart,
                        child: child,
                      )
                    : child!,
              );
              // Desktop: volle Fensterbreite (Seitenleiste, Wochenansicht).
              // Tablets behalten die lesbare Breite.
              return _isDesktop ? page : MaxWidthFrame(child: page);
            },
            onGenerateTitle: (context) => context.l10n.appTitle,
            // null = Gerätesprache (Englisch, falls die App sie nicht kennt).
            locale: LocaleStore.language.value == null
                ? null
                : Locale(LocaleStore.language.value!),
            supportedLocales: kAppLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            themeMode: ThemeModeStore.mode.value,
            // Hell/Dunkel ohne Überblendung sofort umschalten.
            themeAnimationDuration: Duration.zero,
            theme: _buildTheme(
              lightColorScheme ?? _defaultLightColorScheme,
              AppPalette.light,
            ),
            darkTheme: _buildTheme(
              darkColorScheme ?? _defaultDarkColorScheme,
              AppPalette.dark,
            ),
          ),
        );
      },
    );
  }
}
