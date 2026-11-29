import 'package:better_stundenplan/models/timetable.dart';
import 'package:better_stundenplan/services/widget_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

TimeSlot slot(int period, String subject, {String? substitute}) => TimeSlot(
  period: period,
  lessons: [
    LessonEntry(
      lesson: subject,
      teacher: 'ABC',
      room: 'C119',
      period: period,
      substituteTeacher: substitute,
    ),
  ],
);

void main() {
  setUpAll(() => initializeDateFormatting('de_DE'));

  test('merges double periods, marks substitutions, drops past days', () async {
    final days = await buildWidgetDays(
      [
        DailyTimetable(
          date: DateTime(2026, 11, 26),
          timeSlots: [slot(1, 'MA')],
        ),
        DailyTimetable(
          date: DateTime(2026, 11, 27),
          timeSlots: [
            slot(1, 'PH'),
            slot(2, 'PH', substitute: 'XYZ'),
            slot(3, 'DE'),
          ],
        ),
      ],
      today: DateTime(2026, 11, 27, 12),
      group: null,
      subjectName: (raw, teacher) async => raw.endsWith(':') ? '' : raw,
      teacherName: (kuerzel) => 'Name $kuerzel',
    );

    expect(days, hasLength(1));
    expect(days.single['title'], 'Freitag, 27.11.');
    expect(days.single['lastPeriod'], 3);
    expect(days.single['rows'], [
      {
        'time': '1+2',
        'subject': 'PH',
        'teacher': 'Name ABC, Name XYZ',
        'room': 'C119',
        'substitution': true,
      },
      {
        'time': '3',
        'subject': 'DE',
        'teacher': 'Name ABC',
        'room': 'C119',
        'substitution': false,
      },
    ]);
  });

  test('shows the teacher when a lesson has no subject', () async {
    final days = await buildWidgetDays(
      [
        DailyTimetable(
          date: DateTime(2026, 11, 30),
          timeSlots: [slot(1, 'A:'), slot(2, 'A:')],
        ),
      ],
      today: DateTime(2026, 11, 30),
      group: null,
      subjectName: (raw, teacher) async => raw.endsWith(':') ? '' : raw,
      teacherName: (kuerzel) => 'Erika Muster',
    );

    final row = (days.single['rows'] as List).single as Map<String, dynamic>;
    expect(row['subject'], 'A: Erika Muster');
    expect(row['teacher'], '');
  });

  test('refreshes only on school days and Sunday evening', () {
    expect(isWidgetRefreshTime(DateTime(2026, 11, 27, 7)), isTrue);
    expect(isWidgetRefreshTime(DateTime(2026, 11, 27, 22)), isFalse);
    expect(isWidgetRefreshTime(DateTime(2026, 11, 28, 10)), isFalse);
    expect(isWidgetRefreshTime(DateTime(2026, 11, 29, 19)), isTrue);
  });

  test('loads next week from Friday on', () {
    expect(widgetWeeks(DateTime(2026, 11, 26)), [DateTime(2026, 11, 23)]);
    expect(widgetWeeks(DateTime(2026, 11, 27)), [
      DateTime(2026, 11, 23),
      DateTime(2026, 11, 30),
    ]);
    expect(widgetWeeks(DateTime(2026, 11, 29)), [DateTime(2026, 11, 30)]);
  });
}
