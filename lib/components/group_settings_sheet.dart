import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/app_palette.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../pages/legal_page.dart';
import '../services/app_settings.dart';
import '../services/homework_reminders.dart';
import '../services/iserv_logout.dart';

/// Öffnet das Einstellungs-Sheet.
Future<void> showGroupSettingsSheet(
  BuildContext context, {
  required String? group,
  required ValueChanged<String?> onChanged,
  VoidCallback? onSettingsChanged,
  VoidCallback? onIservLogin,
  VoidCallback? onLogout,
  VoidCallback? onDeleteAllData,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => GroupSettingsSheet(
      group: group,
      onChanged: onChanged,
      onSettingsChanged: onSettingsChanged,
      onIservLogin: onIservLogin,
      onLogout: onLogout,
      onDeleteAllData: onDeleteAllData,
    ),
  );
}

/// Einstellungen: Kursgruppe, Erinnerungen, IServ, Konto und Rechtliches.
class GroupSettingsSheet extends StatefulWidget {
  const GroupSettingsSheet({
    super.key,
    required this.group,
    required this.onChanged,
    this.onSettingsChanged,
    this.onIservLogin,
    this.onLogout,
    this.onDeleteAllData,
  });

  /// Aktuell gespeicherte Gruppe (z. B. "A") oder null.
  final String? group;

  /// Wird mit der gewählten Gruppe (oder null) aufgerufen, nachdem das
  /// Sheet geschlossen wurde.
  final ValueChanged<String?> onChanged;
  final VoidCallback? onSettingsChanged;

  /// "Mit IServ anmelden" (nur in "Nur Stundenplan"; Sheet ist dann zu).
  final VoidCallback? onIservLogin;

  /// Abmelden vom Stundenplan-Konto (nach Bestätigung, Sheet ist zu).
  final VoidCallback? onLogout;

  /// Alle App-Daten löschen (nach Bestätigung, Sheet ist zu).
  final VoidCallback? onDeleteAllData;

  @override
  State<GroupSettingsSheet> createState() => _GroupSettingsSheetState();
}

class _GroupSettingsSheetState extends State<GroupSettingsSheet> {
  AppSettings _settings = const AppSettings();
  bool _loading = true;
  bool _iservLoggedIn = false;

