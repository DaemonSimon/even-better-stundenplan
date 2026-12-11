import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:better_stundenplan/components/event_description.dart';
import 'package:better_stundenplan/pages/calendar_event_page.dart';
import 'package:better_stundenplan/services/iserv_calendar.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('de_DE');
  });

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
}
