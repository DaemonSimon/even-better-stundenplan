import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/iserv_calendar.dart';
import 'calendar_event_page.dart';

/// Öffnet Kalendertermine: einen einzelnen Termin direkt als ganze Seite,
/// mehrere erst als Liste des Tages.
Future<void> openCalendarEvents(
  BuildContext context, {
  required DateTime day,
  required List<IservCalendarEvent> events,
}) {
  final route = events.length == 1
      ? MaterialPageRoute<void>(
          builder: (_) => CalendarEventPage(event: events.single),
        )
      : MaterialPageRoute<void>(
          builder: (_) => CalendarDayPage(day: day, events: events),
        );
  return Navigator.of(context).push(route);
}

/// Alle Kalendertermine eines Tages; ein Tipp öffnet den Termin.
class CalendarDayPage extends StatelessWidget {
  const CalendarDayPage({super.key, required this.day, required this.events});

  final DateTime day;
  final List<IservCalendarEvent> events;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dayStart = DateTime(day.year, day.month, day.day);
    final dayEnd = dayStart.add(const Duration(days: 1));
    final dayEvents = events.where((event) {
      final end = event.end ?? event.start;
      return event.start.isBefore(dayEnd) &&
          (end.isAfter(dayStart) || event.start.isAtSameMomentAs(dayStart));
    }).toList()..sort((a, b) => a.start.compareTo(b.start));

    return Scaffold(
      appBar: AppBar(
        title: Text(DateFormat('EEEE, dd.MM.yyyy', 'de_DE').format(day)),
      ),
      body: dayEvents.isEmpty
          ? const Center(child: Text('Keine Kalendereinträge für diesen Tag'))
          : ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                16 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                for (final event in dayEvents)
                  Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CalendarEventPage(event: event),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      if (event.isExam) ...[
                                        Icon(
                                          Icons.assignment_late_outlined,
                                          size: 18,
                                          color: theme.colorScheme.error,
                                        ),
                                        const SizedBox(width: 6),
                                      ],
                                      Expanded(
                                        child: Text(
                                          event.displayTitle,
                                          style: theme.textTheme.titleMedium,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    [
                                      CalendarEventPage.timeText(event),
                                      if (event.location.trim().isNotEmpty)
                                        event.location.trim(),
                                    ].join(' · '),
                                  ),
                                  if (event.description.trim().isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      event.description.trim(),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
