import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../components/subject_suggestion_chips.dart';
import '../services/subject_names.dart';
import '../utils/subject_colors.dart';

class DetailsPage extends StatefulWidget {
  const DetailsPage({
    super.key,
    required this.lesson,
    required this.teacher,
    required this.room,
    required this.date,
    required this.hour,
  });

  final String lesson;
  final String teacher;
  final String room;
  final String date;
  final String hour;

  @override
  State<DetailsPage> createState() => _DetailsPageState();
}

class _DetailsPageState extends State<DetailsPage> {
  late final TextEditingController _fachController;
  late final TextEditingController _lehrerController;
  late final TextEditingController _raumController;

  bool _editingFach = false;
  bool _editingLehrer = false;
  bool _editingRaum = false;

  /// Felder mit selbst vergebenem Namen (zeigen beim Bearbeiten
  /// "Zurücksetzen").
  final Set<String> _custom = {};

  bool get _noSubject => SubjectNames.hasNoSubject(widget.lesson);

  @override
  void initState() {
    super.initState();
    _fachController = TextEditingController(text: widget.lesson);
    _lehrerController = TextEditingController(text: widget.teacher);
    _raumController = TextEditingController(text: widget.room);
    _loadEditedNames();
  }

  @override
  void dispose() {
    _fachController.dispose();
    _lehrerController.dispose();
    _raumController.dispose();
    super.dispose();
  }

  /// Baut den Alias-Schlüssel für ein Feld (Fach/Lehrer/Raum) auf, damit
  /// gleiche Originalwerte verschiedener Felder sich nicht überschreiben.
  String _aliasKey(String field, String original) => 'alias:$field:$original';

  Future<void> _loadEditedNames() async {
    final results = await Future.wait([
      getEditedName('fach', widget.lesson),
      getEditedName('lehrer', widget.teacher),
      getEditedName('raum', widget.room),
    ]);
    final custom = await _customFields();
    if (!mounted) return;
    setState(() {
      _fachController.text = results[0];
      _lehrerController.text = results[1];
      _raumController.text = results[2];
      _custom
        ..clear()
        ..addAll(custom);
    });
  }

  Future<Set<String>> _customFields() async {
    final prefs = await SharedPreferences.getInstance();
    bool saved(String field, String original) =>
        prefs.containsKey(_aliasKey(field, original)) ||
        prefs.containsKey(original);
    return {
      if (await SubjectNames.hasAlias(widget.lesson, teacher: widget.teacher))
        'fach',
      if (saved('lehrer', widget.teacher)) 'lehrer',
      if (saved('raum', widget.room)) 'raum',
    };
  }

