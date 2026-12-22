import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/l10n.dart';
import '../models/timetable.dart';

/// Lehrkraft, unter der der Name einer Stunde ohne Fach gespeichert wird.
/// Bei mehreren Lehrkräften (Teamteaching) immer dieselbe – die erste in
/// Sortierreihenfolge, so wie die Karte sie anzeigt.
String aliasTeacher(Iterable<LessonEntry> lessons) {
  final teachers = [for (final l in lessons) l.teacher]..sort();
  return teachers.isEmpty ? '' : teachers.first;
}

class SubjectNames {
  SubjectNames._();

  /// Übliche Fachkürzel im Stundenplan. Mehrbuchstabige Kürzel werden
  /// bewusst bevorzugt; einzelne Buchstaben wären zu mehrdeutig.
  static const Map<String, String> _defaultNames = {
    // Allgemeinbildende Fächer
    'DE': 'Deutsch', 'DEU': 'Deutsch', 'DK': 'Deutsch',
    'DAZ': 'Deutsch als Zweitsprache',
    'EN': 'Englisch', 'ENG': 'Englisch',
    'MA': 'Mathe', 'MAT': 'Mathe', 'MATHE': 'Mathe',
    'PO': 'Politik', 'POL': 'Politik', 'PK': 'Politik',
    'SP': 'Sport', 'SPO': 'Sport',
    'PH': 'Physik', 'PHY': 'Physik', 'PHYS': 'Physik',
    'CH': 'Chemie', 'CHE': 'Chemie',
    'BI': 'Biologie', 'BIO': 'Biologie',
    'NW': 'Naturwissenschaften', 'NAW': 'Naturwissenschaften',
    'GE': 'Geschichte', 'GES': 'Geschichte',
    'EK': 'Erdkunde', 'EKD': 'Erdkunde', 'ERD': 'Erdkunde',
    'RE': 'Religion', 'REL': 'Religion', 'RK': 'Religion', 'RV': 'Religion',
    'KR': 'Religion', 'ER': 'Religion',
    'WN': 'Werte und Normen', 'WUN': 'Werte und Normen',
    'NL': 'Niederländisch', 'NDL': 'Niederländisch',
    'SN': 'Spanisch', 'SPA': 'Spanisch',
    'FR': 'Französisch', 'FRZ': 'Französisch',
    'KU': 'Kunst', 'MU': 'Musik', 'PSY': 'Psychologie',
    'KOM': 'Kommunikation',
    // Technik und Informatik
    'ET': 'Elektrotechnik', 'ETE': 'Elektrotechnik', 'ELT': 'Elektrotechnik',
    'IT': 'Informatik', 'IN': 'Informatik', 'INF': 'Informatik',
    'INFO': 'Informatik', 'IV': 'Informationsverarbeitung',
    'DV': 'Datenverarbeitung', 'EDV': 'Datenverarbeitung',
    'TE': 'Technik', 'TEC': 'Technik', 'TEK': 'Technik',
    'MT': 'Metalltechnik', 'BT': 'Bautechnik', 'HT': 'Holztechnik',
    'FZT': 'Fahrzeugtechnik', 'KFZ': 'Kfz-Technik',
    'MB': 'Maschinenbau', 'MEC': 'Mechatronik', 'MECH': 'Mechatronik',
    'AT': 'Automatisierungstechnik', 'SPS': 'Steuerungstechnik',
    'TZ': 'Technisches Zeichnen', 'CAD': 'CAD',
    'NT': 'Netzwerktechnik', 'DB': 'Datenbanken',
    'PRG': 'Programmieren', 'PROG': 'Programmieren',
    // Wirtschaft
    'WI': 'Wirtschaft', 'WIR': 'Wirtschaft', 'WL': 'Wirtschaftslehre',
    'BWL': 'Betriebswirtschaft', 'VWL': 'Volkswirtschaft',
    'RW': 'Rechnungswesen', 'REW': 'Rechnungswesen',
    'BRC': 'Betriebs- und Rechnungswesen',
    'KLR': 'Kosten- und Leistungsrechnung',
    'GP': 'Gesundheit/Pflege', 'GSP': 'Gesundheit/Pflege',
    // Sonstiges
    'PR': 'Praxis', 'PRA': 'Praxis', 'FP': 'Fachpraxis',
    'PJ': 'Projekt', 'PRJ': 'Projekt',
    'FÖ': 'Förderunterricht', 'FOE': 'Förderunterricht',
  };

