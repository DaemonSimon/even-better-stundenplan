import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'mensa_page.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../components/app_bottom_nav.dart';
import '../components/debug_clock_sheet.dart';
import '../components/group_settings_sheet.dart';
import '../components/iserv_login_form.dart';
import '../components/stundenplan_widget.dart';
import '../providers/date_utilities.dart';
import '../providers/teacher_directory_provider.dart';
import '../services/app_data.dart';
import '../services/app_settings.dart';
import '../services/connectivity_monitor.dart';
import '../services/group_preference.dart';
import '../services/home_widget_service.dart';
import '../services/iserv_calendar.dart';
import '../services/iserv_logout.dart';
import '../services/iserv_session.dart';
import '../services/session_manager.dart';
import '../services/stundenplan_repository.dart';
import '../services/homework_reminders.dart';
import '../utils/simulated_clock.dart';
import 'microsoft_login_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.title,
    required this.sessionManager,
    required this.teacherDirectory,
  });

  final String title;
  final SessionManager sessionManager;
  final TeacherDirectoryProvider teacherDirectory;

  @override
  State<HomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<HomePage> with WidgetsBindingObserver {
  // Anker-Datum für die aktuelle Woche (Montag wird daraus berechnet)
  late DateTime _baseDate;

  // Ausgewählter Wochentag (0 = Montag .. 4 = Freitag)
  late int _selectedDayIndex;

  // Anzeigemodus: Tages-Agenda oder IServ-Aufgaben
  TimetableViewMode _viewMode = TimetableViewMode.daily;
  bool _mensaTab = false;

  // Kursgruppe des Nutzers (z. B. "A"/"B"); null = alle Gruppen zeigen.
  String? _group;

  // Debug-Uhr: Zeit und Geschwindigkeit simulierbar (nur für Tests/Dev)
  late final SimulatedClock _clock = SimulatedClock();

  late final StundenplanRepository _repository;

  final GroupPreferenceStore _groupStore = SharedPreferencesGroupStore();
  late final IservSession _calendarSession = IservSession();
  late final IservCalendarStore _calendarStore = IservCalendarStore();

  AppSettings _appSettings = const AppSettings();
  bool _loginPromptOpen = false;

  bool get _timetableOnly => _appSettings.timetableOnly;
  List<IservCalendarEvent> _calendarEvents = const [];
  bool _calendarLoading = false;
  String? _calendarError;

  DateTime get _weekStart => getNthDayOfWeek(_baseDate, 1);

  /// Datum des aktuell ausgewählten Wochentags.
  DateTime get _selectedDate =>
      getNthDayOfWeek(_baseDate, _selectedDayIndex + 1);

  int get _todayIndex => (_clock.now().weekday - 1).clamp(0, 4);

  /// Liegt der ausgewählte Tag auf dem heutigen Datum?
  bool get _isTodaySelected {
    final now = _clock.now();
    final selected = _selectedDate;
    return now.year == selected.year &&
        now.month == selected.month &&
        now.day == selected.day;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _baseDate = _clock.now();
    _selectedDayIndex = _todayIndex;
    _repository = StundenplanRepository(sessionManager: widget.sessionManager);
    ConnectivityMonitor.instance.addListener(_onConnectivityChanged);
    widget.sessionManager.interactiveLoginRequests.addListener(
      _onInteractiveLoginRequested,
    );
    AppSettingsStore.revision.addListener(_onSettingsChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => checkAuth());
    _loadGroup();
    unawaited(_loadCalendarSettings());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ConnectivityMonitor.instance.removeListener(_onConnectivityChanged);
    widget.sessionManager.interactiveLoginRequests.removeListener(
      _onInteractiveLoginRequested,
    );
    AppSettingsStore.revision.removeListener(_onSettingsChanged);
    _repository.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Beim Verlassen der App das Widget auf den neuesten Stand bringen.
    if (state == AppLifecycleState.paused) {
      unawaited(HomeWidgetService.publish());
    }
    if (state != AppLifecycleState.resumed) return;
    unawaited(HomeWidgetService.schedule());
    unawaited(_refreshOnResume());
  }

  /// Offline-Hinweis aktualisieren; sobald wieder Internet da ist, den
  /// Kalender nachziehen (der Stundenplan lädt sich selbst neu).
  void _onConnectivityChanged() {
    if (!mounted) return;
    setState(() {});
    if (ConnectivityMonitor.instance.isOnline &&
        _appSettings.syncIservCalendar) {
      unawaited(_syncCalendar());
    }
  }

  Future<void> _refreshOnResume() async {
    unawaited(ConnectivityMonitor.instance.checkNow());
    await widget.sessionManager.checkAuthentication();
    if (!widget.sessionManager.isLoggedIn) {
      await widget.sessionManager.tryReAuthenticate();
    }
    if (!mounted) return;

    final now = _clock.now();
    setState(() {
      _baseDate = now;
      _selectedDayIndex = (now.weekday - 1).clamp(0, 4);
    });
    _repository.refresh();
    if (_appSettings.syncIservCalendar) {
      await _syncCalendar();
    }
  }

  /// Die Hintergrund-Anmeldung ist gescheitert: sichtbare Anmeldeseite zeigen.
  Future<void> _onInteractiveLoginRequested() async {
    if (!mounted || _loginPromptOpen) return;
    _loginPromptOpen = true;
    try {
      final ok = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) =>
              MicrosoftLoginPage(sessionManager: widget.sessionManager),
        ),
      );
      if (ok == true && mounted) {
        setState(() {});
        _repository.refresh();
      }
    } finally {
      _loginPromptOpen = false;
    }
  }

  Future<void> _loadCalendarSettings() async {
    var settings = await AppSettingsStore().load();
    // "Nur Stundenplan": keine IServ-Funktionen.
    final events = settings.timetableOnly
        ? const <IservCalendarEvent>[]
        : await _calendarStore.load();
    if (settings.timetableOnly) {
      settings = settings.copyWith(syncIservCalendar: false);
    }
    if (!mounted) return;
    setState(() {
      _appSettings = settings;
      _calendarEvents = events;
      if (settings.timetableOnly) _viewMode = TimetableViewMode.daily;
    });
    unawaited(HomeworkReminders.syncCalendarEvents(events));
    if (settings.syncIservCalendar) unawaited(_syncCalendar());
  }

  Future<void> _syncCalendar() async {
    if (!_appSettings.syncIservCalendar || _calendarLoading) return;
    setState(() {
      _calendarLoading = true;
      _calendarError = null;
    });
    try {
      await _calendarSession.restore();
      final events = await fetchIservCalendar(_calendarSession);
      await _calendarStore.save(events);
      ConnectivityMonitor.instance.reportSuccess();
      if (!mounted) return;
      setState(() {
        _calendarEvents = events;
        _calendarLoading = false;
      });
      unawaited(HomeworkReminders.syncCalendarEvents(events));
    } catch (error) {
      if (isNetworkError(error)) ConnectivityMonitor.instance.reportFailure();
      if (!mounted) return;
      setState(() {
        _calendarError = error.toString();
        _calendarLoading = false;
      });
    }
  }

  void _onSettingsChanged() {
    unawaited(_loadCalendarSettings());
  }

  void _setViewMode(TimetableViewMode mode) {
    setState(() => _viewMode = mode);
    if (mode == TimetableViewMode.daily && _appSettings.syncIservCalendar) {
      unawaited(_syncCalendar());
    }
  }

  Future<void> _loadGroup() async {
    final stored = await _groupStore.getGroup();
    if (!mounted || stored == _group) return;
    setState(() => _group = stored);
  }

  void _openSettings() {
    showGroupSettingsSheet(
      context,
      group: _group,
      onChanged: (value) {
        if (!mounted) return;
        setState(() => _group = value);
        _groupStore.saveGroup(value);
      },
      onIservLogin: _openIservLogin,
      onLogout: () async {
        await logoutFromIserv();
        await AppSettingsStore().setTimetableOnly(false);
        await widget.sessionManager.logout();
        await HomeWidgetService.clear();
        if (mounted) context.go('/authenticate');
      },
      onDeleteAllData: () async {
        final complete = await deleteAllAppData(widget.sessionManager);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              complete
                  ? 'Alle App-Daten gelöscht'
                  : 'Nicht alles konnte gelöscht werden. Lösche die '
                        'App-Daten in den Android-Einstellungen.',
            ),
          ),
        );
        context.go('/welcome');
      },
    );
  }

  /// "Mit IServ anmelden" aus den Einstellungen (Modus "Nur Stundenplan").
  Future<void> _openIservLogin() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => IservLoginPage(sessionManager: widget.sessionManager),
      ),
    );
    if (ok == true && mounted) {
      unawaited(_loadCalendarSettings());
      _repository.refresh();
    }
  }

  void checkAuth() async {
    final authStatus = await widget.sessionManager.checkAuthentication();

    if (!authStatus) {
      final reauthenticated = await widget.sessionManager.tryReAuthenticate();
      if (reauthenticated && mounted) {
        setState(() {});
        _repository.refresh();
      }
    }
  }

  void _goToToday() {
    setState(() {
      _baseDate = _clock.now();
      _selectedDayIndex = _todayIndex;
    });
    if (_appSettings.syncIservCalendar) unawaited(_syncCalendar());
  }

  void _openDebugClock() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      // Das Sheet darf größer als die Standard-Begrenzung werden,
      // aber nie den ganzen Bildschirm verdecken.
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      builder: (sheetContext) => DebugClockSheet(
        clock: _clock,
        onDatePicked: (date) {
          if (!mounted) return;
          setState(() {
            _baseDate = date;
            _selectedDayIndex = (date.weekday - 1).clamp(0, 4);
          });
        },
      ),
    );
  }

  Future<void> _chooseWeek(BuildContext context) async {
    final current = _weekStart;

    DateTime? date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(current.year - 1, current.month, current.day),
      lastDate: DateTime(current.year + 1, current.month, current.day),
      // Nur Schultage (Mo–Fr) auswählbar.
      selectableDayPredicate: (day) => day.weekday <= DateTime.friday,
    );

    if (date != null && mounted) {
      setState(() {
        _baseDate = getNthDayOfWeek(date, 1);
        _selectedDayIndex = (date.weekday - 1).clamp(0, 4);
      });
      if (_appSettings.syncIservCalendar) unawaited(_syncCalendar());
    }
  }

  Widget _buildTimetable() {
    // Key = Woche: Der State (und damit die geladenen Daten) bleibt beim
    // Umschalten zwischen Tages- und Aufgabenansicht erhalten; bei einem
    // Wochenwechsel wird neu geladen.
    return StundenplanWidget(
      key: ValueKey(DateFormat('dd.MM.yyyy').format(_weekStart)),
      weekStart: _weekStart,
      viewMode: _viewMode,
      selectedDayIndex: _selectedDayIndex,
      repository: _repository,
      teacherDirectory: widget.teacherDirectory,
      clock: _clock.now,
      tickInterval: _clock.tickInterval,
      calendarEvents: _appSettings.syncIservCalendar
          ? _calendarEvents
          : const [],
      iservFeatures: !_timetableOnly,
      group: _group,
      onDaySelected: (index) {
        setState(() {
          _selectedDayIndex = index;
        });
      },
      onNextWeek: _goToNextWeek,
      onPreviousWeek: _goToPreviousWeek,
    );
  }

  /// Am Montag zurückgewischt: Freitag der Vorwoche anzeigen.
  void _goToPreviousWeek() {
    setState(() {
      _baseDate = _weekStart.subtract(const Duration(days: 7));
      _selectedDayIndex = 4;
    });
    if (_appSettings.syncIservCalendar) unawaited(_syncCalendar());
  }

  /// Am Freitag weitergewischt: Montag der nächsten Woche anzeigen.
  void _goToNextWeek() {
    setState(() {
      _baseDate = _weekStart.add(const Duration(days: 7));
      _selectedDayIndex = 0;
    });
    if (_appSettings.syncIservCalendar) unawaited(_syncCalendar());
  }

  // Tabs der unteren Navigation; _navModes[i] gehört zu _navDestinations[i].
  static const _navModes = [TimetableViewMode.daily, TimetableViewMode.weekly];
  static const _navDestinations = [
    AppNavDestination(
      label: 'Tagesansicht',
      icon: Icons.view_agenda_outlined,
      selectedIcon: Icons.view_agenda,
    ),
    AppNavDestination(
      label: 'Hausaufgaben',
      icon: Icons.task_outlined,
      selectedIcon: Icons.task,
    ),
    // Mensa ist ein eigener Tab (siehe _mensaTab).
    AppNavDestination(
      label: 'Mensa',
      icon: Icons.restaurant_outlined,
      selectedIcon: Icons.restaurant,
    ),
  ];

  AppBottomNav _bottomNav() => AppBottomNav(
    destinations: _navDestinations,
    selectedIndex: _mensaTab ? _navModes.length : _navModes.indexOf(_viewMode),
    onSelected: (i) {
      if (i < _navModes.length) {
        setState(() => _mensaTab = false);
        _setViewMode(_navModes[i]);
      } else {
        setState(() => _mensaTab = true);
      }
    },
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_mensaTab && !_timetableOnly) {
      return Scaffold(
        extendBody: usesGlassNav(context),
        bottomNavigationBar: _bottomNav(),
        body: MensaPage(
          embedded: true,
          onLogin: () => context.push('/authenticate'),
        ),
      );
    }

    final monday = _weekStart;
    final friday = getNthDayOfWeek(monday, 5);
    final dateSpan =
        '${DateFormat('dd.MM.').format(monday)} – ${DateFormat('dd.MM.yyyy').format(friday)}';
    final showCalendar =
        _viewMode == TimetableViewMode.daily && _appSettings.syncIservCalendar;

    return Scaffold(
      extendBody: usesGlassNav(context) && !_timetableOnly,
      bottomNavigationBar: _timetableOnly ? null : _bottomNav(),
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surfaceDim,
        title: GestureDetector(
          // Debug-Uhr: lange auf den Titel drücken (statt sichtbarem
          // Icon in der AppBar). Nur in Debug-Builds – in Release-Builds
          // soll niemand die App versehentlich auf eine falsche Zeit stellen.
          onLongPress: kDebugMode ? _openDebugClock : null,
          child: Text(
            _viewMode == TimetableViewMode.weekly ? 'Aufgaben' : widget.title,
          ),
        ),
        actions: [
          if (showCalendar)
            IconButton(
              tooltip: 'IServ-Kalender aktualisieren',
              onPressed: _calendarLoading ? null : _syncCalendar,
              icon: _calendarLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync),
            ),
          IconButton(
            tooltip: 'Einstellungen',
            icon: const Icon(Icons.settings_outlined),
            onPressed: _openSettings,
          ),
          if (kDebugMode && _clock.isCustomized)
            _DebugClockBadge(clock: _clock),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Tag/Woche nur im Stundenplan – die Aufgaben sind wochenunabhängig.
          if (_viewMode == TimetableViewMode.daily)
            _WeekHeader(
              selectedDate: _selectedDate,
              weekSpan: dateSpan,
              showTodayButton: !_isTodaySelected,
              onPickWeek: () => _chooseWeek(context),
              onGoToToday: _goToToday,
            ),
          if (!ConnectivityMonitor.instance.isOnline) const _OfflineBanner(),
          if (_calendarError != null &&
              showCalendar &&
              ConnectivityMonitor.instance.isOnline)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                'Kalender-Sync fehlgeschlagen. Gespeicherte Termine bleiben sichtbar.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          if (!widget.sessionManager.isLoggedIn &&
              _viewMode != TimetableViewMode.weekly)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Material(
                color: theme.colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Für den Stundenplan anmelden. Hausaufgaben kannst du '
                          'auch ohne Anmeldung lokal eintragen.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSecondaryContainer,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.push('/authenticate'),
                        child: const Text('Anmelden'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            // iOS: die Leiste schwebt über dem Inhalt (extendBody). Die
            // MediaQuery-Polsterung nutzen scrollende Listen, damit das Ende
            // nicht verdeckt wird; der (nicht scrollende) Stundenplan bekommt
            // zusätzlich festen Abstand.
            child: ListenableBuilder(
              listenable: Listenable.merge([widget.teacherDirectory, _clock]),
              builder: (context, _) => Padding(
                padding: EdgeInsets.only(
                  bottom:
                      _viewMode == TimetableViewMode.daily && !_timetableOnly
                      ? glassNavInset(context)
                      : 0,
                ),
                child: _buildTimetable(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Hinweis, dass gerade gespeicherte Daten angezeigt werden.
class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Material(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Icon(Icons.cloud_off, size: 18, color: scheme.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Offline – gespeicherter Stand. '
                  'Wird automatisch aktualisiert, sobald du wieder Internet hast.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kopfzeile der Tagesansicht: großer Wochentag mit Datum, darunter die
/// Wochenspanne (antippbar zum Wochentausch) und ein "Heute"-Sprung.
class _WeekHeader extends StatelessWidget {
  const _WeekHeader({
    required this.selectedDate,
    required this.weekSpan,
    required this.onPickWeek,
    this.showTodayButton = false,
    this.onGoToToday,
  });

  final DateTime selectedDate;
  final String weekSpan;
  final VoidCallback onPickWeek;
  final bool showTodayButton;
  final VoidCallback? onGoToToday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    var dayLabel = DateFormat('EEEE, d. MMMM').format(selectedDate);
    dayLabel = dayLabel[0].toUpperCase() + dayLabel.substring(1);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Eine Zeile: lieber etwas kleiner als "17. / Dezember".
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    dayLabel,
                    maxLines: 1,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                InkWell(
                  onTap: onPickWeek,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.calendar_month,
                          size: 16,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          weekSpan,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (showTodayButton && onGoToToday != null) ...[
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              onPressed: onGoToToday,
              icon: const Icon(Icons.today, size: 16),
              label: const Text('Heute'),
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Kleines Live-Badge in der AppBar: zeigt simulierte Zeit + Geschwindigkeit,
/// solange die Debug-Uhr von der Echtzeit abweicht.
class _DebugClockBadge extends StatefulWidget {
  const _DebugClockBadge({required this.clock});

  final SimulatedClock clock;

  @override
  State<_DebugClockBadge> createState() => _DebugClockBadgeState();
}

class _DebugClockBadgeState extends State<_DebugClockBadge> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sim = widget.clock.now();
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(right: 4),
        child: Text(
          '${DateFormat('HH:mm:ss').format(sim)} · x${widget.clock.speed.round()}',
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
