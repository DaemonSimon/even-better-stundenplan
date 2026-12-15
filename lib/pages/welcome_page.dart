import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/timetable.dart';
import 'microsoft_login_page.dart';
import '../models/timetable_result.dart';
import '../services/app_settings.dart';
import '../services/group_preference.dart';
import '../services/home_widget_service.dart';
import '../services/homework_reminders.dart';
import '../services/iserv_logout.dart';
import '../services/iserv_session.dart';
import '../services/session_manager.dart';
import '../services/stundenplan_repository.dart';
import 'legal_page.dart';

/// Die Schritte des Rundgangs beim ersten Start.
enum WelcomeStep {
  welcome,
  timetable,
  iserv,
  calendar,
  group,
  reminders,
  widget,
  done,
}

/// Rundgang beim allerersten Start: ein Bildschirm pro Schritt, jeder
/// lässt sich überspringen. Richtet Anmeldung, IServ, Klausuren im Plan,
/// Kursgruppe, Erinnerungen und (auf Android) das Widget ein.
class WelcomePage extends StatefulWidget {
  const WelcomePage({
    super.key,
    required this.sessionManager,
    this.iservSession,
    this.groupStore,
    this.showWidgetStep,
    this.requestNotificationPermission,
    this.loadGroups,
  });

  final SessionManager sessionManager;

  /// Für Tests austauschbar; sonst eine normale [IservSession].
  final IservSession? iservSession;
  final GroupPreferenceStore? groupStore;

  /// Widget-Schritt zeigen? Standard: nur auf Android.
  final bool? showWidgetStep;

  /// Für Tests austauschbar; sonst [HomeworkReminders.requestPermissions].
  final Future<bool> Function()? requestNotificationPermission;

  /// Für Tests austauschbar; sonst liest die Seite die Kursgruppen aus dem
  /// Stundenplan dieser und der nächsten Woche. null = nicht ermittelbar.
  final Future<Set<String>?> Function()? loadGroups;

  static const String _prefsKey = 'welcome_done';

