# Projektideen

Ideen für später.

## 1. Einrichtung Schritt für Schritt beim ersten Start

Umgesetzt in Version 1.5.10 (`lib/pages/welcome_page.dart`). Die Frage nach der Kursgruppe kommt nur, wenn der Stundenplan Gruppen enthält.

## 2. Mittagessen (SmartMensa)

**Wie es heute läuft** ([start.bbs-papenburg.de/mensa.php](https://start.bbs-papenburg.de/mensa.php)):

1. [smartmensa.bbs-papenburg.de](https://smartmensa.bbs-papenburg.de/) öffnen und anmelden (IServ oder Gastzugang).
2. Im Speiseplan für zwei Wochen ein Essen "Buchen". Stornieren geht bis zu einer Deadline.
3. In der Pause das Abhol-Ticket auf der Startseite öffnen: QR-Code, Nummer und manchmal ein Symbol. Den QR-Code scannt man an der Essensausgabe.

**Was wir schon wissen** (getestet am 08.12.2026)
- Die Anmeldung läuft über IServ, mit denselben Zugangsdaten, die die App schon hat. IServ fragt dabei nichts zusätzlich ab.
- Nach der Anmeldung zeigt `index.php` den Speiseplan: Tag, Gericht, Beschreibung, Allergene, Preis (meist 4,00 €) und einen Knopf "Buchen".
- Ohne Anmeldung ist nichts zu sehen.

**Noch nicht bekannt**
- Was beim Buchen und Stornieren genau an den Server geht.
- Wie das Ticket aussieht und ob der QR-Code ein Bild oder Text ist.
- Wie bezahlt wird und wo die Deadline steht.

Wir haben nichts gebucht, um das herauszufinden. Das sollten wir mit einem echten, gewollten Essen tun.

**Ausbaustufen**, von einfach nach aufwendig:

1. **Knopf "Mittagessen":** Öffnet die SmartMensa im Browser über der App, wie die IServ-Abgabe. Die Anmeldung erledigt der Browser. Wenig Aufwand, kein Auslesen.
2. **Speiseplan in der App:** Die App meldet sich mit den gespeicherten IServ-Daten an und zeigt den Plan, zum Beispiel unter jedem Tag in der Tagesansicht. Nur lesen, Buchen weiter im Browser.
3. **Buchen und Ticket in der App:** Buchen, Stornieren, Deadline anzeigen. Das Ticket mit QR-Code öffnet sich in der Pause mit einem Tipp, auch offline. Optional eine Erinnerung vor der Deadline.

**Achtung**
- Ab Stufe 2 liest die App die SmartMensa aus, dafür brauchen wir die Erlaubnis von Schule bzw. Betreiber. Apple kann danach fragen (Regel 5.2.2).
- Bei Stufe 3 geht es um echtes Geld. Ein Fehler in der App darf kein Essen doppelt buchen und keine Stornierung verpassen.
- Die SmartMensa kann sich jederzeit ändern. Wenn das Auslesen scheitert, muss es wieder den Knopf aus Stufe 1 geben.
- Der Demo-Zugang braucht einen erfundenen Speiseplan.
