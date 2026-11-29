import 'dart:convert';
import 'dart:io';

import 'package:better_stundenplan/services/subject_names.dart';
import 'package:better_stundenplan/services/subject_suggestions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final data =
      jsonDecode(File('assets/bildungsgaenge.json').readAsStringSync())
          as Map<String, dynamic>;
  final courses = [
    for (final g in data['bildungsgaenge'] as List<dynamic>)
      Bildungsgang.fromJson(g as Map<String, dynamic>),
  ];
  final ita = courses.firstWhere((c) => c.id == 'B7VTI1');

  test('every course has a name and at least one subject', () {
    expect(courses.length, greaterThan(40));
    for (final course in courses) {
      expect(course.name, isNotEmpty);
      expect(course.faecher, isNotEmpty, reason: course.id);
    }
  });

  test('suggests learning fields of the chosen year, without taken ones', () {
    final names = SubjectSuggestions.suggest(
      ita,
      jahr: 1,
      taken: {'deutsch', 'Datenbanken'},
    ).map((f) => f.name);

    expect(names, containsAll(['Mikrocontroller', 'PC-Technik']));
    expect(names, isNot(contains('Programmieren')));

    final all = SubjectSuggestions.suggest(ita).map((f) => f.name);
    expect(
      all,
      containsAll(['Elektrotechnik', 'Programmieren', 'Mathe', 'Physik']),
    );
    expect(all, isNot(contains('Mathe/Physik')));
    expect(names, isNot(contains('Deutsch')));
    expect(names, isNot(contains('Datenbanken')));
  });

  test('learning field codes become names of the chosen course', () async {
    SubjectSuggestions.useForTesting(courses, 'B7VTI1');
    expect(await SubjectNames.displayName('L03T'), 'PC-Technik (Theorie)');
    expect(await SubjectNames.displayName('L01P'), 'Technische Doku (Praxis)');
    expect(
      await SubjectNames.displayName('A:L07P', stripGroup: true),
      'Elektrotechnik (Praxis)',
    );
    expect(await SubjectNames.displayName('EN'), 'Englisch');

    // Ohne Bildungsgang wenigstens lesbar.
    SubjectSuggestions.useForTesting(courses, null);
    expect(await SubjectNames.displayName('L03T'), 'Lernfeld 3 (Theorie)');
  });

  test('class from the timetable gives course and year', () {
    final classes = {
      for (final e in (data['klassen'] as Map<String, dynamic>).entries)
        e.key: [for (final id in e.value as List<dynamic>) '$id'],
    };
    SubjectSuggestions.useForTesting(courses, null, classes: classes);
    final now = DateTime(2026, 11, 29);
    expect(SubjectSuggestions.fromClass('ITA26-1', now), (
      id: 'B7VTI1',
      jahr: 1,
    ));
    expect(SubjectSuggestions.fromClass('ITA25-1', now), (
      id: 'B7VTI1',
      jahr: 2,
    ));
    expect(SubjectSuggestions.fromClass('FOT25-1', now)?.id, 'FOTSS2V');
    expect(SubjectSuggestions.fromClass('XYZ26-1', now), isNull);
  });

  test('a subject only in the plan as theory or practice stays suggested', () {
    final names = SubjectSuggestions.suggest(
      ita,
      taken: {'PC-Technik (Theorie)'},
    ).map((f) => f.name);
    expect(names, contains('PC-Technik'));
  });

  test('lessons without subject get their own name per teacher', () async {
    await SubjectNames.saveAlias('', 'Elektrotechnik', teacher: 'SWET');
    expect(
      await SubjectNames.displayName('', teacher: 'SWET'),
      'Elektrotechnik',
    );
    await SubjectNames.saveAlias('', '', teacher: 'SWET');
    await SubjectNames.saveAlias('A:', 'Netzwerktechnik', teacher: 'A:SYEP');

    expect(
      await SubjectNames.displayName('A:', stripGroup: true, teacher: 'A:SYEP'),
      'Netzwerktechnik',
    );
    expect(await SubjectNames.displayName('B:', teacher: 'B:HEEP'), isEmpty);
    expect(await SubjectNames.allAliases(), {'Netzwerktechnik'});
  });
}
