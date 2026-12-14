import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:better_stundenplan/components/event_description.dart';
import 'package:better_stundenplan/pages/calendar_event_page.dart';
import 'package:better_stundenplan/services/calendar_event_notes.dart';
import 'package:better_stundenplan/services/iserv_calendar.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('de_DE');
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('parseDescription', () {
    test('behält Zeilen und erkennt Listenpunkte', () {
      expect(parseDescription('Themen:\r\n• Joins\r\n• Gruppieren'), const [
        DescriptionBlock('Themen:'),
        DescriptionBlock('Joins', bullet: true),
        DescriptionBlock('Gruppieren', bullet: true),
      ]);
    });

    test('hängt umbrochene Zeilen an den Listenpunkt an', () {
      expect(
        parseDescription('• Writing a business \r\nletter\r\n• Grammar'),
        const [
          DescriptionBlock('Writing a business letter', bullet: true),
          DescriptionBlock('Grammar', bullet: true),
        ],
      );
    });

    test('entfernt Trennstriche am Zeilenende', () {
      expect(parseDescription('Zinsen berechnen  ---  \r\nVokabeln  ---'), [
        const DescriptionBlock('Zinsen berechnen'),
        const DescriptionBlock('Vokabeln'),
      ]);
    });
  });

  testWidgets('Termin-Seite zeigt Titel, Angaben und Beschreibung', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CalendarEventPage(
          event: IservCalendarEvent(
            id: 'k',
            title: 'Datenbanken (Klausur) - TEST-1',
            start: DateTime(2026, 12, 9, 10),
            end: DateTime(2026, 12, 9, 11, 30),
            calendar: 'Klausurplan',
            location: 'Raum B7',
            details: const [IservCalendarDetail('Gruppen', 'TEST-1')],
            description: 'Themen:\r\n• Joins\r\n• Gruppieren',
          ),
        ),
      ),
    );

    expect(find.text('Datenbanken'), findsOneWidget);
    expect(find.text('Mittwoch, 9. Dezember 2026'), findsOneWidget);
    expect(find.text('10:00–11:30 Uhr'), findsOneWidget);
    expect(find.text('Raum B7'), findsOneWidget);
    expect(find.textContaining('TEST-1', findRichText: true), findsOneWidget);
    expect(find.text('Beschreibung'), findsOneWidget);
    expect(find.text('Themen:', findRichText: true), findsOneWidget);
    expect(find.text('Joins', findRichText: true), findsOneWidget);
  });

  testWidgets('Termin ohne Beschreibung sagt das', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CalendarEventPage(
          event: IservCalendarEvent(
            id: 'x',
            title: 'Elternabend',
            start: DateTime(2026, 12, 9, 18),
          ),
        ),
      ),
    );
    expect(
      find.text('In IServ ist keine Beschreibung eingetragen.'),
      findsOneWidget,
    );
  });

  test('eigene Notizen werden pro Termin gespeichert', () async {
    final store = CalendarEventNoteStore();
    await store.save(
      'k1',
      const CalendarEventNote(description: 'Lernen!', imagePaths: ['/a.jpg']),
    );
    final note = await store.load('k1');
    expect(note.description, 'Lernen!');
    expect(note.imagePaths, ['/a.jpg']);
    expect((await store.load('k2')).isEmpty, isTrue);

    await store.save('k1', const CalendarEventNote());
    expect((await store.load('k1')).isEmpty, isTrue);
  });

  testWidgets('Beschreibung lässt sich bearbeiten und zurücksetzen', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CalendarEventPage(
          event: IservCalendarEvent(
            id: 'k',
            title: 'Datenbanken (Klausur) - TEST-1',
            start: DateTime(2026, 12, 9, 10),
            description: 'Joins',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bearbeiten'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Joins\n• Kapitel 3 lernen');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(find.text('Kapitel 3 lernen', findRichText: true), findsOneWidget);
    expect(
      find.text('Von dir bearbeitet, nur auf diesem Gerät'),
      findsOneWidget,
    );
    expect(
      (await CalendarEventNoteStore().load('k')).description,
      'Joins\n• Kapitel 3 lernen',
    );

    await tester.tap(find.text('IServ-Fassung'));
    await tester.pumpAndSettle();
    expect(find.text('Kapitel 3 lernen', findRichText: true), findsNothing);
    expect(find.text('Joins', findRichText: true), findsOneWidget);
    expect((await CalendarEventNoteStore().load('k')).isEmpty, isTrue);
  });

  testWidgets('zeigt eigene Bilder und den Knopf zum Hinzufügen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'calendar_event_notes': '{"k":{"images":["/gibt/es/nicht.jpg"]}}',
    });
    await tester.pumpWidget(
      MaterialApp(
        home: CalendarEventPage(
          event: IservCalendarEvent(
            id: 'k',
            title: 'Klausur',
            start: DateTime(2026, 12, 9, 10),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Eigene Bilder'),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('Eigene Bilder'), findsOneWidget);
    expect(find.text('Hinzufügen'), findsOneWidget);
    expect(find.bySemanticsLabel('Bild entfernen'), findsOneWidget);
  });
}
