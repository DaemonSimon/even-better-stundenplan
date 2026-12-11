import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../components/event_description.dart';
import '../services/iserv_calendar.dart';

/// Ganze Seite zu einem Kalendertermin, z. B. einer Klausur: oben der
/// Titel, darunter Datum, Uhrzeit, Ort und weitere Angaben, darunter die
/// Beschreibung wie in IServ.
class CalendarEventPage extends StatelessWidget {
  const CalendarEventPage({super.key, required this.event});

  final IservCalendarEvent event;

  static bool isAllDay(IservCalendarEvent event) =>
      event.start.hour == 0 &&
      event.start.minute == 0 &&
      (event.end == null || event.end!.difference(event.start).inHours >= 23);

  /// "08:00–09:30", "08:00" oder "Ganztägig".
  static String timeText(IservCalendarEvent event) {
    if (isAllDay(event)) return 'Ganztägig';
    final start = DateFormat('HH:mm').format(event.start);
    final end = event.end;
    if (end == null || !end.isAfter(event.start)) return '$start Uhr';
    return '$start–${DateFormat('HH:mm').format(end)} Uhr';
  }

  String _dateText() {
    final format = DateFormat('EEEE, d. MMMM yyyy', 'de_DE');
    final start = format.format(event.start);
    final end = event.end;
    if (end == null) return start;
    // Ganztägige Termine enden um 0 Uhr des Folgetags.
    final lastDay = isAllDay(event)
        ? end.subtract(const Duration(minutes: 1))
        : end;
    final sameDay =
        lastDay.year == event.start.year &&
        lastDay.month == event.start.month &&
        lastDay.day == event.start.day;
    return sameDay || lastDay.isBefore(event.start)
        ? start
        : '$start bis ${format.format(lastDay)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final description = event.description.trim();

    return Scaffold(
      appBar: AppBar(title: Text(event.isExam ? 'Klausur' : 'Termin')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            if (event.isExam)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Chip(
                    avatar: Icon(
                      Icons.assignment_late_outlined,
                      size: 18,
                      color: scheme.onErrorContainer,
                    ),
                    label: const Text('Klausur'),
                    labelStyle: TextStyle(color: scheme.onErrorContainer),
                    backgroundColor: scheme.errorContainer,
                    side: BorderSide.none,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ),
            SelectableText(
              event.displayTitle,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _InfoRow(icon: Icons.event_outlined, text: _dateText()),
            _InfoRow(icon: Icons.schedule, text: timeText(event)),
            if (event.location.trim().isNotEmpty)
              _InfoRow(icon: Icons.place_outlined, text: event.location.trim()),
            if (event.calendar.trim().isNotEmpty)
              _InfoRow(
                icon: Icons.calendar_month_outlined,
                text: event.calendar.trim(),
                label: 'Kalender',
              ),
            for (final detail in event.details)
              _InfoRow(
                icon: _iconFor(detail.label),
                text: detail.text,
                label: detail.label,
              ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),
            Text(
              'Beschreibung',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            if (description.isEmpty)
              Text(
                'In IServ ist keine Beschreibung eingetragen.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              )
            else
              EventDescription(text: description),
          ],
        ),
      ),
    );
  }

  static IconData _iconFor(String label) => switch (label) {
    'Gruppen' => Icons.groups_outlined,
    'Kategorie' => Icons.label_outline,
    'Erstellt von' || 'Gestellt von' => Icons.person_outline,
    'Starttermin' || 'Abgabetermin' => Icons.event_available_outlined,
    'Aufgabenstatus' => Icons.task_alt,
    _ => Icons.info_outline,
  };
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text, this.label});

  final IconData icon;
  final String text;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  if (label != null)
                    TextSpan(
                      text: '$label: ',
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  TextSpan(text: text),
                ],
              ),
              style: theme.textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}
