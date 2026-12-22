import 'package:intl/intl.dart';

import '../l10n/l10n.dart';
import '../models/timetable.dart';
import '../utils/lesson_blocks.dart';
import '../utils/room_info.dart';

/// Baut die Daten, die das Startbildschirm-Widget anzeigt: je Schultag ab
/// [today] die Unterrichte, gruppiert wie in der Tagesansicht. Welchen Tag
/// es zeigt, entscheidet das Widget selbst, damit der Datumswechsel ohne
/// neues Laden klappt.
Future<List<Map<String, dynamic>>> buildWidgetDays(
  Iterable<DailyTimetable> days, {
  required DateTime today,
  required String? group,
  required Future<String> Function(String subject, String teacher) subjectName,
  required String Function(String kuerzel) teacherName,
}) async {
  final from = DateTime(today.year, today.month, today.day);
  final sorted = days.where((d) => !d.date.isBefore(from)).toList()
    ..sort((a, b) => a.date.compareTo(b.date));

  final result = <Map<String, dynamic>>[];
  for (final day in sorted) {
    final slots = {for (final slot in day.timeSlots) slot.period: slot};
    final periodsWithLessons =
        slots.keys.where((p) => nonEmptyLessons(slots[p]!).isNotEmpty).toList()
          ..sort();
    final last = periodsWithLessons.isEmpty ? 0 : periodsWithLessons.last;

    final rows = <Map<String, dynamic>>[];
    var lastShown = 0;
    for (var period = 1; period <= last; period++) {
      final periods = [period];
      if (period.isOdd && sameCourseInBoth(slots, period, period + 1)) {
        periods.add(period + 1);
      }
      final blocks = buildLessonBlocks(slots, periods).where(
        (b) =>
            group == null ||
            b.group == null ||
            b.group!.toUpperCase() == group.toUpperCase(),
      );
      for (final block in blocks) {
        final lessonPeriods = block.periods.map((p) => p.period).toSet();
        // Bei Vertretungen zählt, wer tatsächlich unterrichtet.
        final teachers = {
          for (final lesson in block.periods)
            stripGroupPrefix(
              lesson.isSubstitution
                  ? lesson.substituteTeacher!
                  : lesson.teacher,
            ).trim(),
        }.where((k) => k.isNotEmpty).map(teacherName).join(', ');
        // Manche Stunden haben kein Fach (nur "A:"): dann der selbst vergebene
        // Name, sonst die Lehrkraft als Titel.
        final name = await subjectName(
          block.subject,
          block.periods.first.teacher,
        );
        final hasSubject =
            name.trim().isNotEmpty && stripGroupPrefix(name).trim().isNotEmpty;
        final prefix = group == null && block.group != null
            ? '${block.group}: '
            : '';
        final room = parseRoomText(stripGroupPrefix(block.room));
        rows.add({
          'time': (lessonPeriods.toList()..sort()).join('+'),
          'subject': hasSubject
              ? name
              : '$prefix${teachers.isEmpty ? '—' : teachers}',
          'teacher': hasSubject ? teachers : '',
          'room': room.short,
          if (room.isBlocked) 'oldRoom': room.blockedRoom,
          'substitution': block.hasSubstitution,
        });
        final end = lessonPeriods.reduce((a, b) => a > b ? a : b);
        if (end > lastShown) lastShown = end;
      }
      if (periods.length > 1) period++;
    }

    result.add({
      'date': DateFormat('yyyy-MM-dd').format(day.date),
      'title': DateFormat(
        'EEEE, dd.MM.',
        LocaleStore.intlLocaleFor(LocaleStore.effectiveLocale),
      ).format(day.date),
      'lastPeriod': lastShown,
      'rows': rows,
    });
  }
  return result;
}

/// Wann sich das Nachladen im Hintergrund lohnt: an Schultagen tagsüber und
/// am Sonntagabend (Vertretungen für Montag). Schont Akku und Schulseite.
bool isWidgetRefreshTime(DateTime now) {
  if (now.weekday == DateTime.saturday) return false;
  if (now.weekday == DateTime.sunday) return now.hour >= 17 && now.hour < 22;
  return now.hour >= 6 && now.hour < 18;
}

/// Wochen (Montage), die das Widget braucht: die laufende, ab Freitag auch
/// die nächste; am Wochenende nur die nächste.
List<DateTime> widgetWeeks(DateTime now) {
  final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
  final next = DateTime(monday.year, monday.month, monday.day + 7);
  if (now.weekday >= DateTime.saturday) return [next];
  if (now.weekday == DateTime.friday) return [monday, next];
  return [monday];
}
