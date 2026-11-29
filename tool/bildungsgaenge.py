"""Erzeugt assets/bildungsgaenge.json: Fächer und Lernfelder je Bildungsgang
mit kurzen Namen als Vorschläge für die Alias-Bearbeitung.

Quelle: Stundentafeln auf https://bbs-papenburg.de/new/bildungsangebote.php
(Stand siehe STAND). Die kurzen Namen sind von Hand vergeben. Bei Änderungen
der Schulseite hier anpassen und neu erzeugen:  python3 tool/bildungsgaenge.py
"""
import json, os

STAND = '2026-11-29'
QUELLE = 'https://bbs-papenburg.de/new/bildungsangebote.php'

# Allgemeine Fächer, die viele Bildungsgänge gemeinsam haben.
BFS = [('Deutsch', 'Deutsch/Kommunikation'), ('Englisch', 'Fremdsprache/Kommunikation'),
       ('Politik', ''), ('Sport', ''), ('Religion', 'Religion/WuN'),
       ('Praxis', 'Berufsbezogener Lernbereich Praxis'), ('Coaching', 'Beratung und Coaching im beruflichen Kontext')]
BS = [('Deutsch', 'Deutsch/Kommunikation'), ('Englisch', ''), ('Politik', '')]
FO12 = [('Deutsch', ''), ('Englisch', ''), ('Mathe', 'Mathematik'), ('Naturwissenschaften', 'Naturwissenschaft'), ('Politik', ''), ('Sport', '')]
FO11 = [('Deutsch', 'Deutsch/Kommunikation'), ('Englisch', 'Fremdsprache/Kommunikation'), ('Mathe', 'Mathematik'),
        ('Politik', ''), ('Sport', ''), ('Religion', 'Religion/WuN')]
FS = [('Deutsch', 'Deutsch / Kommunikation'), ('Englisch', 'Englisch / Kommunikation'), ('Mathe', 'Mathematik'),
      ('Naturwissenschaften', ''), ('Politik', '')]
METALL_GRUND = [('Handwerkzeuge', 'Fertigen von Bauelementen mit handgeführten Werkzeugen', 1),
                ('Maschinen', 'Fertigen von Bauelementen mit Maschinen', 1),
                ('Baugruppen', 'Herstellen von einfachen Baugruppen', 1),
                ('Instandhaltung', 'Warten technischer Systeme', 1)]
BAU_GRUND = [('Baustelle', 'Einrichten einer Baustelle', 1), ('Gründung', 'Erschließen und Gründen eines Bauwerks', 1),
             ('Mauern', 'Mauern eines einschaligen Baukörpers', 1), ('Stahlbeton', 'Herstellen eines Stahlbetonbauteils', 1),
             ('Holzkonstruktion', 'Herstellen einer Holzkonstruktion', 1), ('Beschichten', 'Beschichten und Bekleiden eines Baukörpers', 1)]
KFZ = [('Wartung', 'Fahrzeuge und Systeme nach Vorgaben warten und inspizieren', 1),
       ('Baugruppen', 'Einfache Baugruppen und Systeme prüfen, demontieren, austauschen und montieren', 1),
       ('Fehlersuche', 'Funktionsstörungen identifizieren und beseitigen', 1),
       ('Umrüsten', 'Umrüstarbeiten nach Kundenwünschen durchführen', 1),
       ('Inspektion', 'Inspektionen und Zusatzarbeiten durchführen', 2),
       ('Bordnetz', 'Funktionsstörungen an Bordnetz-, Ladestrom- und Startsystemen diagnostizieren und beheben', 2),
       ('Verschleißteile', 'Verschleißbehaftete Baugruppen und Systeme instand setzen', 2),
       ('Motormanagement', 'Mechatronische Systeme des Antriebsmanagements diagnostizieren', 2),
       ('Komfortsysteme', 'Serviceaufgaben an Komfort- und Sicherheitssystemen durchführen', 3),
       ('Fahrwerk & Bremsen', 'Schäden an Fahrwerks- und Bremssystemen instand setzen', 3),
       ('Vernetzte Systeme', 'Vernetzte Antriebs-, Komfort- und Sicherheitssysteme diagnostizieren und instand setzen', 3),
       ('Prüfungen & Abnahmen', 'Fahrzeuge für Sicherheitsprüfungen und Abnahmen vorbereiten', 4),
       ('Antrieb', 'Antriebskomponenten reparieren', 4),
       ('Nachrüsten', 'Systeme und Komponenten aus-, um- und nachrüsten', 4)]

def lf(*items, start=1, prefix='Lernfeld'):
    """(kurz, original[, jahr]) mit fortlaufender Lernfeld-Nummer."""
    out = []
    for n, item in enumerate(items, start):
        kurz, original, *jahr = item
        out.append((kurz, f'{prefix} {n}: {original}', *jahr))
    return out

G = []  # (id, name, [faecher])
def add(id, name, *gruppen):
    G.append((id, name, [f for g in gruppen for f in g]))

add('B7VTI1', 'Informationstechnische Assistenten (ITA)',
    [('Deutsch', ''), ('Englisch', ''), ('Politik', ''), ('Sport', '', 2)],
    lf(('Technische Doku', 'Technische Dokumente erstellen und verwalten', 1),
       ('Mikrocontroller', 'Rechner in technische Prozesse einbinden', 1),
       ('PC-Technik', 'PC‐Systeme planen, einrichten und administrieren', 1),
       ('Datenbanken', 'Datenbanken planen, erstellen und pflegen', 1),
       ('Netzwerktechnik', 'Rechnernetze nach Vorgaben einrichten', 2),
       ('Programmieren', 'Software für technische Anwendungen entwickeln', 2),
       ('Elektrotechnik', 'Energieversorgung für informationstechnische Systeme sicherstellen', 2),
       ('Projektarbeit', 'Projekte planen, durchführen und auswerten', 2), prefix='LF'),
    [('Mathe', 'Ergänzungsbildungsgang zum Erwerb der Fachhochschulreife: Mathematik'),
     ('Physik', 'Ergänzungsbildungsgang zum Erwerb der Fachhochschulreife: Physik')])
add('BSEF', 'IT-Berufe (Fachinformatiker)', BS,
    lf(('Betrieb & Rolle', 'Das Unternehmen und die eigene Rolle im Betrieb beschreiben', 1),
       ('Arbeitsplätze', 'Arbeitsplätze nach Kundenwunsch ausstatten', 1),
       ('Netzwerke', 'Clients in Netzwerke einbinden', 1),
       ('IT-Sicherheit', 'Schutzbedarfsanalyse im eigenen Arbeitsbereich durchführen', 1),
       ('Programmieren', 'Software zur Verwaltung von Daten anpassen', 2),
       ('Service & Support', 'Serviceanfragen bearbeiten', 2),
       ('Cyber-physische Systeme', 'Cyber-physische Systeme ergänzen', 2),
       ('Datenbanken', 'Daten systemübergreifend bereitstellen', 2),
       ('Netzwerkdienste', 'Netzwerke und Dienste bereitstellen', 2),
       ('Oberflächen', 'Benutzerschnittstellen gestalten und entwickeln', 3),
       ('Anwendungsentwicklung', 'Funktionalität in Anwendungen realisieren', 3),
       ('Kundenprojekte', 'Kundenspezifische Anwendungsentwicklung durchführen', 3)))
