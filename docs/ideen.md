# Projektideen

Ideen für später. Noch nichts davon ist gebaut.

## 1. Einrichtung Schritt für Schritt beim ersten Start

**Problem:** Beim ersten Start gibt es nur eine Textwand (`lib/pages/welcome_page.dart`). Gute Funktionen sind aus und stecken in den Einstellungen, die kaum jemand öffnet:

- Erinnerungen an Hausaufgaben und Termine (aus)
- Abgleich mit dem IServ-Kalender, also Klausuren im Plan (aus)
- Kursgruppe A oder B
- Widget auf dem Startbildschirm (nur Android)

**Idee:** Ein kurzer Rundgang, ein Bildschirm pro Schritt, jeder mit "Überspringen":

1. **Willkommen:** Was die App kann, in einem Satz und mit Bild. Hinweis "inoffiziell" bleibt.
2. **Stundenplan:** Anmelden mit E-Mail und Schülercode.
3. **IServ (optional):** Anmelden, dann gibt es Aufgaben und Klausuren.
4. **Klausuren im Plan:** Schalter für den Kalender-Abgleich, nur wenn IServ angemeldet ist.
5. **Kursgruppe:** A, B oder "alle Stunden zeigen".
6. **Erinnerungen:** Ein- oder ausschalten und Uhrzeit wählen. Erst hier fragt das System nach der Erlaubnis für Benachrichtigungen, damit klar ist, wofür.
7. **Widget (nur Android):** Zeigen, wie man es auf den Startbildschirm legt.
8. **Fertig:** "Alles lässt sich später in den Einstellungen ändern."

**Zu klären**
- Sehen Nutzer, die schon angemeldet sind, den Rundgang nach einem Update? Vorschlag: nein, höchstens ein kurzer Hinweis auf neue Funktionen.
- Der Demo-Zugang muss weiter funktionieren, auch für die Prüfung bei Apple.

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
