import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'subject_names.dart';

/// Ein Fach oder Lernfeld aus der Stundentafel eines Bildungsgangs.
class Fach {
  const Fach({required this.name, this.original, this.jahr});

  /// Kurzer Name, der als Vorschlag erscheint (z. B. "Programmieren").
  final String name;

  /// Bezeichnung in der Stundentafel (z. B. "LF 6: Software … entwickeln").
  final String? original;

  /// Ausbildungsjahr, falls die Stundentafel es angibt.
  final int? jahr;

  factory Fach.fromJson(Map<String, dynamic> json) => Fach(
    name: json['name'] as String,
    original: json['original'] as String?,
    jahr: json['jahr'] as int?,
  );
}

class Bildungsgang {
  const Bildungsgang({
    required this.id,
    required this.name,
    required this.faecher,
  });

  final String id;
  final String name;
  final List<Fach> faecher;

  /// Ausbildungsjahre, nach denen sich die Fächer filtern lassen.
  List<int> get jahre => ({for (final f in faecher) ?f.jahr}.toList()..sort());

  factory Bildungsgang.fromJson(Map<String, dynamic> json) => Bildungsgang(
    id: json['id'] as String,
    name: json['name'] as String,
    faecher: [
      for (final f in json['faecher'] as List<dynamic>)
        Fach.fromJson(f as Map<String, dynamic>),
    ],
  );
}

/// Gewählter Bildungsgang und ggf. das Ausbildungsjahr.
typedef BildungsgangSelection = ({String? id, int? jahr});

/// Vorschläge für Fachnamen aus den Stundentafeln der Schule
/// (assets/bildungsgaenge.json, erzeugt mit tool/bildungsgaenge.py).
class SubjectSuggestions {
  SubjectSuggestions._();

  static const String _asset = 'assets/bildungsgaenge.json';
  static const String _courseKey = 'bildungsgang';
  static const String _yearKey = 'bildungsgang.jahr';

  static List<Bildungsgang>? _cache;
  static Map<String, List<String>> _classes = const {};
  static Bildungsgang? _selected;

  /// Lädt Liste und Auswahl vorab, damit Lernfeld-Kürzel (z. B. "L03T")
  /// ohne Warten aufgelöst werden. Fehler werden ignoriert.
  static Future<void> warmUp() async {
    try {
      final courses = await load();
      final id = (await selection()).id;
      _selected = _find(courses, id);
    } catch (error) {
      debugPrint('Bildungsgänge: $error');
    }
  }

  static Bildungsgang? _find(List<Bildungsgang> courses, String? id) {
    for (final course in courses) {
      if (course.id == id) return course;
    }
    return null;
  }

  @visibleForTesting
  static void useForTesting(
    List<Bildungsgang> courses,
    String? id, {
    Map<String, List<String>> classes = const {},
  }) {
    _cache = courses;
    _classes = classes;
    _selected = _find(courses, id);
  }

  static final RegExp _fieldNumber = RegExp(
    r'^(?:LF|Lernfeld|Modul)\s*0*(\d+)[a-z]?\s*:',
  );

  /// Kurzer Name von Lernfeld [number] im gewählten Bildungsgang, sonst null.
  static String? lernfeldName(int number) {
    for (final fach in _selected?.faecher ?? const <Fach>[]) {
      final match = _fieldNumber.firstMatch(fach.original ?? '');
      if (match != null && int.parse(match.group(1)!) == number) {
        return fach.name;
      }
    }
    return null;
  }

  static Future<List<Bildungsgang>> load({AssetBundle? bundle}) async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await (bundle ?? rootBundle).loadString(_asset);
    final data = jsonDecode(raw) as Map<String, dynamic>;
    _classes = {
      for (final entry
          in (data['klassen'] as Map<String, dynamic>? ?? const {}).entries)
        entry.key: [for (final id in entry.value as List<dynamic>) '$id'],
    };
    return _cache = [
      for (final g in data['bildungsgaenge'] as List<dynamic>)
        Bildungsgang.fromJson(g as Map<String, dynamic>),
    ];
  }

  /// Bildungsgang und Ausbildungsjahr zur Klasse aus dem Stundenplan,
  /// z. B. "ITA26-1" im Schuljahr 2026/27 -> ITA, 1. Jahr. Null, wenn das
  /// Kürzel unbekannt ist.
  static BildungsgangSelection? fromClass(String klasse, DateTime now) {
    final match = RegExp(r'^([A-Z]+)(\d{2})').firstMatch(klasse.toUpperCase());
    if (match == null) return null;
    final ids = _classes[match.group(1)];
    if (ids == null || ids.isEmpty) return null;
    final schoolYear = now.month >= 8 ? now.year : now.year - 1;
    final jahr = (schoolYear - (2000 + int.parse(match.group(2)!)) + 1).clamp(
      1,
      4,
    );
    final id = ids.length > 1 && jahr > 1 ? ids[1] : ids.first;
    return (id: id, jahr: jahr);
  }

  /// Merkt sich den Bildungsgang zur Klasse aus dem Stundenplan.
  static Future<void> rememberClass(String klasse) async {
    try {
      await load();
      final detected = fromClass(klasse, DateTime.now());
      if (detected == null) return;
      final current = await selection();
      if (current.id == detected.id && current.jahr == detected.jahr) return;
      await saveSelection(detected.id, detected.jahr);
    } catch (error) {
      debugPrint('Klasse: $error');
    }
  }

  static Future<BildungsgangSelection> selection() async {
    final prefs = await SharedPreferences.getInstance();
    return (id: prefs.getString(_courseKey), jahr: prefs.getInt(_yearKey));
  }

  static Future<void> saveSelection(String? id, int? jahr) async {
    final prefs = await SharedPreferences.getInstance();
    if (id == null) {
      await prefs.remove(_courseKey);
    } else {
      await prefs.setString(_courseKey, id);
    }
    if (jahr == null) {
      await prefs.remove(_yearKey);
    } else {
      await prefs.setInt(_yearKey, jahr);
    }
    final courses = _cache;
    final changed = courses != null && _selected?.id != id;
    if (courses != null) _selected = _find(courses, id);
    // Lernfeld-Namen hängen vom Bildungsgang ab: Anzeigen neu laden.
    if (changed) SubjectNames.revision.value++;
  }

  /// Fächer des Bildungsgangs (passend zum Jahr), ohne die Namen, die es im
  /// Stundenplan schon gibt ([taken], Groß-/Kleinschreibung egal).
  static List<Fach> suggest(
    Bildungsgang course, {
    int? jahr,
    Set<String> taken = const {},
  }) {
    final used = {for (final name in taken) _normalize(name)};
    final result = <Fach>[];
    for (final fach in course.faecher) {
      if (jahr != null && fach.jahr != null && fach.jahr != jahr) continue;
      if (!used.add(_normalize(fach.name))) continue;
      result.add(fach);
    }
    return result;
  }

  /// Vergleichsform. "Elektrotechnik (Praxis)" im Plan schließt
  /// "Elektrotechnik" nicht aus – der Theorieteil kann noch unbenannt sein.
  static String _normalize(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
}