add('BSEEG', 'Elektroniker/in Energie- und Gebäudetechnik', BS,
    lf(('Elektro-Grundlagen', 'Elektrotechnische Systeme analysieren, Funktionen prüfen und Fehler beheben', 1),
       ('Installation', 'Elektrische Systeme planen und installieren', 1),
       ('Steuerungstechnik', 'Steuerungen und Regelungen analysieren und realisieren', 1),
       ('IT-Systeme', 'Informationstechnische Systeme bereitstellen', 1),
       ('Energieversorgung', 'Elektroenergieversorgung und Sicherheit von Anlagen und Geräten konzipieren', 2),
       ('Messen & Prüfen', 'Elektrotechnische Systeme analysieren und prüfen', 2),
       ('SPS', 'Steuerungen und Regelungen für Systeme programmieren und realisieren', 2),
       ('Energiewandlung', 'Energiewandlungssysteme auswählen und integrieren', 2),
       ('Gebäudekommunikation', 'Kommunikation von Systemen in Wohn- und Zweckbauten planen und realisieren', 3),
       ('Haustechnik', 'Elektrische Geräte und Anlagen der Haustechnik planen, in Betrieb nehmen und übergeben', 3),
       ('Energietechnik', 'Energietechnische Systeme errichten, in Betrieb nehmen und instand halten', 3),
       ('Anlagenplanung', 'Energie- und gebäudetechnische Anlagen planen und realisieren', 4),
       ('Anlagen anpassen', 'Energie- und gebäudetechnische Systeme in Stand anpassen und dokumentieren', 4)))
add('BSEBT', 'Elektroniker/in für Betriebstechnik', BS,
    lf(('Elektro-Grundlagen', 'Elektrotechnische Systeme analysieren und Funktionen prüfen', 1),
       ('Installation', 'Elektrische Installationen planen und ausführen', 1),
       ('Steuerungstechnik', 'Steuerungen analysieren und anpassen', 1),
       ('IT-Systeme', 'Informationstechnische Systeme bereitstellen', 1),
       ('Energieversorgung', 'Elektroenergieversorgung und Sicherheit von Betriebsmitteln gewährleisten', 2),
       ('Messen & Prüfen', 'Geräte und Baugruppen in Anlagen analysieren und prüfen', 2),
       ('SPS', 'Steuerungen für Anlagen programmieren und realisieren', 2)),
    [('Gebäudetechnik', 'Lernfeld 9: Gebäudetechnische Anlagen ausführen und in Betrieb nehmen', 3),
     ('Energietechnik', 'Lernfeld 10: Energietechnische Anlagen errichten in Stand halten', 3),
     ('Automatisierung', 'Lernfeld 11: Automatisierte Anlagen in Betrieb nehmen und in Stand halten', 3),
     ('Anlagenplanung', 'Lernfeld 12: Elektrotechnische Anlagen planen und realisieren', 4),
     ('Instandhaltung', 'Lernfeld 13: Elektrotechnische Anlagen in Stand halten und ändern', 4)])
add('BSEMA', 'Mechatroniker/in', BS,
    lf(('Mechatronische Systeme', 'Analysieren von Funktionszusammenhängen in mechatronischen Systemen', 1),
       ('Mechanik', 'Herstellen mechatronischer Teilsysteme', 1),
       ('Elektroinstallation', 'Installieren elektrischer Betriebsmittel unter Beachtung sicherheitstechnischer Aspekte', 1),
       ('Elektro & Hydraulik', 'Untersuchen der Energie- und Informationsflüsse in elektrischen und hydraulischen Baugruppen', 1),
       ('Informatik', 'Kommunizieren mit Hilfe von Datenverarbeitungssystemen', 1),
       ('Arbeitsplanung', 'Planen und Organisieren von Arbeitsabläufen', 2),
       ('Teilsysteme', 'Realisieren mechatronischer Teilsysteme', 2),
       ('Systementwurf', 'Design und Erstellen mechatronischer Systeme', 2),
       ('Informationsfluss', 'Untersuchen des Informationsflusses in komplexen mechatronischen Systemen', 3),
       ('Montage', 'Planen der Montage und Demontage', 3),
       ('Inbetriebnahme', 'Inbetriebnahme, Fehlersuche und Instandsetzung', 3),
       ('Instandhaltung', 'Vorbeugende Instandhaltung', 4),
       ('Kundenübergabe', 'Übergabe von mechatronischen Systemen an Kunden', 4)))
add('BSMIN', 'Industriemechaniker/in', [('Deutsch', 'Deutsch/Kommunikation'), ('Politik', '')],
    lf(*METALL_GRUND,
       ('Zerspanung', 'Fertigen von Einzelteilen mit Werkzeugmaschinen', 2),
       ('Steuerungstechnik', 'Installieren und Inbetriebnehmen steuerungstechnischer Systeme', 2),
       ('Montage', 'Montieren von technischen Teilsystemen', 2),
       ('CNC', 'Fertigen auf numerisch gesteuerten Werkzeugmaschinen', 2),
       ('Instandsetzung', 'Instandsetzen von technischen Systemen', 2),
       ('Inbetriebnahme', 'Herstellen und Inbetriebnehmen von technischen Systemen', 3),
       ('Qualitätssicherung', 'Überwachen der Produkt- und Prozessqualität', 3),
       ('Instandhaltung', 'Instandhalten von technischen Systemen', 3),
       ('Automatisierung', 'Sicherstellen der Betriebsfähigkeit automatisierter Systeme', 3),
       ('Projekte', 'Planen und Realisieren technischer Systeme', 4),
       ('Optimierung', 'Optimieren von technischen Systemen', 4)))
add('BSMAF', 'Maschinen- und Anlagenführer/in Metall', [('Deutsch', 'Deutsch/Kommunikation'), ('Politik', '')],
    lf(*METALL_GRUND,
       ('Zerspanung', 'Fertigen von Einzelteilen mit Werkzeugmaschinen', 2),
       ('Steuerungstechnik', 'Installieren und Inbetriebnehmen steuerungstechnischer Maschinen', 2),
       ('Montage', 'Montieren von technischen Teilsystemen', 2),
       ('CNC', 'Fertigen auf numerisch gesteuerten Werkzeugmaschinen', 2),
       ('Instandsetzung', 'Instandsetzen von technischen Systemen', 2)))
