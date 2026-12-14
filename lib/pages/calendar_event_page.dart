import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../components/event_description.dart';
import '../components/homework_image_viewer.dart';
import '../services/calendar_event_notes.dart';
import '../services/homework_attachments.dart';
import '../services/iserv_calendar.dart';

/// Ganze Seite zu einem Kalendertermin, z. B. einer Klausur: oben der
/// Titel, darunter Datum, Uhrzeit, Ort und weitere Angaben, darunter die
/// Beschreibung wie in IServ.
///
/// Beschreibung und eigene Bilder lassen sich für sich selbst ergänzen;
/// das bleibt auf dem Gerät, IServ ändert sich nicht.
class CalendarEventPage extends StatefulWidget {
  const CalendarEventPage({super.key, required this.event, this.noteStore});

  final IservCalendarEvent event;

  /// Für Tests austauschbar.
  final CalendarEventNoteStore? noteStore;

  static bool isAllDay(IservCalendarEvent event) =>
      event.start.hour == 0 &&
      event.start.minute == 0 &&
      (event.end == null || event.end!.difference(event.start).inHours >= 23);

  /// "08:00–09:30", "08:00" oder "Ganztägig".
  static String timeText(IservCalendarEvent event) {
    if (isAllDay(event)) return 'Ganztägig';
    final start = DateFormat('HH:mm').format(event.start);
    final end = event.end;
    if (end == null || !end.isAfter(event.start)) return '$start Uhr';
    return '$start–${DateFormat('HH:mm').format(end)} Uhr';
  }

  /// "Freitag, 4. Dezember 2026", bei mehreren Tagen "… bis …".
  static String dateText(IservCalendarEvent event) {
    final format = DateFormat('EEEE, d. MMMM yyyy', 'de_DE');
    final start = format.format(event.start);
    final end = event.end;
    if (end == null) return start;
    // Ganztägige Termine enden um 0 Uhr des Folgetags.
    final lastDay = isAllDay(event)
        ? end.subtract(const Duration(minutes: 1))
        : end;
    final sameDay =
        lastDay.year == event.start.year &&
        lastDay.month == event.start.month &&
        lastDay.day == event.start.day;
    return sameDay || lastDay.isBefore(event.start)
        ? start
        : '$start bis ${format.format(lastDay)}';
  }

  @override
  State<CalendarEventPage> createState() => _CalendarEventPageState();
}

class _CalendarEventPageState extends State<CalendarEventPage> {
  late final CalendarEventNoteStore _store =
      widget.noteStore ?? CalendarEventNoteStore();
  final _picker = ImagePicker();
  CalendarEventNote _note = const CalendarEventNote();
  bool _picking = false;

  IservCalendarEvent get event => widget.event;

  @override
  void initState() {
    super.initState();
    _store.load(event.id).then((note) {
      if (mounted) setState(() => _note = note);
    });
  }

  Future<void> _saveNote(CalendarEventNote note) async {
    setState(() => _note = note);
    await _store.save(event.id, note);
  }

