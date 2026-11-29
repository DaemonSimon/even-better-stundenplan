import 'package:intl/intl.dart';

DateTime getNthDayOfWeek(DateTime date, int targetWeekday) {
  int difference = targetWeekday - date.weekday;
  return date.add(Duration(days: difference));
}

final DateFormat _germanDate = DateFormat('dd.MM.yyyy');

/// Montag der Woche, die das Datum (dd.MM.yyyy) enthält.
DateTime getMondayOfWeek(String dateString) {
  final parsedDate = _germanDate.parse(dateString);
  return getNthDayOfWeek(parsedDate, DateTime.monday);
}