add('BSMFB', 'Feinwerkmechaniker/in', [('Deutsch', 'Deutsch / Kommunikation'), ('Englisch', ''), ('Politik', 'Politik (inkl. Wirtschaft und Sozialkunde)')],
    lf(*METALL_GRUND,
       ('Drehen & Fräsen', 'Herstellen von Dreh- und Frästeilen', 2),
       ('CNC', 'Programmieren und Fertigen auf numerisch gesteuerten Werkzeugmaschinen', 2),
       ('Teilsysteme', 'Herstellen technischer Teilsysteme', 2),
       ('Steuerungstechnik', 'Planen und in Betrieb nehmen steuerungstechnischer Systeme', 2),
       ('Instandhaltung', 'Instandhalten von Funktionseinheiten', 2),
       ('Feinbearbeitung', 'Feinbearbeiten von Flächen', 3),
       ('Kunststoff', 'Herstellen von Bauteilen und Baugruppen aus Kunststoff', 3),
       ('CAD/CAM', 'Planen und Organisieren rechnergestützter Fertigung', 3),
       ('Instandhaltung', 'Instandhalten technischer Systeme', 3)),
    [('Schweißen', 'Lernfeld 14a: Fertigen von Schweißkonstruktionen', 3),
     ('Montage', 'Lernfeld 15a: Montieren, Demontieren und in Betrieb nehmen technischer Systeme', 3),
     ('Automatisierung', 'Lernfeld 16a: Programmieren automatisierter Systeme und Anlagen', 3),
     ('Feinmechanik', 'Lernfeld 14b: Herstellen von feinmechanischen Systemen', 3),
     ('Abtragen', 'Lernfeld 14c: Herstellen von Werkstücken durch Abtragen', 3),
     ('Stanztechnik', 'Lernfeld 15c: Herstellen von Werkzeugen der Stanztechnik', 3),
     ('Formentechnik', 'Lernfeld 16c: Herstellen von Werkzeugen der Formentechnik', 3)])
add('BSMM1', 'Metallbauer/in Konstruktionstechnik', [],
    lf(*METALL_GRUND,
       ('Blech', 'Herstellen von Blechbauteilen', 2),
       ('Profile', 'Herstellen von Konstruktionen aus Profilen', 2),
       ('Umformen', 'Herstellen von Umformteilen', 2),
       ('Montage', 'Demontieren und montieren von Baugruppen in der Werkstatt', 2),
       ('Stahlbau', 'Herstellen von Stahl- und Metallbaukonstruktionen', 3),
       ('Türen & Tore', 'Herstellen von Türen, Toren und Gittern', 3),
       ('Fenster & Fassaden', 'Herstellen von Fenstern, Fassaden und Glasanbauten', 3),
       ('Treppen & Geländer', 'Herstellen von Treppen und Geländern', 4),
       ('Instandhaltung', 'Instandhalten von Systemen des Metall und Stahlbaus', 4)))
add('BSMKM', 'Konstruktionsmechaniker/in', [],
    lf(*METALL_GRUND,
       ('Blech', 'Herstellen von Baugruppen aus Blechen', 2),
       ('Montage', 'Montieren und Demontieren von Baugruppen', 2),
       ('Umformen', 'Umformen von Profilen', 2),
       ('Profile', 'Herstellen von Baugruppen von Profilen', 2),
       ('Blechkonstruktionen', 'Herstellen von Konstruktionen aus Blechbauteilen', 3),
       ('Profilkonstruktionen', 'Herstellen von Konstruktionen aus Profilen', 3),
       ('Montage', 'Montieren und Demontieren von Metallkonstruktionen', 3),
       ('Instandhaltung', 'Instandhalten von Produkten der Konstruktionstechnik', 4),
       ('Fertigung', 'Herstellen von Produkten der Konstruktionstechnik', 4),
       ('Anpassen', 'Ändern und Anpassen von Produkten der Konstruktionstechnik', 4)))
add('BSMPP', 'Technische/r Produktdesigner/in', [('Deutsch', ''), ('Englisch', ''), ('Politik', '')],
    lf(('Technische Systeme', 'Technische Systeme analysieren und erfassen', 1),
       ('CAD', 'Bauteile und Baugruppen nach Vorgabe computerunterstützt erstellen', 1),
       ('Werkstoffe & Fertigung', 'Auswirkungen ausgewählter Fertigungsverfahren und Werkstoffe auf die Bauteilkonstruktion berücksichtigen', 1),
       ('Kundenaufträge', 'Aufträge kundenorientiert ausführen', 1),
       ('Umformteile', 'Bauteile aus metallischen Werkstoffen unter Berücksichtigung von Umformverfahren im Kontext von Baugruppen entwickeln', 2),
       ('Kunststoffteile', 'Bauteile aus Kunststoffen unter Berücksichtigung von Ur- und Umformverfahren im Kontext von Baugruppen entwickeln', 2),
       ('Zerspanung', 'Bauteile unter Berücksichtigung von trennenden Fertigungsverfahren im Kontext von Baugruppen entwickeln', 2),
       ('Gussteile', 'Bauteile aus metallischen Werkstoffen unter Berücksichtigung von Urformverfahren im Kontext von Baugruppen entwickeln', 2),
       ('3D-Baugruppen', '3D-Datensätze von Baugruppen unter Berücksichtigung von Fügeverfahren und Montagetechniken erstellen und modifizieren', 3),
       ('3D-Design', '3D-Datensätze von Bauteilen nach Designvorgaben erstellen und modifizieren', 3),
       ('Normteile', '3D-Datensätze von Baugruppen unter Verwendung von Normteilen sowie Kaufteilen erstellen und modifizieren', 3),
       ('3D-Konstruktion', '3D-Datensätze von komplex aufgebauten Baugruppen aus Designideen erstellen und modifizieren', 4),
       ('Produktentwicklung', 'Produktentwicklung kundenorientiert ausführen', 4)))
add('BSRLB', 'Land- und Baumaschinenmechatroniker/in', [],
    lf(('Wartung', 'Warten und Pflegen von Fahrzeugen oder Systemen', 1),
       ('Baugruppen', 'Demontieren, Instandsetzen und Montieren von fahrzeugtechnischen Baugruppen oder Systemen', 1),
       ('Elektrik', 'Prüfen und Instandsetzen elektrischer und elektronischer Systeme', 1),
       ('Steuerungstechnik', 'Prüfen und Instandsetzen von Steuerungs- und Regelungssystemen', 1),
       ('Metallbearbeitung', 'Herstellen von Bauteilen für Maschinen, Geräte und Anlagen', 2),
       ('Motoren', 'Instandhalten von Verbrennungsmotoren', 2),
       ('Fahrzeugelektrik', 'Prüfen und Instandsetzen von fahrzeugelektrischen Systemen', 2),
       ('Hydraulik', 'Prüfen und Instandsetzen von hydraulischen Steuerungs- und Regelungssystemen', 2),
       ('Kraftübertragung', 'Prüfen und Instandsetzen von Kraftübertragungssystemen an Maschinen und Geräten', 3),
       ('Fahrwerke', 'Instandhalten von Fahrwerken an Maschinen und Geräten', 3),
       ('Komplexe Steuerungen', 'Prüfen und Instandsetzen von komplexen Steuerungs- und Regelungssystemen', 3),
       ('Maschinen instand halten', 'Instandhalten von Maschinen, Geräten und Anlagen', 4),
       ('Übergabe', 'In- und Außerbetriebnehmen und Übergeben von Maschinen, Geräten und Anlagen', 4), prefix='LF'))
