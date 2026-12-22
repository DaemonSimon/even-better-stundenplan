import '../l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  /// Fach und Raum lassen sich direkt antippen und bearbeiten; gespeichert
  /// wird beim Verlassen des Felds, mit Enter oder beim Zurückgehen.
  final FocusNode _fachFocus = FocusNode();
  final FocusNode _raumFocus = FocusNode();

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
    _fachFocus.addListener(() {
      if (!_fachFocus.hasFocus) _save('fach');
    });
    _raumFocus.addListener(() {
      if (!_raumFocus.hasFocus) _save('raum');
    });
    _loadEditedNames();
  }

  @override
  void dispose() {
    // Beim Zurückgehen noch offene Änderungen speichern.
    if (_fachFocus.hasFocus) _save('fach');
    if (_raumFocus.hasFocus) _save('raum');
    _fachFocus.dispose();
    _raumFocus.dispose();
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
    FocusScope.of(context).unfocus();
    await _loadEditedNames();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.namesRestored)));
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

  /// Speichert den eigenen Namen für Fach oder Raum. Ein leeres Feld
  /// oder der Name aus dem Plan entfernt den eigenen Namen wieder.
  Future<void> _save(String field) async {
    if (field == 'fach') {
      await SubjectNames.saveAlias(
        widget.lesson,
        _fachController.text,
        teacher: widget.teacher,
      );
    } else {
      final prefs = await SharedPreferences.getInstance();
      final value = _raumController.text.trim();
      if (value.isEmpty || value == widget.room) {
        await prefs.remove(_aliasKey('raum', widget.room));
        await prefs.remove(widget.room);
      } else {
        await prefs.setString(_aliasKey('raum', widget.room), value);
      }
    }
    final custom = await _customFields();
    if (!mounted) return;
    setState(() {
      _custom
        ..clear()
        ..addAll(custom);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(context.l10n.details),
        actions: [
          IconButton(
            tooltip: context.l10n.resetNames,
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
                      _buildEditableRow(
                        icon: Icons.book,
                        label: context.l10n.subject,
                        hint: _noSubject ? context.l10n.enterName : null,
                        controller: _fachController,
                        focusNode: _fachFocus,
                        iconColor: SubjectColors.forSubject(widget.lesson),
                      ),
                      _buildReadOnlyRow(
                        icon: Icons.person,
                        label: context.l10n.teacher,
                        value: _lehrerController.text,
                      ),
                      _buildEditableRow(
                        icon: Icons.meeting_room,
                        label: context.l10n.room,
                        controller: _raumController,
                        focusNode: _raumFocus,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Spacer(),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      context.l10n.periodOnDate(widget.hour, widget.date),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  TextStyle get _valueStyle => TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: Theme.of(context).colorScheme.primary,
  );

  Widget _buildRow({
    required IconData icon,
    required String label,
    required Widget value,
    Color? iconColor,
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
                value,
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Antippen und direkt bearbeiten – ohne Stift. Die Linie darunter zeigt
  /// beim Bearbeiten, dass das Feld aktiv ist.
  Widget _buildEditableRow({
    required IconData icon,
    required String label,
    required TextEditingController controller,
    required FocusNode focusNode,
    Color? iconColor,
    String? hint,
  }) {
    return _buildRow(
      icon: icon,
      label: label,
      iconColor: iconColor,
      value: TextField(
        controller: controller,
        focusNode: focusNode,
        style: _valueStyle,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => focusNode.unfocus(),
        onTapOutside: (_) => focusNode.unfocus(),
        decoration: InputDecoration(
          hintText: hint,
          contentPadding: const EdgeInsets.symmetric(vertical: 4),
          isDense: true,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: UnderlineInputBorder(
            borderSide: BorderSide(
              width: 2,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      ),
    );
  }

  /// Lehrkraft: nur Anzeige, nicht änderbar.
  Widget _buildReadOnlyRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return _buildRow(
      icon: icon,
      label: label,
      value: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        // Normale Textfarbe statt Akzentfarbe: nicht antippbar.
        child: Text(
          value,
          style: _valueStyle.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
