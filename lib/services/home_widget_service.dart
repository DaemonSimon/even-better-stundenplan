import 'dart:convert';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:workmanager/workmanager.dart';

import '../l10n/l10n.dart';
import '../models/timetable.dart';
import '../providers/teacher_directory_provider.dart';
import 'demo_mode.dart';
import 'group_preference.dart';
import 'secure_storage.dart';
import 'session_manager.dart';
import 'stundenplan_repository.dart';
import 'subject_names.dart';
import 'teacher_directory.dart';
import 'timetable_cache.dart';
import 'widget_data.dart';

const String _androidWidget = 'app.betterstundenplan.TimetableWidgetProvider';
const String _dataKey = 'timetable';

/// Beginn des laufenden Nachladens (Millisekunden als Text), leer = keins.
const String _loadingKey = 'loadingSince';
const String _workName = 'stundenplanWidget';

/// Startbildschirm-Widget: schreibt dessen Daten und lädt sie stündlich
/// nach. Alle Fehler werden geschluckt – das Widget darf die App nie
/// stören.
class HomeWidgetService {
  HomeWidgetService._();

  /// Beim App-Start: Rückrufe für Hintergrundaufgaben anmelden.
  static Future<void> init() => _quietly(() async {
    await Workmanager().initialize(widgetWorkDispatcher);
    await HomeWidget.registerInteractivityCallback(homeWidgetCallback);
    await schedule();
  });

  /// Kann die App das Widget selbst auf den Startbildschirm legen lassen?
  /// (Nur Android 8+ und nicht jeder Launcher.)
  static Future<bool> canPin() async {
    try {
      return await HomeWidget.isRequestPinWidgetSupported() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Fragt den Launcher, ob er das Widget auf den Startbildschirm legt.
  static Future<void> requestPin() => _quietly(
    () => HomeWidget.requestPinWidget(qualifiedAndroidName: _androidWidget),
  );

  /// Stündliches Nachladen nur, solange ein Widget auf dem Startbildschirm
  /// liegt.
  static Future<void> schedule() => _quietly(() async {
    final widgets = await HomeWidget.getInstalledWidgets();
    if (widgets.isEmpty) {
      await Workmanager().cancelByUniqueName(_workName);
      return;
    }
    await Workmanager().registerPeriodicTask(
      _workName,
      _workName,
      frequency: const Duration(hours: 1),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  });

  /// Schreibt den gespeicherten Stundenplan ins Widget, ohne Netz. Ohne
  /// Anmeldung wird das Widget geleert.
  static Future<void> publish() => _quietly(() async {
    final loggedIn = await SecureCredentialStorage().getSessionId() != null;
    if (!loggedIn) {
      await _write(null);
      return;
    }

    final now = DateTime.now();
    final disk = TimetableDiskCache();
    final days = <DailyTimetable>[];
    DateTime? fetchedAt;
    for (final monday in widgetWeeks(now)) {
      final key = DateFormat('dd.MM.yyyy').format(monday);
      final week = await disk.load(key);
      if (week == null) continue;
      days.addAll(week.days);
      final time = await disk.fetchedAt(key);
      // Der älteste Stand zählt.
      if (time != null && (fetchedAt == null || time.isBefore(fetchedAt))) {
        fetchedAt = time;
      }
    }
    if (days.isEmpty) return;

    final group = await SharedPreferencesGroupStore().getGroup();
    final teachers = TeacherDirectoryProvider(directory: TeacherDirectory());
    await teachers.loadCached();
    await _write({
      'fetchedAt': fetchedAt?.millisecondsSinceEpoch ?? 0,
      'demo': DemoMode.active.value,
      'days': await buildWidgetDays(
        days,
        today: now,
        group: group,
        teacherName: (kuerzel) => teachers.lookup(kuerzel)?.fullName ?? kuerzel,
        subjectName: (raw, teacher) => SubjectNames.displayName(
          raw,
          stripGroup: group != null,
          teacher: teacher,
        ),
      ),
    });
  });

  /// Lädt den Plan neu von der Schule und aktualisiert das Widget.
  static Future<void> refresh() => _quietly(() async {
    final storage = SecureCredentialStorage();
    final session = SessionManager(storage: storage);
    if (await storage.getSessionId() != null) {
      await session.checkAuthentication();
      final repository = StundenplanRepository(sessionManager: session);
      try {
        for (final monday in widgetWeeks(DateTime.now())) {
          await repository.fetchNow(monday);
        }
      } finally {
        repository.dispose();
      }
    }
    await publish();
  });

  /// Beim Abmelden bzw. Löschen aller Daten.
  static Future<void> clear() => _quietly(() => _write(null));

  static Future<void> setLoading(bool loading) => _quietly(() async {
    await HomeWidget.saveWidgetData<String>(
      _loadingKey,
      loading ? '${DateTime.now().millisecondsSinceEpoch}' : null,
    );
    await HomeWidget.updateWidget(qualifiedAndroidName: _androidWidget);
  });

  static Future<void> _write(Map<String, dynamic>? data) async {
    await HomeWidget.saveWidgetData<String>(
      _dataKey,
      data == null ? null : jsonEncode(data),
    );
    await HomeWidget.updateWidget(qualifiedAndroidName: _androidWidget);
  }

  static Future<void> _quietly(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      debugPrint('Widget: $error');
    }
  }
}

/// Einmalige Vorbereitung in einem Hintergrund-Isolate.
Future<void> _prepareBackground() async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  // Gleiche Sprache wie die App (Fachnamen und Wochentage im Widget).
  await LocaleStore.load();
  L10n.applyIntlLocale(LocaleStore.effectiveLocale);
  await initializeDateFormatting();
  await DemoMode.restore();
}

/// Aktualisieren-Knopf sowie Hinzufügen/Entfernen des Widgets.
@pragma('vm:entry-point')
Future<void> homeWidgetCallback(Uri? uri) async {
  await _prepareBackground();
  if (uri?.host == 'disabled') {
    await HomeWidgetService.schedule();
    return;
  }
  await HomeWidgetService.setLoading(true);
  try {
    await Workmanager().initialize(widgetWorkDispatcher);
    await HomeWidgetService.schedule();
    await HomeWidgetService.refresh();
  } finally {
    await HomeWidgetService.setLoading(false);
  }
}

/// Stündliche Hintergrundaufgabe.
@pragma('vm:entry-point')
void widgetWorkDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    await _prepareBackground();
    if (isWidgetRefreshTime(DateTime.now())) {
      await HomeWidgetService.refresh();
    } else {
      await HomeWidgetService.publish();
    }
    return true;
  });
}