  Future<void> _editDescription() async {
    final current = _note.description ?? event.description.trim();
    final edited = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _DescriptionEditor(initial: current),
      ),
    );
    if (edited == null || !mounted) return;
    // Gleich wie in IServ: keine eigene Fassung merken.
    final same = edited.trim() == event.description.trim();
    await _saveNote(
      _note.copyWith(description: () => same ? null : edited.trim()),
    );
  }

  Future<void> _restoreDescription() =>
      _saveNote(_note.copyWith(description: () => null));

  Future<void> _addImages(ImageSource source) async {
    setState(() => _picking = true);
    try {
      final picked = source == ImageSource.camera
          ? [
              ?await _picker.pickImage(
                source: ImageSource.camera,
                imageQuality: 85,
                maxWidth: 2000,
              ),
            ]
          : await _picker.pickMultiImage(imageQuality: 85, maxWidth: 2000);
      final saved = await HomeworkAttachments.copyPicked(picked);
      if (saved.isNotEmpty && mounted) {
        await _saveNote(
          _note.copyWith(imagePaths: [..._note.imagePaths, ...saved]),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Bilder konnten nicht geöffnet werden: $error'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _chooseImageSource() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Foto aufnehmen'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Aus der Galerie'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source != null) await _addImages(source);
  }

  Future<void> _removeImage(String path) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Bild entfernen?'),
        content: const Text('Das Bild wird von diesem Gerät gelöscht.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Entfernen'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _saveNote(
      _note.copyWith(
        imagePaths: [
          for (final p in _note.imagePaths)
            if (p != path) p,
        ],
      ),
    );
    await HomeworkAttachments.deleteOwned([path]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final edited = _note.description != null;
    final description = (_note.description ?? event.description).trim();
    final sectionStyle = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.bold,
    );

    return Scaffold(
      appBar: AppBar(title: Text(event.isExam ? 'Klausur' : 'Termin')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            if (event.isExam)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Chip(
                    avatar: Icon(
                      Icons.assignment_late_outlined,
                      size: 18,
                      color: scheme.onErrorContainer,
                    ),
                    label: const Text('Klausur'),
                    labelStyle: TextStyle(color: scheme.onErrorContainer),
                    backgroundColor: scheme.errorContainer,
                    side: BorderSide.none,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ),
            SelectableText(
              event.displayTitle,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _InfoRow(
              icon: Icons.event_outlined,
              text: CalendarEventPage.dateText(event),
            ),
            _InfoRow(
              icon: Icons.schedule,
              text: CalendarEventPage.timeText(event),
            ),
            if (event.location.trim().isNotEmpty)
              _InfoRow(icon: Icons.place_outlined, text: event.location.trim()),
            if (event.calendar.trim().isNotEmpty)
              _InfoRow(
                icon: Icons.calendar_month_outlined,
                text: event.calendar.trim(),
                label: 'Kalender',
              ),
            for (final detail in event.details)
              _InfoRow(
                icon: _iconFor(detail.label),
                text: detail.text,
                label: detail.label,
              ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(child: Text('Beschreibung', style: sectionStyle)),
                TextButton.icon(
                  onPressed: _editDescription,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Bearbeiten'),
                ),
              ],
            ),
            if (edited)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.edit_note,
                      size: 16,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Von dir bearbeitet, nur auf diesem Gerät',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _restoreDescription,
                      child: const Text('IServ-Fassung'),
                    ),
                  ],
                ),
              ),
            if (description.isEmpty)
              Text(
                edited
                    ? 'Du hast die Beschreibung geleert.'
                    : 'In IServ ist keine Beschreibung eingetragen.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              )
            else
              EventDescription(text: description),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(child: Text('Eigene Bilder', style: sectionStyle)),
                TextButton.icon(
                  onPressed: _picking ? null : _chooseImageSource,
                  icon: const Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 18,
                  ),
                  label: Text(_picking ? 'Wird geöffnet …' : 'Hinzufügen'),
                ),
              ],
            ),
            if (_note.imagePaths.isEmpty)
              Text(
                'Zum Beispiel ein Foto vom Tafelbild oder Lernzettel. Die '
                'Bilder bleiben nur auf diesem Gerät.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              )
            else
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final path in _note.imagePaths)
                    _Thumbnail(
                      path: path,
                      onOpen: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          fullscreenDialog: true,
                          builder: (_) => HomeworkImageViewer(path: path),
                        ),
                      ),
                      onRemove: () => _removeImage(path),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  static IconData _iconFor(String label) => switch (label) {
    'Gruppen' => Icons.groups_outlined,
    'Kategorie' => Icons.label_outline,
    'Erstellt von' || 'Gestellt von' => Icons.person_outline,
    'Starttermin' || 'Abgabetermin' => Icons.event_available_outlined,
    'Aufgabenstatus' => Icons.task_alt,
    _ => Icons.info_outline,
  };
}

/// Vorschaubild mit Löschen-Knopf in der Ecke.
class _Thumbnail extends StatelessWidget {
  const _Thumbnail({
    required this.path,
    required this.onOpen,
    required this.onRemove,
  });

  final String path;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    const size = 104.0;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onTap: onOpen,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.file(
                File(path),
                cacheWidth: thumbnailCacheWidth(context, size),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const Center(child: Icon(Icons.broken_image_outlined)),
              ),
            ),
          ),
          Positioned(
            top: 2,
            right: 2,
            child: Material(
              color: Colors.black54,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onRemove,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.close,
                    size: 16,
                    color: Colors.white,
                    semanticLabel: 'Bild entfernen',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ganzer Bildschirm zum Bearbeiten der Beschreibung.
class _DescriptionEditor extends StatefulWidget {
  const _DescriptionEditor({required this.initial});

  final String initial;

  @override
  State<_DescriptionEditor> createState() => _DescriptionEditorState();
}

class _DescriptionEditorState extends State<_DescriptionEditor> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Beschreibung bearbeiten'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, _controller.text),
            child: const Text('Speichern'),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  autofocus: true,
                  expands: true,
                  maxLines: null,
                  minLines: null,
                  keyboardType: TextInputType.multiline,
                  textAlignVertical: TextAlignVertical.top,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'Was kommt dran? Was musst du mitbringen?',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tipp: Zeilen mit "• " oder "- " am Anfang werden zu '
                'Aufzählungspunkten. Die Änderung bleibt nur auf diesem '
                'Gerät, IServ ändert sich nicht.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text, this.label});

  final IconData icon;
  final String text;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  if (label != null)
                    TextSpan(
                      text: '$label: ',
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  TextSpan(text: text),
                ],
              ),
              style: theme.textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}