  /// Installierte App-Version, z. B. "1.4.1".
  String? _version;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _version = info.version);
    } catch (_) {
      // Ohne Version einfach nichts anzeigen.
    }
  }

  Future<void> _loadSettings() async {
    final settings = await AppSettingsStore().load();
    final iservLoggedIn = await isIservLoginStored();
    if (!mounted) return;
    setState(() {
      _settings = settings;
      _iservLoggedIn = iservLoggedIn;
      _loading = false;
    });
  }

  Future<void> _saveSettings(AppSettings settings) async {
    if (settings.homeworkRemindersEnabled &&
        !_settings.homeworkRemindersEnabled) {
      final granted = await HomeworkReminders.requestPermissions();
      if (!granted) {
        settings = settings.copyWith(homeworkRemindersEnabled: false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.notificationsNotAllowed)),
          );
        }
      }
    }
    await AppSettingsStore().save(settings);
    if (!mounted) return;
    setState(() => _settings = settings);
    widget.onSettingsChanged?.call();
  }

  void _select(BuildContext context, String? value) {
    Navigator.of(context).pop();
    widget.onChanged(value);
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.logoutQuestion),
        content: Text(context.l10n.logoutTimetableText),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(context.l10n.logout),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    Navigator.of(context).pop();
    widget.onLogout?.call();
  }

  Future<void> _confirmDeleteAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.deleteAllQuestion),
        content: Text(context.l10n.deleteAllText),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(context.l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    Navigator.of(context).pop();
    widget.onDeleteAllData?.call();
  }

  Future<void> _confirmIservLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.iservLogoutQuestion),
        content: Text(context.l10n.iservLogoutText),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(context.l10n.logout),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await logoutFromIserv();
    if (!mounted) return;
    setState(() => _iservLoggedIn = false);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.iservLoggedOut)));
  }

  Future<void> _chooseReminderTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _settings.reminderHour,
        minute: _settings.reminderMinute,
      ),
    );
    if (time == null) return;
    await _saveSettings(
      _settings.copyWith(reminderHour: time.hour, reminderMinute: time.minute),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final theme = Theme.of(context);

    return SafeArea(
      child: SingleChildScrollView(
        // Beim Wechsel Hell/Dunkel oder der Sprache den Inhalt neu aufbauen:
        // Listeneinträge und Buttons würden ihre Textfarbe sonst erst über
        // 0,2 s nachziehen und wären so lange kaum lesbar. Zustand und
        // Scrollposition bleiben erhalten.
        child: KeyedSubtree(
          key: ValueKey((theme.brightness, Localizations.localeOf(context))),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.settings,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: palette.onCard,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  context.l10n.courseGroup,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: palette.onCard,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.l10n.courseGroupHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.muted,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _GroupSegment(
                        label: 'A',
                        selected: widget.group?.toUpperCase() == 'A',
                        onTap: () => _select(context, 'A'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _GroupSegment(
                        label: 'B',
                        selected: widget.group?.toUpperCase() == 'B',
                        onTap: () => _select(context, 'B'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  context.l10n.appearance,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: palette.onCard,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                // Wirkt sofort beim Antippen – ohne Hinweis oder Neustart.
                ValueListenableBuilder<ThemeMode>(
                  valueListenable: ThemeModeStore.mode,
                  builder: (context, mode, _) => SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: ThemeMode.system,
                          icon: Icon(Icons.brightness_auto_outlined),
                          label: Text(context.l10n.languageSystem),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          icon: Icon(Icons.light_mode_outlined),
                          label: Text(context.l10n.themeLight),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.dark_mode_outlined),
                          label: Text(context.l10n.themeDark),
                        ),
                      ],
                      selected: {mode},
                      onSelectionChanged: (selection) =>
                          ThemeModeStore.set(selection.first),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  context.l10n.language,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: palette.onCard,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                ValueListenableBuilder<String?>(
                  valueListenable: LocaleStore.language,
                  builder: (context, language, _) => SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: 'system',
                          icon: Icon(Icons.phone_android_outlined),
                          label: Text(context.l10n.languageSystem),
                        ),
                        // Sprachnamen immer in der jeweiligen Sprache.
                        ButtonSegment(value: 'de', label: Text('Deutsch')),
                        ButtonSegment(value: 'en', label: Text('English')),
                      ],
                      selected: {language ?? 'system'},
                      onSelectionChanged: (selection) => LocaleStore.set(
                        selection.first == 'system' ? null : selection.first,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  context.l10n.homeworkReminder,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: palette.onCard,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: LinearProgressIndicator(),
                  )
                else ...[
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(context.l10n.enableReminders),
                    value: _settings.homeworkRemindersEnabled,
                    onChanged: (value) => _saveSettings(
                      _settings.copyWith(homeworkRemindersEnabled: value),
                    ),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(context.l10n.homework),
                    value: _settings.remindAboutHomework,
                    onChanged: _settings.homeworkRemindersEnabled
                        ? (value) => _saveSettings(
                            _settings.copyWith(remindAboutHomework: value),
                          )
                        : null,
                  ),
                  if (!_settings.timetableOnly)
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.l10n.calendarEntries),
                      subtitle: _settings.syncIservCalendar
                          ? null
                          : Text(context.l10n.enableCalendarSyncFirst),
                      value: _settings.remindAboutCalendar,
                      onChanged:
                          _settings.homeworkRemindersEnabled &&
                              _settings.syncIservCalendar
                          ? (value) => _saveSettings(
                              _settings.copyWith(remindAboutCalendar: value),
                            )
                          : null,
                    ),
                  Row(
                    children: [
                      Expanded(child: Text(context.l10n.remind)),
                      DropdownButton<int>(
                        value: _settings.reminderDaysBefore,
                        items: [
                          for (var days = 0; days <= 7; days++)
                            DropdownMenuItem(
                              value: days,
                              child: Text(
                                days == 0
                                    ? context.l10n.sameDay
                                    : '$days Tage vorher',
                              ),
                            ),
                        ],
                        onChanged: _settings.homeworkRemindersEnabled
                            ? (days) {
                                if (days == null) return;
                                _saveSettings(
                                  _settings.copyWith(reminderDaysBefore: days),
                                );
                              }
                            : null,
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      onPressed: _settings.homeworkRemindersEnabled
                          ? _chooseReminderTime
                          : null,
                      icon: const Icon(Icons.schedule),
                      label: Text(
                        context.l10n.timeP0(
                          _formatTime(
                            _settings.reminderHour,
                            _settings.reminderMinute,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_settings.timetableOnly) ...[
                    const SizedBox(height: 16),
                    Text(
                      'IServ',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: palette.onCard,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    ListTile(
                      key: const Key('iservLoginTile'),
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.school_outlined),
                      title: Text(context.l10n.signInWithIserv),
                      subtitle: Text(context.l10n.unlocksTasksExamsAndThe),
                      onTap: widget.onIservLogin == null
                          ? null
                          : () {
                              Navigator.of(context).pop();
                              widget.onIservLogin!();
                            },
                    ),
                  ] else ...[
                    const SizedBox(height: 16),
                    Text(
                      context.l10n.timetable,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: palette.onCard,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.l10n.syncWithIservCalendar),
                      value: _settings.syncIservCalendar,
                      onChanged: (value) => _saveSettings(
                        _settings.copyWith(syncIservCalendar: value),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'IServ',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: palette.onCard,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.l10n.preloadFiles),
                      subtitle: Text(context.l10n.preloadFilesHint),
                      value: _settings.preloadIservFiles,
                      onChanged: (value) => _saveSettings(
                        _settings.copyWith(preloadIservFiles: value),
                      ),
                    ),
                  ],
                  if (_iservLoggedIn && !_settings.timetableOnly) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _confirmIservLogout,
                      icon: const Icon(Icons.logout),
                      label: Text(context.l10n.iservLogoutButton),
                    ),
                  ],
                  if (widget.onLogout != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      context.l10n.account,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: palette.onCard,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _confirmLogout,
                      icon: const Icon(Icons.logout),
                      label: Text(context.l10n.timetableLogoutButton),
                    ),
                  ],
                ],
                const SizedBox(height: 24),
                Text(
                  context.l10n.privacyLegal,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: palette.onCard,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: Text(context.l10n.privacyPolicy),
                  onTap: () => openPrivacyPolicy(context),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.description_outlined),
                  title: Text(context.l10n.openSourceLicenses),
                  onTap: () => openLicenses(context),
                ),
                if (widget.onDeleteAllData != null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.delete_forever_outlined),
                    title: Text(context.l10n.deleteAllData),
                    onTap: _confirmDeleteAll,
                  ),
                if (_version != null) ...[
                  const SizedBox(height: 24),
                  Center(
                    child: Text(
                      context.l10n.versionP0(_version!),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatTime(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

/// Einzelner flacher Auswahl-Button (A oder B) im "Segmented"-Stil.
class _GroupSegment extends StatelessWidget {
  const _GroupSegment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? palette.cardSelected : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? palette.onCard : palette.muted,
              fontSize: 16,
              fontWeight: selected ? FontWeight.bold : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