add('BSRMP', 'Kfz-Mechatroniker/in Pkw', lf(*KFZ))
add('BSRMN', 'Kfz-Mechatroniker/in Nutzfahrzeuge', lf(*KFZ))
add('BSFFK', 'Fahrzeuglackierer/in', BS,
    lf(('Metall vorbereiten', 'Metallische Untergründe bearbeiten', 1),
       ('Kunststoff vorbereiten', 'Nichtmetallische Untergründe bearbeiten', 1),
       ('Oberflächen', 'Oberflächen und Objekte herstellen', 1),
       ('Gestaltung', 'Oberflächen gestalten', 1),
       ('Erstlackierung', 'Erstbeschichtungen ausführen', 2),
       ('Instandsetzung', 'Instandsetzungsmaßnahmen durchführen', 2),
       ('Reparaturlackierung', 'Reparaturlackierungen ausführen', 2),
       ('Objektgestaltung', 'Objekte gestalten', 2),
       ('Lackiertechnik', 'Lackierverfahren anwenden', 3),
       ('Effektlackierung', 'Design- und Effektlackierungen ausführen', 3),
       ('Aufbereitung', 'Oberflächen aufbereiten', 3),
       ('Werbetechnik', 'Mobile Werbeträger gestalten', 3)))
add('BSFM', 'Maler/in und Lackierer/in', BS,
    lf(('Beschichten', 'Oberflächen vorbereiten und beschichten', 1),
       ('Untergründe', 'Nichtmetallische Untergründe bearbeiten', 1),
       ('Metall', 'Metallische Untergründe bearbeiten', 1),
       ('Gestaltung', 'Oberflächen gestalten', 1),
       ('Renovieren', 'Überholungs- und Erneuerungsbeschichtungen ausführen', 2),
       ('Trockenbau', 'Trockenbauelemente verarbeiten', 2),
       ('Putz', 'Putzoberflächen erstellen und instand setzen', 2),
       ('Tapezieren', 'Oberflächen bekleiden und gestalten', 2),
       ('Spezialbeschichtung', 'Schutz- und Spezialbeschichtungen ausführen', 3),
       ('Wärmedämmung', 'Wärmedämmmaßnahmen ausführen', 3),
       ('Fassaden', 'Fassaden beschichten und gestalten', 3),
       ('Innenräume', 'Innenräume bekleiden und gestalten', 3)))
add('BSHTI', 'Tischler/in', BS,
    lf(('Holz-Grundlagen', 'Einfache Produkte aus Holz herstellen', 1),
       ('Holzwerkstoffe', 'Zusammengesetzte Produkte aus Holz und Holzwerkstoffen herstellen', 1),
       ('Werkstoffe', 'Produkte aus unterschiedlichen Werkstoffen herstellen', 1),
       ('Kleinmöbel', 'Kleinmöbel herstellen', 1),
       ('Einzelmöbel', 'Einzelmöbel herstellen', 2),
       ('Systemmöbel', 'Systemmöbel herstellen', 2),
       ('Einbaumöbel', 'Einbaumöbel herstellen und montieren', 2),
       ('Innenausbau', 'Raumbezogene Elemente des Innenausbaus herstellen und montieren', 2),
       ('Innenausbau 2', 'Bauelemente des Innenausbaus herstellen und montieren', 3),
       ('Fenster & Türen', 'Baukörper abschließende Bauelemente herstellen und montieren', 3),
       ('Instandhaltung', 'Erzeugnisse warten und instand halten', 3),
       ('Arbeitsauftrag', 'Einen Arbeitsauftrag aus dem Tätigkeitsfeld ausführen', 3)))
add('BSBMA', 'Maurer/in', lf(*BAU_GRUND[:5], ('Beschichten', 'Beschichten und Bekleiden eines Bauteiles', 1),
    ('Wände', 'Mauern einer einschaligen Wand', 2), ('Zweischalige Wand', 'Mauern einer zweischaligen Wand', 2),
    ('Decken', 'Herstellen einer Massivdecke', 2), ('Putz', 'Putzen einer Wand', 2),
    ('Trockenbau', 'Herstellen einer Wand in Trockenbauweise', 2), ('Estrich', 'Herstellen von Estrich', 2),
    ('Treppen', 'Herstellen einer geraden Treppe', 3), ('Bögen', 'Überdecken einer Öffnung mit einem Bogen', 3),
    ('Naturstein', 'Herstellen einer Natursteinmauer', 3), ('Besondere Bauteile', 'Mauern besonderer Bauteile', 3),
    ('Sanierung', 'Instandsetzen und Sanieren eines Bauteiles', 3)))
add('BSBSB', 'Straßenbauer/in', lf(*BAU_GRUND,
    ('Straßenbau', 'Bauen einer Erschließungsstraße', 2), ('Erdbau', 'Herstellen eines Erddammes', 2),
    ('Rohrleitungen', 'Einbauen einer Rohrleitung', 2), ('Pflastern', 'Pflastern einer Fläche mit künstlichen Steinen', 2),
    ('Asphalt', 'Bauen einer Asphaltstraße', 3), ('Naturstein-Pflaster', 'Herstellen einer Pflasterdecke aus Naturstein', 3),
    ('Betonstraße', 'Einbauen einer Fahrbahndecke aus Beton', 3), ('Straßensanierung', 'Instandsetzen einer Straße', 3)))
add('BSBZI', 'Zimmerer/Zimmerin', lf(*BAU_GRUND,
    ('Dachstuhl', 'Abbinden und Richten eines Satteldaches', 2), ('Holzwände', 'Errichten einer tragenden Holzwand', 2),
    ('Trennwände', 'Einziehen einer leichten Trennwand', 2), ('Holzdecken', 'Einbauen einer Holzbalkendecke', 3),
    ('Holztreppen', 'Herstellen einer geraden Holztreppe', 3), ('Walmdach', 'Schiften am gleich geneigten Walmdach', 3),
    ('Walmdach 2', 'Schiften am ungleich geneigten Walmdach', 3), ('Gauben', 'Einbauen einer Gaube und eines Dachflächenfensters', 3),
    ('Hallenbau', 'Fertigen eines Hallenbinders', 3), ('Wendeltreppen', 'Konstruieren einer gewendelten Holztreppe', 3),
    ('Fachwerk', 'Sanieren eines Fachwerkhauses', 3), ('Energiehaus', 'Warten eines Niedrigenergiehauses', 3)))