  /// Englische Namen zu den deutschen Fachnamen. Greift für ausgeschriebene
  /// Kürzel und für Fächer, die der Plan schon deutsch ausschreibt.
  static const Map<String, String> _englishNames = {
    'Deutsch': 'German',
    'Deutsch als Zweitsprache': 'German as a second language',
    'Englisch': 'English',
    'Mathe': 'Maths',
    'Mathematik': 'Maths',
    'Politik': 'Politics',
    'Sport': 'PE',
    'Physik': 'Physics',
    'Chemie': 'Chemistry',
    'Biologie': 'Biology',
    'Naturwissenschaften': 'Science',
    'Geschichte': 'History',
    'Erdkunde': 'Geography',
    'Religion': 'Religious education',
    'Werte und Normen': 'Ethics',
    'Niederländisch': 'Dutch',
    'Spanisch': 'Spanish',
    'Französisch': 'French',
    'Kunst': 'Art',
    'Musik': 'Music',
    'Psychologie': 'Psychology',
    'Kommunikation': 'Communication',
    'Elektrotechnik': 'Electrical engineering',
    'Informatik': 'Computer science',
    'Informationsverarbeitung': 'Information processing',
    'Datenverarbeitung': 'Data processing',
    'Technik': 'Technology',
    'Metalltechnik': 'Metal technology',
    'Bautechnik': 'Construction technology',
    'Holztechnik': 'Wood technology',
    'Fahrzeugtechnik': 'Vehicle technology',
    'Kfz-Technik': 'Automotive technology',
    'Maschinenbau': 'Mechanical engineering',
    'Mechatronik': 'Mechatronics',
    'Automatisierungstechnik': 'Automation technology',
    'Steuerungstechnik': 'Control engineering',
    'Technisches Zeichnen': 'Technical drawing',
    'Netzwerktechnik': 'Network technology',
    'Datenbanken': 'Databases',
    'Programmieren': 'Programming',
    'Wirtschaft': 'Economics',
    'Wirtschaftslehre': 'Business studies',
    'Betriebswirtschaft': 'Business administration',
    'Volkswirtschaft': 'Economics',
    'Rechnungswesen': 'Accounting',
    'Betriebs- und Rechnungswesen': 'Business and accounting',
    'Kosten- und Leistungsrechnung': 'Cost accounting',
    'Gesundheit/Pflege': 'Health and care',
    'Praxis': 'Practice',
    'Fachpraxis': 'Practical training',
    'Projekt': 'Project',
    'Förderunterricht': 'Extra tuition',
  };

  /// Ausgeschriebene Fachnamen in Kleinbuchstaben -> deutscher Name.
  static final Map<String, String> _germanByLower = {
    for (final name in _englishNames.keys) name.toLowerCase(): name,
  };

  static bool get _english => LocaleStore.effectiveLocale.languageCode == 'en';

  /// Deutscher Fachname in der App-Sprache.
  static String _localize(String germanName) =>
      _english ? (_englishNames[germanName] ?? germanName) : germanName;

  /// Lernfeld-Kürzel aus dem Plan: "L03T" = Lernfeld 3, Theorie.
  static final RegExp _lernfeld = RegExp(r'^L(?:F)?\s*0*(\d{1,2})([PT])?$');

  static final RegExp _letter = RegExp(r'^[A-Za-z]$');
  static final RegExp _abbreviation = RegExp(r'^([A-Za-z]+)(.*)$');

  static final ValueNotifier<int> revision = ValueNotifier(0);

  static String _baseSubject(String raw) {
    final trimmed = raw.trim();
    final colon = trimmed.indexOf(':');
    if (colon == 1 && _letter.hasMatch(trimmed[0])) {
      return trimmed.substring(colon + 1).trim();
    }
    return trimmed;
  }

  static String _groupPrefix(String raw) {
    final trimmed = raw.trim();
    final colon = trimmed.indexOf(':');
    if (colon == 1 && _letter.hasMatch(trimmed[0])) {
      return '${trimmed[0].toUpperCase()}:';
    }
    return '';
  }

  static String subjectKey(String raw) => _baseSubject(raw).toUpperCase();

  static String defaultName(String raw) {
    final subject = _baseSubject(raw);
    final field = _lernfeld.firstMatch(subject.toUpperCase());
    if (field != null) {
      // Nur ausschreiben, nie durch einen geratenen Fachnamen ersetzen.
      final number = int.parse(field.group(1)!);
      if (_english) {
        final name = 'Learning field $number';
        return switch (field.group(2)) {
          'P' => '$name (practice)',
          'T' => '$name (theory)',
          _ => name,
        };
      }
      final name = 'Lernfeld $number';
      return switch (field.group(2)) {
        'P' => '$name (Praxis)',
        'T' => '$name (Theorie)',
        _ => name,
      };
    }
    // Schon ausgeschrieben, z. B. "Physik" im Plan.
    final written = _germanByLower[subject.toLowerCase()];
    if (written != null) return _localize(written);
    final match = _abbreviation.firstMatch(subject);
    if (match == null) return subject;
    final name = _defaultNames[match.group(1)!.toUpperCase()];
    if (name == null) return subject;
    return '${_localize(name)}${match.group(2)}';
  }

