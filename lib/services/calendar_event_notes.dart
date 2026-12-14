import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Eigene Ergänzungen zu einem Kalendertermin (z. B. einer Klausur), die
/// nur auf diesem Gerät liegen: eine selbst bearbeitete Beschreibung und
/// eigene Bilder. IServ selbst bleibt unverändert.
class CalendarEventNote {
  const CalendarEventNote({this.description, this.imagePaths = const []});

  /// Selbst bearbeitete Beschreibung; null = die aus IServ anzeigen.
  final String? description;

  /// Eigene Bilder (Pfade in den App-Dateien).
  final List<String> imagePaths;

  bool get isEmpty => description == null && imagePaths.isEmpty;

  CalendarEventNote copyWith({
    String? Function()? description,
    List<String>? imagePaths,
  }) => CalendarEventNote(
    description: description == null ? this.description : description(),
    imagePaths: imagePaths ?? this.imagePaths,
  );

  Map<String, dynamic> toJson() => {
    if (description != null) 'description': description,
    if (imagePaths.isNotEmpty) 'images': imagePaths,
  };

  factory CalendarEventNote.fromJson(Map<String, dynamic> json) =>
      CalendarEventNote(
        description: json['description'] as String?,
        imagePaths: [
          for (final path in json['images'] as List? ?? const [])
            if (path is String) path,
        ],
      );
}

/// Ablage der [CalendarEventNote]s, nach Termin-ID.
class CalendarEventNoteStore {
  static const String _prefsKey = 'calendar_event_notes';

  Future<Map<String, CalendarEventNote>> _loadAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return {
        for (final entry in decoded.entries)
          if (entry.value is Map<String, dynamic>)
            entry.key as String: CalendarEventNote.fromJson(
              entry.value as Map<String, dynamic>,
            ),
      };
    } catch (_) {
      return {};
    }
  }

  Future<CalendarEventNote> load(String eventId) async =>
      (await _loadAll())[eventId] ?? const CalendarEventNote();

  Future<void> save(String eventId, CalendarEventNote note) async {
    final all = await _loadAll();
    if (note.isEmpty) {
      all.remove(eventId);
    } else {
      all[eventId] = note;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode({
        for (final entry in all.entries) entry.key: entry.value.toJson(),
      }),
    );
  }
}