add('BSBBZ', 'Bauzeichner/in', lf(('Bauplanung', 'Mitwirken bei der Bauplanung', 1), ('Aufmaß', 'Aufnehmen eines Bauwerkes', 1),
    ('Grundstück', 'Erschließen eines Baugrundstückes', 1), ('Gründung', 'Planen einer Gründung', 1),
    ('Keller', 'Planen eines Kellergeschosses', 1), ('Stahlbeton', 'Konstruieren eines Stahlbetonbalkens', 2),
    ('Treppen', 'Konstruieren von Treppen', 2), ('Decken', 'Planen einer Geschossdecke', 2),
    ('Dachtragwerk', 'Entwerfen eines Dachtragwerkes', 2), ('Bauantrag', 'Erstellen eines Bauantrages', 3),
    ('Außenwand', 'Entwickeln einer Außenwand', 3), ('Hallen', 'Planen einer Halle', 3),
    ('Dachaufbau', 'Konstruieren eines Dachaufbaues', 3), ('Innenausbau', 'Ausbauen eines Geschosses', 3)))
add('BSWBA', 'Bankkaufleute', [('Deutsch', ''), ('Englisch', ''), ('Politik', ''), ('Sport', '')],
    lf(('Betrieb & Rolle', 'Die eigene Rolle im Betrieb und im Wirtschaftsleben mitgestalten', 1),
       ('Privatkonten', 'Konten für Privatkunden führen und den Zahlungsverkehr abwickeln', 1),
       ('Firmenkonten', 'Konten für Geschäfts- und Firmenkunden führen und den Zahlungsverkehr abwickeln', 1),
       ('Sparen', 'Kunden über Anlagen auf Konten und staatlich gefördertes Sparen beraten', 1),
       ('Kredite', 'Allgemein-Verbraucherdarlehensverträge abschließen', 1),
       ('VWL', 'Marktmodelle anwenden', 2),
       ('Rechnungswesen', 'Wertströme und Geschäftsprozesse erfassen und dokumentieren', 2),
       ('Wertpapiere', 'Kunden über die Anlage in Finanzinstrumenten beraten', 2),
       ('Baufinanzierung', 'Baufinanzierungen abschließen', 2),
       ('Wirtschaftspolitik', 'Gesamtwirtschaftliche Einflüsse analysieren und beurteilen', 3),
       ('Controlling', 'Wertschöpfungsprozesse erfolgsorientiert steuern', 3),
       ('Vorsorge', 'Kunden über Produkte der Vorsorge und Absicherung informieren', 3),
       ('Firmenkredite', 'Finanzierungen für Geschäfts- und Firmenkunden abschließen', 3)))
add('BSWGW', 'Kaufleute im Gesundheitswesen', BS,
    lf(('Betrieb', 'Den Betrieb erkunden und darstellen'), ('Ausbildung', 'Die Berufsausbildung selbstverantwortlich mitgestalten'),
       ('Rechnungswesen', 'Geschäftsprozesse erfassen und auswerten'), ('Marketing', 'Märkte analysieren und Marketinginstrumente anwenden'),
       ('Beschaffung', 'Dienstleistungen und Güter beschaffen und verwalten'), ('Dienstleistungen', 'Dienstleistungen anbieten'),
       ('Dokumentation', 'Dienstleistungen dokumentieren'), ('Abrechnung', 'Dienstleistungen abrechnen'),
       ('Controlling', 'Geschäftsprozesse erfolgsorientiert steuern'), ('Personal', 'Personalwirtschaftliche Aufgaben wahrnehmen'),
       ('Finanzierung', 'Investitionen finanzieren')))
add('BSWIK', 'Industriekaufleute', BS,
    [('Wirtschaftsprozesse', 'Grundlagen und Prozesse des Wirtschaftens'),
     ('Geschäftsprozesse', 'Lernfeld 2: Marktorientierte Geschäftsprozesse eines Industriebetriebes erfassen', 1),
     ('Rechnungswesen', 'Lernfeld 3: Buchführung/Werteströme und Werte erfassen und dokumentieren', 1),
     ('KLR', 'Lernfeld 4: Kosten- und Leistunsrechnung/Wertschöpfungsprozesse analysieren', 1),
     ('Produktion', 'Lernfeld 5: Leistungserstellungsprozesse planen, steuern und kontrollieren', 2),
     ('Beschaffung', 'Lernfeld 6: Beschaffungsprozesse planen, steuern und kontrollieren', 2),
     ('Personal', 'Lernfeld 7: Personalprozesse planen, steuern und kontrollieren', 2),
     ('Jahresabschluss', 'Lernfeld 8: Jahresabschluss analysieren und bewerten', 2),
     ('Weltwirtschaft', 'Lernfeld 9: Das Unternehmen im gesamt- und weltwirtschaftlichen Zusammenhang einordnen', 3),
     ('Absatz', 'Lernfeld 10: Absatzprozesse planen, steuern und kontrollieren', 3),
     ('Finanzierung', 'Lernfeld 11: Investitions- und Finanzierungsprozesse planen', 3),
     ('Wirtschaftspolitik', 'Lernfeld 12a: Konjunktur- und Wirtschaftspolitik', 3),
     ('Unternehmensstrategie', 'Lernfeld 12b: Unternehmensstrategien und Unternehmensprojekte', 3)])
add('BSWKG', 'Kaufleute im Groß- und Außenhandelsmanagement', BS,
    lf(('Betrieb & Rolle', 'Das Unternehmen präsentieren und die eigene Rolle mitgestalten'), ('Aufträge', 'Aufträge kundenorientiert bearbeiten'),
       ('Beschaffung', 'Beschaffungsprozesse durchführen'), ('Rechnungswesen', 'Werteströme erfassen und dokumentieren'),
       ('Kaufverträge', 'Kaufverträge erfüllen'), ('Marketing', 'Ein Marketingskonzepet entwickeln'),
       ('Außenhandel', 'Außenhandelsgeschäfte anbahnen'), ('Bilanz & Auswertung', 'Werteströme auswerten'),
       ('Digitale Werkzeuge', 'Geschäftsprozesse mit digitalen Werkzeugen unterstützen'), ('KLR', 'Kosten- und Leistungsrechnung durchführen'),
       ('Lager', 'Waren lagern'), ('Logistik', 'Warentransporte abwicklen'), ('Projekt', 'Ein Projekt im Großhandel planen und durchführen')))