  static String fallbackDisplayName(String raw, {bool stripGroup = false}) {
    final name = defaultName(raw);
    final prefix = stripGroup ? '' : _groupPrefix(raw);
    return '$prefix$name';
  }

  /// Prefs-Schlüssel des Alias. Stunden ohne Fach (z. B. nur "A:") werden
  /// über die Lehrkraft unterschieden, sonst teilten sich alle einen Namen.
  static String aliasKey(String raw, {String? teacher}) {
    final subject = subjectKey(raw);
    final kuerzel = teacher == null ? '' : _baseSubject(teacher).toUpperCase();
    if (subject.isNotEmpty || kuerzel.isEmpty) return 'alias:fach:$subject';
    return 'alias:fach:@$kuerzel';
  }

  /// Hat der Eintrag kein Fach (leer oder nur Gruppe wie "A:")?
  static bool hasNoSubject(String raw) => subjectKey(raw).isEmpty;

  /// Anzeigename. Bei Stunden ohne Fach ist das Ergebnis leer, solange
  /// kein Name vergeben wurde – die Aufrufer zeigen dann einen Hinweis.
  static Future<String> displayName(
    String raw, {
    bool stripGroup = false,
    String? teacher,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final prefix = stripGroup ? '' : _groupPrefix(raw);
    if (hasNoSubject(raw)) {
      final name = teacher == null
          ? null
          : prefs.getString(aliasKey(raw, teacher: teacher))?.trim();
      return name == null || name.isEmpty ? '' : '$prefix$name';
    }

    final key = aliasKey(raw);
    var name = prefs.getString(key);

    // Read aliases saved by older versions, which included the group prefix.
    final oldKey = 'alias:fach:${raw.trim()}';
    if (name == null && oldKey != key) {
      name = prefs.getString(oldKey);
    }
    if (name == null) {
      name = prefs.getString(raw.trim());
      if (name != null) await prefs.setString(key, name);
    }

    final resolved = name == null || name.trim().isEmpty
        ? defaultName(raw)
        : name.trim();
    return '$prefix$resolved';
  }

  static Future<void> saveAlias(
    String raw,
    String value, {
    String? teacher,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final key = aliasKey(raw, teacher: teacher);
    final alias = value.trim();
    if (alias.isEmpty || (!hasNoSubject(raw) && alias == defaultName(raw))) {
      await _remove(prefs, raw, teacher: teacher);
    } else {
      await prefs.setString(key, alias);
    }
    revision.value++;
  }

  /// Hat die Stunde einen selbst vergebenen Namen?
  static Future<bool> hasAlias(String raw, {String? teacher}) async {
    final prefs = await SharedPreferences.getInstance();
    if (hasNoSubject(raw)) {
      return teacher != null &&
          prefs.containsKey(aliasKey(raw, teacher: teacher));
    }
    return prefs.containsKey(aliasKey(raw)) ||
        prefs.containsKey('alias:fach:${raw.trim()}') ||
        prefs.containsKey(raw.trim());
  }

  /// Entfernt den eigenen Namen, damit wieder der Name aus dem Plan gilt.
  static Future<void> resetAlias(String raw, {String? teacher}) async {
    await _remove(await SharedPreferences.getInstance(), raw, teacher: teacher);
    revision.value++;
  }

  /// Entfernt auch Namen älterer Versionen – sonst kämen sie beim nächsten
  /// Anzeigen über die Übernahme in [displayName] zurück.
  static Future<void> _remove(
    SharedPreferences prefs,
    String raw, {
    String? teacher,
  }) async {
    await prefs.remove(aliasKey(raw, teacher: teacher));
    if (hasNoSubject(raw)) return;
    await prefs.remove('alias:fach:${raw.trim()}');
    await prefs.remove(raw.trim());
  }

  /// Alle vergebenen Fachnamen (für die Vorschläge).
  static Future<Set<String>> allAliases() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      for (final key in prefs.getKeys())
        if (key.startsWith('alias:fach:'))
          if (prefs.getString(key)?.trim() case final name?)
            if (name.isNotEmpty) name,
    };
  }
}
