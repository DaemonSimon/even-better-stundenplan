import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:better_stundenplan/l10n/l10n.dart';
import 'package:better_stundenplan/services/subject_names.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('zeigt die gewünschten Namen für Fachkürzel', () async {
    expect(await SubjectNames.displayName('DE'), 'Deutsch');
    expect(await SubjectNames.displayName('SP'), 'Sport');
    expect(await SubjectNames.displayName('EN'), 'Englisch');
    expect(await SubjectNames.displayName('MA'), 'Mathe');
    expect(await SubjectNames.displayName('PO'), 'Politik');
    expect(await SubjectNames.displayName('PH'), 'Physik');
  });

  test('erhält Zusätze hinter einem Fachkürzel', () async {
    expect(await SubjectNames.displayName('PO [Kl. 10]'), 'Politik [Kl. 10]');
  });

  test('Alias gilt für dasselbe Fach mit und ohne Gruppenzusatz', () async {
    await SubjectNames.saveAlias('A:DE', 'Deutsch erweitert');

    expect(await SubjectNames.displayName('DE'), 'Deutsch erweitert');
    expect(await SubjectNames.displayName('B:DE'), 'B:Deutsch erweitert');
    expect(
      await SubjectNames.displayName('A:DE', stripGroup: true),
      'Deutsch erweitert',
    );

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('alias:fach:DE'), 'Deutsch erweitert');
    expect(prefs.getString('alias:fach:EN'), isNull);
  });

  test('unveränderter Standardname wird nicht als Alias gespeichert', () async {
    await SubjectNames.saveAlias('DE', 'Deutsch');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('alias:fach:DE'), isNull);
  });

  test('kennt weitere Kürzel', () async {
    expect(await SubjectNames.displayName('ET'), 'Elektrotechnik');
    expect(
      await SubjectNames.displayName('A:ET', stripGroup: true),
      'Elektrotechnik',
    );
    expect(await SubjectNames.displayName('BWL'), 'Betriebswirtschaft');
    expect(await SubjectNames.displayName('NL'), 'Niederländisch');
    expect(await SubjectNames.displayName('XYZ'), 'XYZ');
  });

  group('Übersetzung', () {
    tearDown(() => LocaleStore.language.value = null);

    test('Deutsch bleibt wie bisher', () {
      LocaleStore.language.value = 'de';
      expect(SubjectNames.defaultName('PH'), 'Physik');
      expect(SubjectNames.defaultName('L01T'), 'Lernfeld 1 (Theorie)');
      expect(SubjectNames.defaultName('Physik'), 'Physik');
    });

    test(
      'Englisch übersetzt Kürzel, Lernfelder und ausgeschriebene Fächer',
      () {
        LocaleStore.language.value = 'en';
        expect(SubjectNames.defaultName('PH'), 'Physics');
        expect(SubjectNames.defaultName('MA'), 'Maths');
        expect(SubjectNames.defaultName('DE1'), 'German1');
        expect(SubjectNames.defaultName('L01T'), 'Learning field 1 (theory)');
        expect(SubjectNames.defaultName('LF4P'), 'Learning field 4 (practice)');
        expect(SubjectNames.defaultName('Physik'), 'Physics');
        expect(SubjectNames.defaultName('physik'), 'Physics');
        // Unbekanntes bleibt unverändert.
        expect(SubjectNames.defaultName('XYZ'), 'XYZ');
      },
    );

    test('eigene Namen werden nicht übersetzt', () async {
      SharedPreferences.setMockInitialValues({});
      await SubjectNames.saveAlias('PH', 'Optik');
      LocaleStore.language.value = 'en';
      expect(await SubjectNames.displayName('PH'), 'Optik');
    });
  });
}