add('BSWKM', 'Kaufleute für Büromanagement', BS,
    lf(('Betrieb & Rolle', 'Die eigene Rolle im Betrieb mitgestalten und den Betrieb präsentieren', 1),
       ('Büroorganisation', 'Büroprozesse gestalten und Arbeitsvorgänge organisieren', 1), ('Aufträge', 'Aufträge bearbeiten', 1),
       ('Beschaffung', 'Sachgüter und Dienstleitungen beschaffen und Verträge schließen', 1),
       ('Kundenbindung', 'Kunden akquirieren und binden', 2), ('Rechnungswesen', 'Wertströme erfassen und beurteilen', 2),
       ('Kommunikation', 'Gesprächssituationen bewältigen', 2), ('Personal', 'Personalwirtschaftliche Aufgaben wahrnehmen', 2),
       ('Finanzierung', 'Liquidität sichern und Finanzierung vorbereiten', 3), ('Controlling', 'Wertschöpfungsprozesse erfolgsorientiert steuern', 3),
       ('Geschäftsprozesse', 'Geschäftsprozesse darstellen und optimieren', 3), ('Veranstaltungen', 'Veranstaltungen und Geschäftsreisen organisieren', 3),
       ('Projekt', 'Ein Projekt planen und durchführen', 3)))
add('BSWKE', 'Einzelhandelskaufleute, Verkäufer/innen', [('Deutsch', ''), ('Niederländisch', ''), ('Politik', '')],
    lf(('Unternehmen', 'Das Einzelhandelsunternehmen repräsentieren'), ('Verkauf', 'Verkaufsgespräche kundenorientiert führen'),
       ('Kasse', 'Kunden im Servicebereich Kasse betreuen'), ('Warenpräsentation', 'Waren präsentieren'),
       ('Werbung', 'Werben und den Verkauf fördern'), ('Einkauf', 'Waren beschaffen'),
       ('Lager', 'Waren annehmen, lagern und pflegen'), ('Rechnungswesen', 'Geschäftsprozesse erfassen und kontrollieren'),
       ('Preise', 'Preispolitische Maßnahmen vorbereiten und durchführen'), ('Besondere Verkäufe', 'Besondere Verkaufssituationen bewältigen'),
       ('Controlling', 'Geschäftsprozesse erfolgsorientiert steuern'), ('Marketing', 'Mit Marketingkonzepten Kunden gewinnen und binden'),
       ('Personal', 'Personaleinsatz planen und Mitarbeiter führen'), ('Unternehmensführung', 'Ein Einzelhandelsunternehmen leiten und entwickeln')))
add('BSGMF', 'Medizinische/r Fachangestellte/r', BS + [('Religion', ''), ('Sport', '')],
    lf(('Gesundheitswesen', 'Im Beruf und Gesundheitswesen orientieren'), ('Patientenempfang', 'Patienten empfangen und begleiten'),
       ('Hygiene', 'Praxishygiene und Schutz vor Infektionskrankheiten organisieren'),
       ('Bewegungsapparat', 'Bei Diagnostik und Therapie von Erkrankungen des Bewegungsapparates assistieren'),
       ('Notfälle', 'Zwischenfällen vorbeugen und in Notfallsituationen Hilfe leisten'), ('Warenwirtschaft', 'Waren beschaffen und verwalten'),
       ('Praxisorganisation', 'Praxisabläufe im Team organisieren'),
       ('Urogenitalsystem', 'Patienten bei diagnostischen und therapeutischen Maßnahmen der Erkrankungen des Urogenitalsystems begleiten'),
       ('Verdauung', 'Patienten bei diagnostischen und therapeutischen Maßnahmen der Erkrankungen des Verdauungssystems begleiten'),
       ('Wundversorgung', 'Patienten bei kleinen chirurgischen Behandlungen begleiten und Wunden versorgen'),
       ('Prävention', 'Patienten bei der Prävention begleiten'), ('Berufsperspektiven', 'Berufliche Perspektiven entwickeln')),
    [('Labor', 'Zusatzqualifikation: Labortechnische Maßnahmen planen, organisieren und durchführen')])
add('BSGZM', 'Zahnmedizinische/r Fachangestellte/r',
    lf(('Gesundheitswesen', 'Im Beruf und Gesundheitswesen orientieren'), ('Patientenempfang', 'Patienten empfangen und begleiten'),
       ('Hygiene', 'Praxishygiene organisieren'), ('Kariestherapie', 'Kariestherapie begleiten'),
       ('Endodontie', 'Endodontische Behandlungen begleiten'), ('Praxisorganisation', 'Praxisabläufe organisieren'),
       ('Notfälle', 'Zwischenfällen vorbeugen und in Notfallsituationen Hilfe leisten'), ('Chirurgie', 'Chirurgische Behandlungen begleiten'),
       ('Warenwirtschaft', 'Waren beschaffen und verwalten'),
       ('Parodontologie & Röntgen', 'Behandlungen von Erkrankungen der Mundhöhle und des Zahnhalteapparates begleiten; Röntgen und Strahlenschutzmaßnahmen vorbereiten'),
       ('Prophylaxe', 'Prophylaxemaßnahmen planen und durchführen'), ('Prothetik', 'Prothetische Behandlungen begleiten'),
       ('Praxisprozesse', 'Praxisprozesse mitgestalten')))
add('BSKFR', 'Friseur/in',
    lf(('Ausbildung', 'In Ausbildung und Beruf orientieren', 1), ('Kundenbetreuung', 'Kunden empfangen und betreuen', 1),
       ('Haarpflege', 'Haare und Kopfhaut pflegen', 1), ('Frisurenberatung', 'Frisuren empfehlen', 1),
       ('Haare schneiden', 'Haare schneiden', 2), ('Frisuren', 'Frisuren erstellen', 2),
       ('Dauerwelle', 'Haare dauerhaft umformen', 2), ('Tönen', 'Haare tönen', 2),
       ('Färben', 'Haare färben und blondieren', 3), ('Nägel', 'Hände und Nägel pflegen und gestalten', 3),
       ('Make-up', 'Haut dekorativ gestalten', 3), ('Betriebsprozesse', 'Betriebliche Prozesse mitgestalten', 3),
       ('Komplexe Dienstleistungen', 'Komplexe Friseurdienstleistungen durchführen', 3)))
add('B1EEG', 'BFS dual Elektrotechnik', BFS,
    lf(('Elektro-Grundlagen', 'Elektrotechnische Systeme analysieren, Funktionen prüfen und Fehler beheben'),
       ('Installation', 'Elektrische Systeme planen und installieren'),
       ('Steuerungstechnik', 'Steuerungen und Regelungen analysieren und realisieren'),
       ('IT-Systeme', 'Informationssysteme bereitstellen')))
