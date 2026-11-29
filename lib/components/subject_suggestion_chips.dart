import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../providers/date_utilities.dart';
import '../services/subject_names.dart';
import '../services/subject_suggestions.dart';
import '../services/timetable_cache.dart';

/// Vorschläge zum Benennen einer Stunde ohne Fach: Fächer aus der
/// Stundentafel des gewählten Bildungsgangs, ohne die Namen, die es in der
/// Woche schon gibt. Antippen speichert den Namen sofort.
///
/// Nur für Stunden ohne Fach gedacht – Stunden mit Fach behalten ihren Namen
/// aus dem Stundenplan.
class SubjectSuggestionChips extends StatefulWidget {
  const SubjectSuggestionChips({
    super.key,
    required this.raw,
    required this.teacher,
    required this.date,
    this.onChosen,
  });

  /// Rohes Fach aus dem Plan (z. B. "A:").
  final String raw;

  /// Lehrkraft (Rohwert); der Name gilt für sie.
  final String teacher;

  /// Tag der Stunde; bestimmt die Woche für bereits vorhandene Fächer.
  final DateTime date;

  final ValueChanged<String>? onChosen;

  @override
  State<SubjectSuggestionChips> createState() => _SubjectSuggestionChipsState();
}

class _SubjectSuggestionChipsState extends State<SubjectSuggestionChips> {
  List<Bildungsgang>? _courses;
  BildungsgangSelection _selection = (id: null, jahr: null);
  Set<String> _taken = const {};
  String _current = '';

  Bildungsgang? get _course {
    for (final course in _courses ?? const <Bildungsgang>[]) {
      if (course.id == _selection.id) return course;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final courses = await SubjectSuggestions.load();
      final selection = await SubjectSuggestions.selection();
      if (!mounted) return;
      setState(() {
        _courses = courses;
        _selection = selection;
      });
      await _loadTaken();
    } catch (error) {
      debugPrint('Vorschläge: $error');
    }
  }

  /// Schon vergebene Namen: eigene Namen und die Fächer der Woche.
  Future<void> _loadTaken() async {
    final taken = await SubjectNames.allAliases();
    try {
      final week = await TimetableDiskCache().load(
        DateFormat(
          'dd.MM.yyyy',
        ).format(getNthDayOfWeek(widget.date, DateTime.monday)),
      );
      for (final day in week?.days ?? const []) {
        for (final slot in day.timeSlots) {
          for (final lesson in slot.lessons) {
            if (SubjectNames.hasNoSubject(lesson.lesson)) continue;
            taken.add(
              await SubjectNames.displayName(lesson.lesson, stripGroup: true),
            );
          }
        }
      }
    } catch (_) {
      // Ohne gespeicherten Plan nur die eigenen Namen ausschließen.
    }
    final own = await SubjectNames.displayName(
      widget.raw,
      stripGroup: true,
      teacher: widget.teacher,
    );
    taken.remove(own);
    if (!mounted) return;
    setState(() {
      _taken = taken;
      _current = own;
    });
  }

  Future<void> _choose(String name) async {
    await SubjectNames.saveAlias(widget.raw, name, teacher: widget.teacher);
    widget.onChosen?.call(name);
    await _loadTaken();
  }

  Future<void> _select(String? id, int? jahr) async {
    await SubjectSuggestions.saveSelection(id, jahr);
    if (mounted) setState(() => _selection = (id: id, jahr: jahr));
  }

  Future<void> _chooseCourse() async {
    final courses = _courses;
    if (courses == null) return;
    final chosen = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (sheetContext, controller) => ListView(
          controller: controller,
          children: [
            const ListTile(title: Text('Dein Bildungsgang')),
            for (final course in courses)
              ListTile(
                title: Text(course.name),
                selected: course.id == _selection.id,
                trailing: course.id == _selection.id
                    ? const Icon(Icons.check)
                    : null,
                onTap: () => Navigator.of(sheetContext).pop(course.id),
              ),
          ],
        ),
      ),
    );
    if (chosen != null && chosen != _selection.id) await _select(chosen, null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_courses == null) return const SizedBox.shrink();
    final course = _course;
    final suggestions = course == null
        ? const <Fach>[]
        : SubjectSuggestions.suggest(course, taken: _taken);
    final current = _current.trim().toLowerCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Vorschläge', style: theme.textTheme.titleSmall),
        if (course == null) ...[
          Text(
            'Dein Bildungsgang wird aus deinem Stundenplan erkannt. Klappt '
            'das nicht, wähle ihn hier aus.',
            style: theme.textTheme.bodySmall,
          ),
          TextButton.icon(
            onPressed: _chooseCourse,
            icon: const Icon(Icons.school_outlined, size: 18),
            label: const Text('Bildungsgang wählen'),
          ),
        ] else ...[
          const SizedBox(height: 8),
          if (suggestions.isEmpty)
            Text(
              'Alle Fächer haben schon einen Namen.',
              style: theme.textTheme.bodySmall,
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final fach in suggestions)
                  Tooltip(
                    message: fach.original ?? fach.name,
                    child: FilterChip(
                      label: Text(fach.name),
                      selected: fach.name.toLowerCase() == current,
                      onSelected: (_) => _choose(fach.name),
                    ),
                  ),
              ],
            ),
        ],
      ],
    );
  }
}