  /// Wurde der Rundgang schon einmal abgeschlossen?
  static Future<bool> isDone() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_prefsKey) ?? false;
    } catch (_) {
      return true; // Im Zweifel nicht blockieren.
    }
  }

  static Future<void> markDone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsKey, true);
  }

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  late final IservSession _iserv = widget.iservSession ?? IservSession();
  late final GroupPreferenceStore _groupStore =
      widget.groupStore ?? SharedPreferencesGroupStore();

  WelcomeStep _step = WelcomeStep.welcome;
  bool _busy = false;
  String? _error;

  bool _iservLoggedIn = false;

  // Auswahl in den Schritten; gespeichert wird erst mit "Weiter".
  bool _calendarSync = true;
  String? _group;
  bool _reminders = true;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 18, minute: 0);
  bool? _canPinWidget;

  /// Kursgruppen im Stundenplan, sobald [_groupCheck] fertig ist.
  Future<Set<String>?>? _groupCheck;
  bool _groupsChecked = false;
  Set<String>? _groups;

  final _timetableForm = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _iservUserController = TextEditingController();
  final _iservPasswordController = TextEditingController();

  bool get _showWidgetStep =>
      widget.showWidgetStep ??
      (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);

  /// Die Schritte, die gerade zutreffen.
  List<WelcomeStep> get _steps => [
    WelcomeStep.welcome,
    WelcomeStep.timetable,
    WelcomeStep.iserv,
    // Klausuren im Plan gibt es nur mit IServ.
    if (_iservLoggedIn) WelcomeStep.calendar,
    if (_showGroupStep) WelcomeStep.group,
    WelcomeStep.reminders,
    if (_showWidgetStep) WelcomeStep.widget,
    WelcomeStep.done,
  ];

  /// Kursgruppe nur abfragen, wenn der Stundenplan überhaupt Gruppen hat.
  /// Ohne Anmeldung lässt sich das nicht prüfen; dann geht es auch später
  /// in den Einstellungen. Schlägt die Prüfung fehl, lieber fragen.
  bool get _showGroupStep {
    if (!widget.sessionManager.isLoggedIn) return false;
    if (!_groupsChecked || _groups == null) return true;
    return _groups!.isNotEmpty;
  }

  @override
  void initState() {
    super.initState();
    _loadState();
    if (widget.sessionManager.isLoggedIn) _startGroupCheck();
  }

  /// Lädt den Stundenplan im Hintergrund, während die nächsten Schritte
  /// schon zu sehen sind.
  void _startGroupCheck() {
    _groupsChecked = false;
    _groupCheck = (widget.loadGroups ?? _loadGroupsFromTimetable)()
        .then<Set<String>?>((groups) => groups, onError: (_) => null)
        .then((groups) {
          if (mounted) {
            setState(() {
              _groups = groups;
              _groupsChecked = true;
            });
          }
          return groups;
        });
  }

  Future<Set<String>?> _loadGroupsFromTimetable() async {
    final repository = StundenplanRepository(
      sessionManager: widget.sessionManager,
    );
    try {
      final now = DateTime.now();
      Set<String>? found;
      for (final date in [now, now.add(const Duration(days: 7))]) {
        final result = await repository.getTimetable(
          DateFormat('dd.MM.yyyy').format(date),
          weeklyMode: true,
        );
        if (result is TimetableSuccess) {
          (found ??= {}).addAll(groupsInWeek(result.timetable));
        }
      }
      return found;
    } finally {
      repository.dispose();
    }
  }

  Future<void> _loadState() async {
    final iservLoggedIn = await isIservLoginStored();
    final group = await _groupStore.getGroup();
    final settings = await AppSettingsStore().load();
    if (!mounted) return;
    setState(() {
      _iservLoggedIn = iservLoggedIn;
      _group = group;
      _reminderTime = TimeOfDay(
        hour: settings.reminderHour,
        minute: settings.reminderMinute,
      );
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _iservUserController.dispose();
    _iservPasswordController.dispose();
    super.dispose();
  }

  void _goTo(WelcomeStep step) {
    setState(() {
      _step = step;
      _error = null;
      _busy = false;
    });
    if (step == WelcomeStep.widget && _canPinWidget == null) {
      HomeWidgetService.canPin().then((value) {
        if (mounted) setState(() => _canPinWidget = value);
      });
    }
  }

  Future<void> _next() async {
    var steps = _steps;
    var index = steps.indexOf(_step);
    if (index >= steps.length - 1) return;
    // Kommt als Nächstes die Kursgruppe, auf die Prüfung warten: Vielleicht
    // fällt der Schritt dann weg.
    if (steps[index + 1] == WelcomeStep.group && !_groupsChecked) {
      setState(() => _busy = true);
      await _groupCheck;
      if (!mounted) return;
      steps = _steps;
      index = steps.indexOf(_step);
    }
    _goTo(steps[index + 1]);
  }

  void _back() {
    final steps = _steps;
    final index = steps.indexOf(_step);
    if (index > 0) _goTo(steps[index - 1]);
  }

  Future<void> _finish() async {
    await WelcomePage.markDone();
    if (mounted) context.go('/');
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } finally {
      if (mounted && _busy) setState(() => _busy = false);
    }
  }

  // ---------------------------------------------------------------------
  // Aktionen der einzelnen Schritte

  Future<void> _loginTimetable() => _run(() async {
    if (!_timetableForm.currentState!.validate()) return;
    final success = await widget.sessionManager.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
    if (!mounted) return;
    if (!success) {
      setState(
        () => _error =
            'Anmeldung fehlgeschlagen. Stimmen E-Mail '
            'und Schülercode?',
      );
      return;
    }
    TextInput.finishAutofillContext();
    _passwordController.clear();
    _startGroupCheck();
    await _next();
  });

  Future<void> _loginTimetableMicrosoft() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => MicrosoftLoginPage(
          sessionManager: widget.sessionManager,
          iservUsername: _iservUserController.text.trim(),
          iservPassword: _iservPasswordController.text,
        ),
      ),
    );
    if (ok != true || !mounted) return;
    _startGroupCheck();
    await _next();
  }

  Future<void> _loginIserv() => _run(() async {
    try {
      final ok = await _iserv.login(
        _iservUserController.text,
        _iservPasswordController.text,
      );
      if (!ok) {
        throw const IservLoginException(
          'Anmeldung fehlgeschlagen. Zugangsdaten prüfen.',
        );
      }
    } on IservException catch (exc) {
      if (mounted) setState(() => _error = exc.message);
      return;
    } catch (exc) {
      if (mounted) setState(() => _error = 'Anmeldung fehlgeschlagen: $exc');
      return;
    }
    TextInput.finishAutofillContext();
    _iservPasswordController.clear();
    if (!mounted) return;
    setState(() => _iservLoggedIn = true);
    _next();
  });

  Future<void> _saveCalendar() => _run(() async {
    final store = AppSettingsStore();
    final settings = await store.load();
    await store.save(settings.copyWith(syncIservCalendar: _calendarSync));
    _next();
  });

  /// Wählbare Gruppen: die gefundenen, sonst A und B.
  List<String> get _groupChoices => _groups != null && _groups!.isNotEmpty
      ? (_groups!.toList()..sort())
      : const ['A', 'B'];

  /// Die angezeigte Auswahl; eine Gruppe, die es nicht gibt, heißt "Alle".
  String? get _selectedGroup => _groupChoices.contains(_group) ? _group : null;

  Future<void> _saveGroup() => _run(() async {
    await _groupStore.saveGroup(_selectedGroup);
    _next();
  });

  Future<void> _saveReminders() => _run(() async {
    var enabled = _reminders;
    if (enabled) {
      // Erst hier fragt das System nach der Erlaubnis, damit klar ist,
      // wofür sie gebraucht wird.
      final request =
          widget.requestNotificationPermission ??
          HomeworkReminders.requestPermissions;
      bool granted;
      try {
        granted = await request();
      } catch (_) {
        granted = false;
      }
      if (!granted) {
        enabled = false;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Benachrichtigungen sind nicht freigegeben. Du kannst sie '
                'später in den Einstellungen einschalten.',
              ),
            ),
          );
        }
      }
    }
    final store = AppSettingsStore();
    final settings = await store.load();
    await store.save(
      settings.copyWith(
        homeworkRemindersEnabled: enabled,
        reminderHour: _reminderTime.hour,
        reminderMinute: _reminderTime.minute,
      ),
    );
    _next();
  });

  Future<void> _chooseReminderTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
    );
    if (time != null && mounted) setState(() => _reminderTime = time);
  }

  Future<void> _pinWidget() => _run(() async {
    await HomeWidgetService.requestPin();
  });

  // ---------------------------------------------------------------------
  // Aufbau

  @override
  Widget build(BuildContext context) {
    final steps = _steps;
    final index = steps.indexOf(_step);
    final theme = Theme.of(context);

    return PopScope(
      canPop: index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 48,
                child: Row(
                  children: [
                    if (index > 0)
                      IconButton(
                        tooltip: 'Zurück',
                        icon: const Icon(Icons.arrow_back),
                        onPressed: _busy ? null : _back,
                      )
                    else
                      const SizedBox(width: 48),
                    Expanded(
                      child: Semantics(
                        label: 'Schritt ${index + 1} von ${steps.length}',
                        child: LinearProgressIndicator(
                          value: (index + 1) / steps.length,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: SingleChildScrollView(
                    key: ValueKey(_step),
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                    child: _buildStep(context),
                  ),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                  child: Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: _buildActions(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    final (
      String label,
      VoidCallback onPressed,
      bool skippable,
    ) = switch (_step) {
      WelcomeStep.welcome => ("Los geht's", _next, false),
      WelcomeStep.timetable =>
        widget.sessionManager.isLoggedIn
            ? ('Weiter', _next, false)
            : ('Anmelden', _loginTimetable, true),
      WelcomeStep.iserv =>
        _iservLoggedIn
            ? ('Weiter', _next, false)
            : ('Anmelden', _loginIserv, true),
      WelcomeStep.calendar => ('Weiter', _saveCalendar, true),
      WelcomeStep.group => ('Weiter', _saveGroup, true),
      WelcomeStep.reminders => ('Weiter', _saveReminders, true),
      WelcomeStep.widget => ('Weiter', _next, false),
      WelcomeStep.done => ('Zum Stundenplan', _finish, false),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed: _busy ? null : onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: _busy
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(label),
          ),
        ),
        const SizedBox(height: 4),
        // Gleiche Höhe in jedem Schritt, damit nichts springt.
        SizedBox(
          height: 48,
          child: skippable
              ? TextButton(
                  onPressed: _busy ? null : _next,
                  child: const Text('Überspringen'),
                )
              : null,
        ),
      ],
    );
  }

  Widget _buildStep(BuildContext context) => switch (_step) {
    WelcomeStep.welcome => _buildWelcome(context),
    WelcomeStep.timetable => _buildTimetable(context),
    WelcomeStep.iserv => _buildIserv(context),
    WelcomeStep.calendar => _buildCalendar(context),
    WelcomeStep.group => _buildGroup(context),
    WelcomeStep.reminders => _buildReminders(context),
    WelcomeStep.widget => _buildWidget(context),
    WelcomeStep.done => _buildDone(context),
  };

  Widget _buildWelcome(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _StepHeader(
          icon: Icons.calendar_view_day_rounded,
          title: 'Willkommen bei Better Stundenplan',
          text:
              'Dein Stundenplan mit Vertretungen, Hausaufgaben und '
              'Klausuren an einem Ort. Die Einrichtung dauert eine Minute.',
        ),
        const _Point(
          icon: Icons.view_agenda_outlined,
          text: 'Vertretungen und Ausfälle siehst du sofort, rot markiert.',
        ),
        const _Point(
          icon: Icons.assignment_outlined,
          text:
              'Hausaufgaben trägst du direkt in der Stunde ein. Mit IServ '
              'kommen Aufgaben und Klausuren dazu.',
        ),
        const _Point(
          icon: Icons.lock_outline,
          text:
              'Zugangsdaten bleiben verschlüsselt auf diesem Gerät. Der '
              'Entwickler erhält keine Daten.',
        ),
        const SizedBox(height: 8),
        Text(
          'Inoffizielle App eines Schülerprojekts. Nicht verbunden mit '
          'der BBS Papenburg, dem Betreiber von Virtueller Stundenplan '
          'oder der IServ GmbH.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        TextButton(
          onPressed: () => openPrivacyPolicy(context),
          child: const Text('Datenschutzerklärung'),
        ),
      ],
    );
  }

  Widget _buildTimetable(BuildContext context) {
    if (widget.sessionManager.isLoggedIn) {
      return const _StepHeader(
        icon: Icons.check_circle_outline,
        title: 'Stundenplan verbunden',
        text: 'Du bist angemeldet. Weiter geht es mit IServ.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _StepHeader(
          icon: Icons.view_agenda_outlined,
          title: 'Dein Stundenplan',
          text:
              'Melde dich mit deiner E-Mail und deinem Schülercode von '
              'virtueller-stundenplan.org an.',
        ),
        Form(
          key: _timetableForm,
          child: AutofillGroup(
            child: Column(
              children: [
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                    labelText: 'E-Mail',
                    prefixIcon: Icon(Icons.mail_outline),
                  ),
                  autofillHints: const [
                    AutofillHints.email,
                    AutofillHints.username,
                  ],
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Bitte gib deine E-Mail-Adresse ein'
                      : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _passwordController,
                  decoration: const InputDecoration(
                    labelText: 'Schülercode',
                    prefixIcon: Icon(Icons.key_outlined),
                  ),
                  obscureText: true,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _loginTimetable(),
                  validator: (value) => value == null || value.isEmpty
                      ? 'Bitte gib deinen Schülercode ein'
                      : null,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('microsoftLoginButton'),
          icon: const Icon(Icons.login),
          label: const Text('Mit IServ (Microsoft) anmelden'),
          onPressed: _busy ? null : _loginTimetableMicrosoft,
        ),
        const SizedBox(height: 16),
        Text(
          'Mit "Anmelden" speichert die App E-Mail und Schülercode '
          'verschlüsselt auf diesem Gerät und sendet sie an '
          'virtueller-stundenplan.org, um dich anzumelden.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildIserv(BuildContext context) {
    if (_iservLoggedIn) {
      return const _StepHeader(
        icon: Icons.check_circle_outline,
        title: 'IServ verbunden',
        text: 'Deine IServ-Aufgaben erscheinen im Reiter "Aufgaben".',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _StepHeader(
          icon: Icons.school_outlined,
          title: 'IServ (freiwillig)',
          text:
              'Mit deinem IServ-Account siehst du deine Aufgaben und kannst '
              'Klausuren im Stundenplan anzeigen. Account und Passwort '
              'bleiben verschlüsselt auf dem Gerät und gehen nur an IServ.',
        ),
        AutofillGroup(
          child: Column(
            children: [
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _iservUserController,
                builder: (context, value, child) => TextField(
                  controller: _iservUserController,
                  decoration: InputDecoration(
                    labelText: 'IServ-Account der BBS Papenburg',
                    hintText: 'max.mustermann',
                    helperText: 'Der Name vor dem @ reicht.',
                    suffixText: value.text.contains('@')
                        ? null
                        : '@$kIservMailDomain',
                    prefixIcon: const Icon(Icons.person_outline),
                  ),
                  autocorrect: false,
                  autofillHints: const [AutofillHints.username],
                  textInputAction: TextInputAction.next,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _iservPasswordController,
                decoration: const InputDecoration(
                  labelText: 'Passwort',
                  prefixIcon: Icon(Icons.key_outlined),
                ),
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _loginIserv(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCalendar(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _StepHeader(
        icon: Icons.event_note_outlined,
        title: 'Klausuren im Plan',
        text:
            'Die App kann Termine aus deinem IServ-Kalender, zum Beispiel '
            'Klausuren, direkt in der Tagesansicht zeigen.',
      ),
      SwitchListTile.adaptive(
        title: const Text('Mit IServ-Kalender abgleichen'),
        value: _calendarSync,
        onChanged: (value) => setState(() => _calendarSync = value),
      ),
    ],
  );

  Widget _buildGroup(BuildContext context) {
    final found = _groups != null && _groups!.isNotEmpty;
    final groups = _groupChoices;
    final names = groups.length == 1
        ? 'die Gruppe ${groups.single}'
        : 'die Gruppen ${groups.sublist(0, groups.length - 1).join(', ')} '
              'und ${groups.last}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StepHeader(
          icon: Icons.groups_outlined,
          title: 'Deine Kursgruppe',
          text: found
              ? 'In deinem Stundenplan gibt es $names. Welche ist deine? '
                    'Dann zeigt die App nur deine Stunden.'
              : 'Ist deine Klasse in Gruppe A und B geteilt? Dann zeigt die '
                    'App nur die Stunden deiner Gruppe.',
        ),
        SegmentedButton<String>(
          segments: [
            for (final group in groups)
              ButtonSegment(value: group, label: Text('Gruppe $group')),
            const ButtonSegment(value: '', label: Text('Alle')),
          ],
          selected: {_selectedGroup ?? ''},
          showSelectedIcon: false,
          onSelectionChanged: (selection) => setState(() {
            final value = selection.first;
            _group = value.isEmpty ? null : value;
          }),
        ),
        const SizedBox(height: 8),
        Text(
          '"Alle" zeigt alle Stunden, auch die der anderen Gruppe.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildReminders(BuildContext context) {
    final time = _reminderTime.format(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _StepHeader(
          icon: Icons.notifications_outlined,
          title: 'Erinnerungen',
          text:
              'Die App erinnert dich am Vortag an Hausaufgaben und Termine. '
              'Dafür braucht sie die Erlaubnis für Benachrichtigungen.',
        ),
        SwitchListTile.adaptive(
          title: const Text('Erinnerungen einschalten'),
          value: _reminders,
          onChanged: (value) => setState(() => _reminders = value),
        ),
        ListTile(
          enabled: _reminders,
          leading: const Icon(Icons.schedule),
          title: const Text('Uhrzeit'),
          trailing: Text(time),
          onTap: _chooseReminderTime,
        ),
      ],
    );
  }

  Widget _buildWidget(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _StepHeader(
          icon: Icons.widgets_outlined,
          title: 'Widget auf dem Startbildschirm',
          text:
              'Das Widget zeigt deine nächsten Stunden, ohne dass du die App '
              'öffnest.',
        ),
        if (_canPinWidget == true)
          OutlinedButton.icon(
            onPressed: _busy ? null : _pinWidget,
            icon: const Icon(Icons.add_to_home_screen),
            label: const Text('Widget hinzufügen'),
          )
        else
          const _Point(
            icon: Icons.touch_app_outlined,
            text:
                'Halte eine freie Stelle auf dem Startbildschirm gedrückt, '
                'tippe auf "Widgets" und wähle Better Stundenplan.',
          ),
      ],
    );
  }

  Widget _buildDone(BuildContext context) => const _StepHeader(
    icon: Icons.celebration_outlined,
    title: 'Fertig!',
    text: 'Alles lässt sich später in den Einstellungen ändern.',
  );
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({
    required this.icon,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        children: [
          Icon(icon, size: 56, color: theme.colorScheme.primary),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(width: 16),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