add('B1EMA', 'BFS dual Mechatronik', BFS,
    lf(('Mechatronische Systeme', 'Analysieren von Funktionszusammenhängen in mechatronischen Systemen'),
       ('Mechanik', 'Herstellen mechanischer Teilsysteme'),
       ('Elektroinstallation', 'Installieren elektrischer Betriebsmittel unter Beachtung sicherheitstechnischer Aspekte'),
       ('Elektronik', 'Untersuchen der Energie- und Informationsflüsse in elektrischen Baugruppen'),
       ('Informatik', 'Kommunizieren mit Hilfe von Datenverarbeitungssystemen')))
add('B1H1', 'BFS dual Holztechnik', BFS,
    lf(('Holz-Grundlagen', 'Einfache Produkte aus Holz herstellen'), ('Holzwerkstoffe', 'Zusammengesetzte Produkte aus Holz und Holzwerkstoffen'),
       ('Werkstoffe', 'Produkte aus unterschiedlichen Werkstoffen herstellen'), ('Kleinmöbel', 'Kleinmöbel herstellen')))
add('B1MAM1', 'BFS dual Anlagenmechanik', BFS,
    lf(('Handwerkzeuge', 'Bauelemente mit handgeführten Werkzeugen fertigen'), ('Maschinen', 'Bauelemente mit Maschinen fertigen'),
       ('Montage', 'Baugruppen herstellen und montieren'), ('Instandhaltung', 'Technische Systeme instand halten')))
add('B1MIM1', 'BFS dual Industriemechanik', BFS, lf(*[(a, b) for a, b, _ in METALL_GRUND]))
add('B1MKM1', 'BFS dual Konstruktionstechnik', BFS, lf(*[(a, b) for a, b, _ in METALL_GRUND]))
add('B1R1', 'BFS dual Fahrzeugtechnik', BFS, lf(*[(a, b) for a, b, _ in KFZ[:4]]))
add('B1SDG1', 'BFS dual Gesundheit', BFS,
    [('Gesundheitswesen', 'Im Beruf und Gesundheitswesen orientieren'), ('Patientenempfang', 'Patienten empfangen und begleiten'),
     ('Hygiene', 'Praxishygiene und Schutz vor Infektionskrankheiten organisieren'),
     ('Bewegungsapparat', 'Diagnostik und Therapie von Erkrankungen des Bewegungsapparates assistieren'),
     ('Notfälle', 'Zwischenfällen vorbeugen und in Notfallsituationen Hilfe leisten'),
     ('Verdauung', 'Patienten bei diagnostischen und therapeutischen Maßnahmen der Erkrankungen des Verdauungssystems begleiten'),
     ('Urogenitalsystem', 'Patienten bei diagnostischen und therapeutischen Maßnahmen der Erkrankungen des Urogenitaltraktes begleiten'),
     ('Kariestherapie', 'Patienten bei Kariestherapie begleiten'), ('Endodontie', 'Patienten bei endodontischen Behandlungen begleiten'),
     ('Haarpflege', 'Haare und Kopfhaut pflegen'), ('Frisurenberatung', 'Frisuren empfehlen'), ('Frisuren', 'Frisuren erstellen')])
add('B1WDW1', 'BFS dual Wirtschaft', BFS,
    [('Berufsorientierung', 'Eine berufliche Perspektive entwickeln'), ('Arbeitsplatz', 'Den Arbeitsplatz gestalten'),
     ('Mathe', 'Mathematik im beruflichen Kontext')])
add('B1B1', 'BFS dual Bautechnik', BFS)
add('B1F1', 'BFS dual Farbtechnik und Raumgestaltung', BFS)
add('BIVV1', 'Berufseinstiegsschule Sprache und Integration',
    [('Deutsch', 'Deutsch als Zweitsprache'), ('Mathe', 'Mathematik (Grundlagen)'), ('Politik', 'Politik (Einführung in die Kultur und Lebenswelt)'),
     ('Praxis', 'Praxis (Einführung in das Berufs- und Arbeitsleben)')])
add('BITV1', 'Berufseinstiegsschule Technik Klasse 1', [('Metalltechnik', ''), ('Bautechnik', ''), ('Holztechnik', '')])
add('BITE2', 'Berufseinstiegsschule Technik Klasse 2', [('Metalltechnik', ''), ('Bautechnik', ''), ('Holztechnik', '')])
add('F2ETK1T', 'Fachschule Elektrotechnik', FS,
    [('Projektarbeit', 'Projekte planen, realisieren und auswerten'), ('Technik erweitern', 'Technische Lösungen erweitern'),
     ('Technik entwickeln', 'Technische Lösungen entwickeln'), ('Optimierung', 'Technische Lösungen oder Prozesse optimieren'),
     ('Produktion', 'Produktionsprozesse planen und steuern'), ('Führung', 'Führungsaufgaben und Personalverantwortung übernehmen'),
     ('Qualität', 'Qualität prüfen und verbessern'), ('BWL & Nachhaltigkeit', 'Ökonomisch und nachhaltig handeln')])
add('F2MAK1T', 'Fachschule Maschinentechnik', FS,
    lf(('Projektarbeit', 'Projekte planen, realisieren und auswerten'), ('Technik erweitern', 'Technische Lösungen erweitern'),
       ('Technik entwickeln', 'Technische Lösungen entwickeln'), ('Optimierung', 'Technische Lösungen oder Prozesse optimieren'),
       ('Produktion', 'Produktionsprozesse planen und steuern'), ('Führung', 'Führungsaufgaben und Personalverantwortung übernehmen'),
       ('Qualität', 'Qualität prüfen und verbessern'), ('BWL & Nachhaltigkeit', 'Ökonomisch und nachhaltig handeln'), prefix='Modul'))
add('F2WBB', 'Fachschule Betriebswirtschaft', FS[:2] + [('Mathe', 'Mathematik / Naturwissenschaft'), ('Naturwissenschaften', 'Mathematik / Naturwissenschaft'), ('Politik', '')],
    lf(('Unternehmen', 'Das Unternehmen im systemischen Kontext'), ('Rechnungswesen', 'Betriebliche Werteströme beurteilen'),
       ('Wirtschaftsrecht', 'Wirtschaftsrechtliche Sachverhalte prüfen'), ('VWL', 'Mikro- und Makroökonomie'),
       ('Personal', 'Personalwirtschaft'), ('Informatik', 'Berufliche Informatik'),
       ('Beschaffung & Produktion', 'Beschaffungs- und Leistungserstellung'), ('KLR', 'Kosten- und Leistungsrechnung'),
       ('Marketing', 'Marketing'), ('Finanzierung', 'Investition und Finanzierung'),
       ('Gründung', 'Unternehmerische Selbstständigkeit'), ('Wahlangebot', 'Optionale Lernangebote'), prefix='Modul'))
BG = [('Deutsch', ''), ('Englisch', ''), ('Mathe', 'Mathematik'), ('Spanisch', 'Spanisch (optional)'), ('Geschichte', ''),
      ('Politik', ''), ('Religion', ''), ('Sport', '')]
