import 'package:better_stundenplan/services/demo_data.dart';
import 'package:better_stundenplan/services/stundenplan_parser.dart';
import 'package:better_stundenplan/utils/room_info.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  test('the demo week shows every special case once', () async {
    final response = demoResponse(
      http.Request(
        'GET',
        Uri.parse('https://virtueller-stundenplan.org/page-5/index.php'),
      ),
    );
    final html = await response.stream.bytesToString();
    final parser = StundenplanParser();
    final lessons = [
      for (final day in parser.parseWeeklyTimetable(html))
        for (final slot in day)
          for (final lesson in slot.lessons)
            if (!lesson.isEmpty) lesson,
    ];

    expect(parser.selectedClass(html), 'ITA26-1');
    expect(lessons.any((l) => l.isSubstitution), isTrue);
    expect(lessons.any((l) => l.lesson.trim() == 'L01T'), isTrue);
    expect(lessons.any((l) => l.lesson.startsWith('A:')), isTrue);
    expect(
      lessons.any((l) => parseRoomText(l.room).blockedNote != null),
      isTrue,
    );
    expect(
      lessons.any((l) => l.lesson.trim().isEmpty && l.teacher.isNotEmpty),
      isTrue,
    );
    final teamTeaching = lessons.where((l) => l.lesson.trim() == 'ET');
    expect({for (final l in teamTeaching) l.teacher}, hasLength(2));
  });
}