  /// Verwirft alle eigenen Namen dieser Stunde; danach gelten wieder die
  /// Werte aus dem Plan.
  Future<void> _resetAll() async {
    final prefs = await SharedPreferences.getInstance();
    if (_custom.contains('fach')) {
      await SubjectNames.resetAlias(widget.lesson, teacher: widget.teacher);
    }
    for (final (field, original) in [
      ('lehrer', widget.teacher),
      ('raum', widget.room),
    ]) {
      if (!_custom.contains(field)) continue;
      await prefs.remove(_aliasKey(field, original));
      await prefs.remove(original);
    }
    if (!mounted) return;
    setState(() {
      _editingFach = false;
      _editingLehrer = false;
      _editingRaum = false;
    });
    await _loadEditedNames();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Namen aus dem Stundenplan wiederhergestellt'),
      ),
    );
  }

  Future<String> getEditedName(String field, String original) async {
    if (field == 'fach') {
      return SubjectNames.displayName(
        original,
        stripGroup: true,
        teacher: widget.teacher,
      );
    }
    final prefs = await SharedPreferences.getInstance();
    final prefixed = prefs.getString(_aliasKey(field, original));
    if (prefixed != null) return prefixed;

    // Migration alter, nicht-namespaced Aliase
    final legacy = prefs.getString(original);
    if (legacy != null) {
      await prefs.setString(_aliasKey(field, original), legacy);
      return legacy;
    }
    return original;
  }

  Future<void> _toggleEdit(
    String field,
    bool isEditing,
    TextEditingController controller,
    String original,
  ) async {
    if (isEditing) {
      if (field == 'fach') {
        await SubjectNames.saveAlias(
          original,
          controller.text,
          teacher: widget.teacher,
        );
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_aliasKey(field, original), controller.text);
      }
      final custom = await _customFields();
      _custom
        ..clear()
        ..addAll(custom);
    }
    if (!mounted) return;
    setState(() {
      switch (field) {
        case 'fach':
          _editingFach = !_editingFach;
        case 'lehrer':
          _editingLehrer = !_editingLehrer;
        case 'raum':
          _editingRaum = !_editingRaum;
      }
    });
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Kopiert: $text')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text("Details"),
        actions: [
          IconButton(
            tooltip: 'Namen zurücksetzen',
            icon: const Icon(Icons.restart_alt),
            onPressed: _custom.isEmpty ? null : _resetAll,
          ),
        ],
      ),
      // Scrollbar, damit bei großer Schrift oder im geteilten Bildschirm
      // nichts abgeschnitten wird; passt alles, bleibt die untere Zeile unten.
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              32,
              24,
              32,
              24 + MediaQuery.paddingOf(context).bottom,
            ),
            sliver: SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                children: [
                  Column(
                    children: [
                      _buildFieldRow(
                        icon: Icons.book,
                        label: 'Fach',
                        hint: _noSubject ? 'Name eingeben' : null,
                        controller: _fachController,
                        isEditing: _editingFach,
                        iconColor: SubjectColors.forSubject(widget.lesson),
                        onToggle: () => _toggleEdit(
                          'fach',
                          _editingFach,
                          _fachController,
                          widget.lesson,
                        ),
                      ),
                      _buildFieldRow(
                        icon: Icons.person,
                        label: 'Lehrkraft',
                        controller: _lehrerController,
                        isEditing: _editingLehrer,
                        onToggle: () => _toggleEdit(
                          'lehrer',
                          _editingLehrer,
                          _lehrerController,
                          widget.teacher,
                        ),
                      ),
                      _buildFieldRow(
                        icon: Icons.meeting_room,
                        label: 'Raum',
                        controller: _raumController,
                        isEditing: _editingRaum,
                        onToggle: () => _toggleEdit(
                          'raum',
                          _editingRaum,
                          _raumController,
                          widget.room,
                        ),
                      ),
                    ],
                  ),
                  // Vorschläge nur für Stunden ohne Fach im Plan.
                  if (_noSubject)
                    SizedBox(
                      width: double.infinity,
                      child: SubjectSuggestionChips(
                        raw: widget.lesson,
                        teacher: widget.teacher,
                        date: DateFormat('dd.MM.yyyy').parse(widget.date),
                        onChosen: (name) => setState(() {
                          _fachController.text = name;
                          _editingFach = false;
                          _custom.add('fach');
                        }),
                      ),
                    ),
                  const SizedBox(height: 24),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("${widget.hour}. Stunde - ${widget.date}"),
                      IconButton(
                        tooltip: 'Stunde kopieren',
                        icon: const Icon(Icons.copy),
                        onPressed: () => _copyToClipboard(
                          '${widget.hour}. Stunde - ${widget.date}',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldRow({
    required IconData icon,
    required String label,
    required TextEditingController controller,
    required bool isEditing,
    required VoidCallback onToggle,
    Color? iconColor,
    String? hint,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        children: [
          Icon(icon, size: 30, color: iconColor),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 16)),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        enabled: isEditing,
                        controller: controller,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        decoration: InputDecoration(
                          hintText: hint,
                          contentPadding: EdgeInsets.zero,
                          isDense: true,
                          enabledBorder: const UnderlineInputBorder(
                            borderSide: BorderSide(width: 1),
                          ),
                          focusedBorder: const UnderlineInputBorder(
                            borderSide: BorderSide(width: 2),
                          ),
                          disabledBorder: const UnderlineInputBorder(
                            borderSide: BorderSide(width: 1),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: isEditing ? 'Speichern' : 'Bearbeiten',
                      icon: Icon(isEditing ? Icons.save : Icons.edit, size: 20),
                      onPressed: onToggle,
                    ),
                    IconButton(
                      tooltip: 'Wert kopieren',
                      icon: const Icon(Icons.copy, size: 20),
                      onPressed: () => _copyToClipboard(controller.text.trim()),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