add('FGT1V', 'Berufliches Gymnasium Technik', [('Technik', 'Technik (Profilfach)')], BG,
    [('Naturwissenschaften', 'Naturwissenschaft'), ('BWL/VWL', 'Betriebs-/Volkswirtschaft'), ('Informatik', 'Informationsverarbeitung'), ('Praxis', '')])
add('FGW1V', 'Berufliches Gymnasium Wirtschaft', [('BRC', 'BRC (Profilfach)'), ('VWL', 'Volkswirtschaft')], BG,
    [('Naturwissenschaften', 'Naturwissenschaft'), ('Informatik', 'Informationsverarbeitung'), ('Praxis', '')])
add('FGG1V', 'Berufliches Gymnasium Gesundheit und Soziales', [('Gesundheit/Pflege', 'Gesundheit/Pflege (Profilfach)')], BG,
    [('Biologie', ''), ('BWL/VWL', 'Betriebs-/Volkswirtschaft'), ('Informatik', 'Berufliche Informatik'), ('Praxis', 'Praxis (schwerpunktbezogen)')])
add('FOT11T', 'Fachoberschule Technik Klasse 11', FO11, [('Technik', 'Grundlagen technischer Prozesse und Systeme')])
add('FOTSS2V', 'Fachoberschule Technik Klasse 12', FO12,
    [('Systemanalyse', '12.1 Komplexe technische Systeme analysieren'), ('Konstruktion', '12.2 Technische Systeme entwerfen'),
     ('Umsetzung', '12.3 Planungen realisieren'), ('Optimierung', '12.4 Technische Systeme optimieren'),
     ('Produktion', '12.5 Produktionsprozesse wirtschaftlich gestalten'), ('Projekt', '12.6 Ein technisches Projekt planen, durchführen, dokumentieren und evaluieren')])
add('FOVVGE1T', 'Fachoberschule Gestaltung Klasse 11', FO11, [('Gestaltung', 'Grundlagen der Gestaltung (Typografie, Farbtheorie sowie Kunst- und Designgeschichte)')])
add('FOVGE2V', 'Fachoberschule Gestaltung Klasse 12', FO12,
    [('Gestaltungselemente', '12.1 Mit Gestaltungselementen experimentieren'), ('Gestaltung planen', '12.2 Gestalterische Prozesse planen'),
     ('Gestaltung umsetzen', '12.3 Gestalterische Prozesse realisieren'), ('Präsentation', '12.4 Gestaltungsprodukte präsentieren'),
     ('EDV', '12.5 EDV berufsbezogen nutzen')])
add('FOW1T', 'Fachoberschule Wirtschaft Klasse 11', FO11, [('BWL', 'Unternehmensstrukturen, Werte und Wertströme')])
add('FOW2V', 'Fachoberschule Wirtschaft Klasse 12', FO12,
    [('Projekte', '12.1 Projekte planen, durchführen und auswerten'), ('Marketing', '12.2 Marktorientierte Absatzentscheidungen unter Einsatz kaufmännischer Steuerungsinstrumente treffen'),
     ('Rechnungswesen', '12.3 Betriebliche Leistungen kundenorientiert erstellen und dokumentieren'),
     ('Wirtschaftspolitik', '12.4 Ergebnisse wirtschaftspolitischer Entscheidungsprozesse nationaler und internationaler Akteure beurteilen'),
     ('Datenbanken & Excel', '12.5 Datenbankmanagementsysteme und Tabellenkalkulationsprogramme anwenden')])

# Klassen im virtuellen Stundenplan heißen z. B. "ITA26-1": Kürzel des
# Bildungsgangs + Einschulungsjahr. Zuordnung der Kürzel; bei zwei Einträgen
# gilt der erste für das 1. Jahr, der zweite ab dem 2. Jahr. Nur ITA ist
# bestätigt, der Rest ist aus den Kürzeln erschlossen.
KLASSEN = {
    'ITA': ['B7VTI1'], 'WIT': ['BSEF'],
    'EEG': ['BSEEG'], 'EBT': ['BSEBT'], 'EME': ['BSEMA'],
    'MIM': ['BSMIN'], 'MAF': ['BSMAF'], 'MFM': ['BSMFB'], 'MKM': ['BSMKM'],
    'MKO': ['BSMM1'], 'MLM': ['BSRLB'], 'MTP': ['BSMPP'],
    'FLA': ['BSFFK'], 'FML': ['BSFM'], 'HTI': ['BSHTI'], 'KFR': ['BSKFR'],
    'BBZ': ['BSBBZ'], 'BMA': ['BSBMA'], 'BST': ['BSBSB'], 'BZI': ['BSBZI'],
    'WBA': ['BSWBA'], 'WIK': ['BSWIK'], 'WKG': ['BSWKG'], 'WKB': ['BSWKM'], 'WE': ['BSWKE'],
    'GAZ': ['BSGMF'], 'GZA': ['BSGZM'],
    'BFB': ['B1B1'], 'BFE': ['B1EEG'], 'BFF': ['B1F1'], 'BFG': ['B1SDG1'], 'BFH': ['B1H1'],
    'BFMI': ['B1MIM1'], 'BFMK': ['B1MKM1'], 'BFR': ['B1R1'], 'BFW': ['B1WDW1'],
    'BESP': ['BIVV1'], 'BEST': ['BITV1', 'BITE2'],
    'FOT': ['FOT11T', 'FOTSS2V'], 'FOW': ['FOW1T', 'FOW2V'], 'FOG': ['FOVVGE1T', 'FOVGE2V'],
    'FSE': ['F2ETK1T'], 'FSM': ['F2MAK1T'], 'FSW': ['F2WBB'],
    'GYT': ['FGT1V'], 'GYW': ['FGW1V'], 'GYG': ['FGG1V'],
}

def fach(item):
    kurz, original, *jahr = item
    out = {'name': kurz}
    if original and original != kurz: out['original'] = original
    if jahr: out['jahr'] = jahr[0]
    return out

for ids in KLASSEN.values():
    for i in ids: assert i in {g[0] for g in G}, i
data = {'stand': STAND, 'quelle': QUELLE, 'klassen': KLASSEN, 'bildungsgaenge': [
    {'id': id, 'name': name, 'faecher': [fach(f) for f in faecher]} for id, name, faecher in sorted(G, key=lambda g: g[1].lower())]}
ids = [g[0] for g in G]; assert len(ids) == len(set(ids)), 'doppelte id'
path = os.path.join(os.path.dirname(__file__), '..', 'assets', 'bildungsgaenge.json')
with open(path, 'w', encoding='utf-8') as f:
    json.dump(data, f, ensure_ascii=False, indent=1); f.write('\n')
print(len(G), 'Bildungsgänge,', sum(len(g[2]) for g in G), 'Fächer')
