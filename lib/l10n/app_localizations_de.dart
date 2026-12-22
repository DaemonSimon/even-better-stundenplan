// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Better Stundenplan';

  @override
  String get timetable => 'Stundenplan';

  @override
  String get tasks => 'Aufgaben';

  @override
  String get homework => 'Hausaufgaben';

  @override
  String get homeworkSingular => 'Hausaufgabe';

  @override
  String get calendar => 'Kalender';

  @override
  String get settings => 'Einstellungen';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get save => 'Speichern';

  @override
  String get delete => 'Löschen';

  @override
  String get close => 'Schließen';

  @override
  String get copy => 'Kopieren';

  @override
  String get copied => 'Kopiert';

  @override
  String get rename => 'Umbenennen';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get signIn => 'Anmelden';

  @override
  String get logout => 'Abmelden';

  @override
  String get today => 'Heute';

  @override
  String get description => 'Beschreibung';

  @override
  String get privacyPolicy => 'Datenschutzerklärung';

  @override
  String get password => 'Passwort';

  @override
  String get subject => 'Fach';

  @override
  String get teacher => 'Lehrkraft';

  @override
  String get room => 'Raum';

  @override
  String get building => 'Gebäude';

  @override
  String get floor => 'Etage';

  @override
  String get exam => 'Klausur';

  @override
  String errorWithDetails(String details) {
    return 'Fehler: $details';
  }

  @override
  String get linkOpenFailed => 'Link konnte nicht geöffnet werden';

  @override
  String get browserOpenFailed => 'Browser konnte nicht geöffnet werden.';

  @override
  String photosOpenFailed(String error) {
    return 'Fotos konnten nicht geöffnet werden: $error';
  }

  @override
  String photosSaveFailed(String error) {
    return 'Fotos konnten nicht gespeichert werden: $error';
  }

  @override
  String get openingPhotos => 'Fotos werden geöffnet';

  @override
  String get addPhotos => 'Fotos hinzufügen';

  @override
  String get addImages => 'Bilder hinzufügen';

  @override
  String periodSingle(String period) {
    return '$period. Stunde';
  }

  @override
  String periodDouble(String first, String last) {
    return '$first.+$last. Stunde';
  }

  @override
  String periodShort(String periods) {
    return '$periods. Std';
  }

  @override
  String periodOnDate(String period, String date) {
    return '$period. Stunde - $date';
  }

  @override
  String subjectPeriodTitle(String subject, String periods) {
    return '$subject · $periods. Stunde';
  }

  @override
  String startsIn(int minutes) {
    return 'Beginnt in ${minutes}m';
  }

  @override
  String get freePeriod => 'Freie Stunde';

  @override
  String get lunchBreak => 'Mittagspause 13:15 – 13:45';

  @override
  String get nameSubjectPlaceholder => '✎ Benennen';

  @override
  String get noSubjectName => 'Ohne Fachnamen ✎';

  @override
  String substituteFor(String substitute, String teacher) {
    return '$substitute statt $teacher';
  }

  @override
  String roomChange(String note) {
    return 'Raumänderung: $note';
  }

  @override
  String roomBlocked(String room) {
    return '$room gesperrt';
  }

  @override
  String roomBlockedReason(String room, String reason) {
    return '$room gesperrt: $reason';
  }

  @override
  String get noLessonsToday => 'Kein Unterricht an diesem Tag';

  @override
  String get noLessonsThisWeek => 'Kein Unterricht in dieser Woche';

  @override
  String get homeworkPresent => 'Hausaufgaben vorhanden';

  @override
  String get showCalendarEntries => 'Kalendereinträge anzeigen';

  @override
  String get nextWeek => 'Nächste Woche';

  @override
  String get previousWeek => 'Vorherige Woche';

  @override
  String get noDataFound => 'Keine Daten gefunden';

  @override
  String get sessionExpired => 'Sitzung abgelaufen – bitte neu anmelden.';

  @override
  String get networkError => 'Netzwerkfehler – bitte erneut versuchen.';

  @override
  String get dayView => 'Tagesansicht';

  @override
  String get refreshIservCalendar => 'IServ-Kalender aktualisieren';

  @override
  String get calendarSyncFailed =>
      'Kalender-Sync fehlgeschlagen. Gespeicherte Termine bleiben sichtbar.';

  @override
  String get loginBanner =>
      'Für den Stundenplan anmelden. Hausaufgaben kannst du auch ohne Anmeldung lokal eintragen.';

  @override
  String get offlineBanner =>
      'Offline – gespeicherter Stand. Wird automatisch aktualisiert, sobald du wieder Internet hast.';

  @override
  String get allDataDeleted => 'Alle App-Daten gelöscht';

  @override
  String get deleteIncomplete =>
      'Nicht alles konnte gelöscht werden. Lösche die App-Daten in den Android-Einstellungen.';

  @override
  String get details => 'Details';

  @override
  String get namesRestored => 'Namen aus dem Stundenplan wiederhergestellt';

  @override
  String get resetNames => 'Namen zurücksetzen';

  @override
  String get enterName => 'Name eingeben';

  @override
  String get authorization => 'Autorisierung';

  @override
  String get email => 'E-Mail';

  @override
  String get enterEmail => 'Bitte geben Sie eine E-Mail-Adresse ein';

  @override
  String get enterPassword => 'Bitte geben Sie ein Passwort ein';

  @override
  String get authorize => 'Autorisieren';

  @override
  String get loginConsent =>
      'Mit \"Autorisieren\" speichert die App E-Mail und Passwort verschlüsselt auf diesem Gerät und sendet sie an virtueller-stundenplan.org, um dich anzumelden.';

  @override
  String get loginFailed => 'Anmeldung fehlgeschlagen :/';

  @override
  String get noCalendarEntries => 'Keine Kalendereinträge für diesen Tag';

  @override
  String calendarName(String name) {
    return 'Kalender: $name';
  }

  @override
  String get allDay => 'Ganztägig';

  @override
  String get allDayLower => 'ganztägig';

  @override
  String get task => 'Aufgabe';

  @override
  String noAppToOpen(String message) {
    return 'Keine App zum Öffnen gefunden: $message';
  }

  @override
  String fileLoadFailed(String error) {
    return 'Datei konnte nicht geladen werden: $error';
  }

  @override
  String get openInIserv => 'In IServ öffnen';

  @override
  String get taskLoadFailed => 'Aufgabe konnte nicht geladen werden.';

  @override
  String get createdBy => 'Erstellt von';

  @override
  String get start => 'Start';

  @override
  String filesCount(int count) {
    return 'Dateien ($count)';
  }

  @override
  String get noSubmissionInfo => 'Keine Abgabe-Informationen.';

  @override
  String get nothingSubmitted => 'Noch nichts abgegeben.';

  @override
  String get submitInIserv => 'In IServ abgeben';

  @override
  String get relToday => 'heute';

  @override
  String get relTomorrow => 'morgen';

  @override
  String get relYesterday => 'gestern';

  @override
  String relInDays(int days) {
    return 'in $days Tagen';
  }

  @override
  String relDaysAgo(int days) {
    return 'vor $days Tagen';
  }

  @override
  String homeworkLoadFailed(String error) {
    return 'Hausaufgaben konnten nicht geladen werden: $error';
  }

  @override
  String homeworkSaveFailed(String error) {
    return 'Hausaufgabe konnte nicht gespeichert werden: $error';
  }

  @override
  String homeworkDeleteFailed(String error) {
    return 'Hausaufgabe konnte nicht gelöscht werden: $error';
  }

  @override
  String get addHomework => 'Hausaufgabe hinzufügen';

  @override
  String get noHomeworkForPeriod =>
      'Für diese Stunde gibt es noch keine Hausaufgaben.';

  @override
  String get enterHomework => 'Hausaufgabe eintragen';

  @override
  String get editHomework => 'Hausaufgabe bearbeiten';

  @override
  String get pleaseEnterHomework => 'Bitte Hausaufgabe eingeben';

  @override
  String get homeworkRequired => 'Hausaufgabe *';

  @override
  String get titleRequired => 'Titel *';

  @override
  String get welcomeTitle => 'Willkommen bei Better Stundenplan';

  @override
  String get featureTimetableTitle => 'Dein Stundenplan';

  @override
  String get featureTimetableText =>
      'Melde dich mit deiner E-Mail und deinem Passwort von virtueller-stundenplan.org an. Vertretungen werden rot markiert.';

  @override
  String get featureHomeworkTitle => 'Hausaufgaben & Klausuren';

  @override
  String get featureHomeworkText =>
      'Trage Hausaufgaben direkt in einer Stunde ein. Optional kannst du dich bei IServ anmelden – dann siehst du auch deine IServ-Aufgaben und Klausuren.';

  @override
  String get featurePrivacyTitle => 'Deine Daten bleiben bei dir';

  @override
  String get featurePrivacyText =>
      'Zugangsdaten werden verschlüsselt auf diesem Gerät gespeichert und nur zur Anmeldung an die jeweilige Schulseite gesendet. Der Entwickler erhält keine Daten.';

  @override
  String get unofficialNotice =>
      'Inoffizielle App eines Schülerprojekts. Nicht verbunden mit der BBS Papenburg, dem Betreiber von Virtueller Stundenplan oder der IServ GmbH.';

  @override
  String get getStarted => 'Los geht\'s – anmelden';

  @override
  String get lookAround => 'Erst mal umsehen';

  @override
  String get notificationsNotAllowed =>
      'Benachrichtigungen sind nicht freigegeben';

  @override
  String get logoutQuestion => 'Abmelden?';

  @override
  String get logoutTimetableText =>
      'Gespeicherte Zugangsdaten für den Stundenplan werden gelöscht.';

  @override
  String get deleteAllQuestion => 'Alle App-Daten löschen?';

  @override
  String get deleteAllText =>
      'Zugangsdaten, gespeicherte Pläne und Aufgaben, eigene Hausaufgaben mit Fotos und alle Einstellungen werden von diesem Gerät gelöscht. Deine Schulkonten bleiben bestehen.';

  @override
  String get iservLogoutQuestion => 'Von IServ abmelden?';

  @override
  String get iservLogoutText =>
      'Gespeicherte IServ-Aufgaben und vorab geladene Dateien werden vom Gerät gelöscht.';

  @override
  String get iservLoggedOut => 'Von IServ abgemeldet';

  @override
  String get courseGroup => 'Kursgruppe';

  @override
  String get courseGroupHint => 'Zeigt nur die Kurse deiner Gruppe an';

  @override
  String get appearance => 'Darstellung';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Hell';

  @override
  String get themeDark => 'Dunkel';

  @override
  String get language => 'Sprache';

  @override
  String get languageSystem => 'System';

  @override
  String get homeworkReminder => 'Hausaufgabenerinnerung';

  @override
  String get enableReminders => 'Erinnerungen aktivieren';

  @override
  String get calendarEntries => 'Kalendertermine';

  @override
  String get enableCalendarSyncFirst =>
      'Aktiviere zuerst die IServ-Kalendersynchronisierung';

  @override
  String get remind => 'Erinnern';

  @override
  String get sameDay => 'Am selben Tag';

  @override
  String daysBefore(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days Tage vorher',
      one: '1 Tag vorher',
    );
    return '$_temp0';
  }

  @override
  String reminderTime(String time) {
    return 'Uhrzeit $time';
  }

  @override
  String get syncWithIservCalendar => 'Mit IServ-Kalender synchronisieren';

  @override
  String get preloadFiles => 'Aufgaben-Dateien vorab laden';

  @override
  String get preloadFilesHint =>
      'Anhänge laufender Aufgaben automatisch speichern, damit sie auch offline öffnen. Ausschalten löscht die gespeicherten Dateien.';

  @override
  String get iservLogoutButton => 'Von IServ abmelden';

  @override
  String get account => 'Konto';

  @override
  String get timetableLogoutButton => 'Vom Stundenplan abmelden';

  @override
  String get privacyLegal => 'Datenschutz & Rechtliches';

  @override
  String get openSourceLicenses => 'Open-Source-Lizenzen';

  @override
  String get deleteAllData => 'Alle App-Daten löschen';

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String get iservUnreachable => 'IServ nicht erreichbar';

  @override
  String iservUnreachableDetail(String error) {
    return 'IServ nicht erreichbar: $error';
  }

  @override
  String localHomeworkLoadFailed(String error) {
    return 'Lokale Hausaufgaben konnten nicht geladen werden: $error';
  }

  @override
  String get loginFailedCheckCredentials =>
      'Anmeldung fehlgeschlagen – Zugangsdaten prüfen';

  @override
  String loginFailedDetail(String error) {
    return 'Anmeldung fehlgeschlagen: $error';
  }

  @override
  String get deleteTaskQuestion => 'Aufgabe löschen?';

  @override
  String taskWillBeRemoved(String title) {
    return '\"$title\" wird entfernt.';
  }

  @override
  String statusSaveFailed(String error) {
    return 'Status konnte nicht gespeichert werden: $error';
  }

  @override
  String get iservLogin => 'IServ-Anmeldung';

  @override
  String get iservLoginHint =>
      'Mit deinem IServ-Account anmelden, um die Aufgaben zu sehen. Die App speichert Account und Passwort verschlüsselt auf diesem Gerät und sendet sie nur an IServ. Falls eine Bestätigung nötig ist, nutze den Web-Login.';

  @override
  String get iservWebLoginButton => 'Im Browser / mit 2FA anmelden';

  @override
  String get iservWebLoginHint =>
      'Melde dich direkt bei IServ an und bestätige ggf. die 2-Faktor-Anmeldung. Danach übernimmt die App die Sitzung automatisch.';

  @override
  String get iservWebLoginLinuxHint =>
      'Es öffnet sich ein eigenes Browser-Fenster. Bestätige dort die Anmeldung; die App kehrt automatisch zurück.';

  @override
  String get iservWebLoginCheck => 'Anmeldung prüfen';

  @override
  String get iservWebLoginWindowFailed =>
      'Browser-Fenster konnte nicht geöffnet werden.';

  @override
  String get iservAccountLabel => 'IServ-Account der BBS Papenburg';

  @override
  String get iservAccountHelper => 'Der Name vor dem @ reicht.';

  @override
  String get iservDownLocalAvailable =>
      'IServ gerade nicht erreichbar. Lokale Aufgaben bleiben verfügbar.';

  @override
  String get notLoggedInIserv =>
      'Nicht bei IServ angemeldet – IServ-Aufgaben werden erst nach der Anmeldung angezeigt.';

  @override
  String autoLoginFailed(String error) {
    return 'Automatische Anmeldung fehlgeschlagen: $error';
  }

  @override
  String get upcomingEvents => 'Termine (nächste 2 Wochen)';

  @override
  String openTasks(int count) {
    return 'Offene Aufgaben ($count)';
  }

  @override
  String get noOpenTasks => 'Keine offenen Aufgaben';

  @override
  String pastTasks(int count) {
    return 'Vergangene Aufgaben ($count)';
  }

  @override
  String get lastRequests => 'Letzte Requests:';

  @override
  String get requestLogCopied => 'Request-Log kopiert';

  @override
  String get copyLog => 'Log kopieren';

  @override
  String dueWithDate(String date) {
    return 'Abgabe: $date';
  }

  @override
  String get reopen => 'Wieder öffnen';

  @override
  String get markDone => 'Als erledigt markieren';

  @override
  String get noDueDate => 'Ohne Termin';

  @override
  String get demoIservBrowser =>
      'Demo-Modus: Hier würde sich IServ im Browser öffnen, zum Beispiel um Dateien abzugeben.';

  @override
  String get teacherPhotoHint =>
      'Das Foto steht auf der Website der Schule. Der Name ist dort farbig markiert.';

  @override
  String get viewPhoto => 'Foto ansehen';

  @override
  String get examTomorrow => 'Klausur morgen';

  @override
  String get reminderChannelName => 'Hausaufgaben- und Kalender-Erinnerungen';

  @override
  String get reminderChannelDescription =>
      'Erinnerungen an Hausaufgaben und Kalendereinträge';

  @override
  String get credentialsStoredEncrypted =>
      'Deine Zugangsdaten werden verschlüsselt auf deinem Gerät gespeichert.';

  @override
  String get dueLabel => 'Abgabe';

  @override
  String get submission => 'Abgabe';

  @override
  String get timetableOnly => 'Nur Stundenplan';

  @override
  String freeUntilP0LessonsStart(Object p0, Object p1) {
    return 'Frei bis $p0 · Unterricht ab der $p1. Stunde';
  }

  @override
  String periodsP0P1(Object p0, Object p1) {
    return '$p0.+$p1. Stunde';
  }

  @override
  String periodP0(Object p0) {
    return '$p0. Stunde';
  }

  @override
  String p0InsteadOfP1(Object p0, Object p1) {
    return '$p0 statt $p1';
  }

  @override
  String roomChangeP0(Object p0) {
    return 'Raumänderung: $p0';
  }

  @override
  String get signInWithIserv => 'Mit IServ anmelden';

  @override
  String get setupTimetableTitle => 'Stundenplan verbinden';

  @override
  String get setupTimetableHint =>
      'Melde dich mit deiner E-Mail und deinem Passwort von virtueller-stundenplan.org an.';

  @override
  String get setupIservOptional => 'Anmelden';

  @override
  String get setupIservOptionalHint =>
      'Damit siehst du auch Aufgaben, Klausuren und die Mensa. Du kannst dich auch später in den Einstellungen anmelden.';

  @override
  String get setupWithoutIserv => 'Ohne IServ weiter';

  @override
  String timeP0(Object p0) {
    return 'Uhrzeit $p0';
  }

  @override
  String get unlocksTasksExamsAndThe =>
      'Schaltet Aufgaben, Klausuren und Mensa frei.';

  @override
  String versionP0(Object p0) {
    return 'Version $p0';
  }

  @override
  String get signInFailedCheckYour =>
      'Anmeldung fehlgeschlagen. Zugangsdaten prüfen.';

  @override
  String signInFailedP0(Object p0) {
    return 'Anmeldung fehlgeschlagen: $p0';
  }

  @override
  String get signingInToTheTimetable =>
      'Die Anmeldung beim Stundenplan hat nicht geklappt.';

  @override
  String get withIservYouAlsoSee =>
      'Mit IServ siehst du auch Aufgaben, Klausuren und die Mensa. Die Zugangsdaten bleiben verschlüsselt auf dem Gerät.';

  @override
  String iservUnreachableP0(Object p0) {
    return 'IServ nicht erreichbar: $p0';
  }

  @override
  String couldNotLoadLocalHomework(Object p0) {
    return 'Lokale Hausaufgaben konnten nicht geladen werden: $p0';
  }

  @override
  String couldNotSaveStatusP0(Object p0) {
    return 'Status konnte nicht gespeichert werden: $p0';
  }

  @override
  String automaticSignInFailedP0(Object p0) {
    return 'Automatische Anmeldung fehlgeschlagen: $p0';
  }

  @override
  String get examsNext2Weeks => 'Klausuren (nächste 2 Wochen)';

  @override
  String examsNext2WeeksP0(Object p0) {
    return 'Klausuren (nächste 2 Wochen: $p0)';
  }

  @override
  String get noExamsInTheNext => 'Keine Klausuren in den nächsten 2 Wochen';

  @override
  String get otherEvents => 'Weitere Termine';

  @override
  String openTasksP0(Object p0) {
    return 'Offene Aufgaben ($p0)';
  }

  @override
  String get holidays => 'Ferien & Feiertage';

  @override
  String pastTasksP0(Object p0) {
    return 'Vergangene Aufgaben ($p0)';
  }

  @override
  String inP0Days(Object p0) {
    return 'in $p0 Tagen';
  }

  @override
  String dueP0(Object p0) {
    return 'Abgabe: $p0';
  }

  @override
  String couldNotOpenPhotosP0(Object p0) {
    return 'Fotos konnten nicht geöffnet werden: $p0';
  }

  @override
  String couldNotSavePhotosP0(Object p0) {
    return 'Fotos konnten nicht gespeichert werden: $p0';
  }

  @override
  String errorP0(Object p0) {
    return 'Fehler: $p0';
  }

  @override
  String get onlyTheTimetableWithoutTasks =>
      'Nur der Stundenplan, ohne Aufgaben und Mensa.';

  @override
  String p0(Object p0) {
    return '$p0 Uhr';
  }

  @override
  String p0ToP1(Object p0, Object p1) {
    return '$p0 bis $p1';
  }

  @override
  String couldNotOpenPicturesP0(Object p0) {
    return 'Bilder konnten nicht geöffnet werden: $p0';
  }

  @override
  String get takePhoto => 'Foto aufnehmen';

  @override
  String get fromGallery => 'Aus der Galerie';

  @override
  String get removePicture => 'Bild entfernen?';

  @override
  String get thePictureWillBeDeleted =>
      'Das Bild wird von diesem Gerät gelöscht.';

  @override
  String get remove => 'Entfernen';

  @override
  String get event => 'Termin';

  @override
  String get edit => 'Bearbeiten';

  @override
  String get editedByYouOnlyOn => 'Von dir bearbeitet, nur auf diesem Gerät';

  @override
  String get iservVersion => 'IServ-Fassung';

  @override
  String get youClearedTheDescription => 'Du hast die Beschreibung geleert.';

  @override
  String get thereIsNoDescriptionIn =>
      'In IServ ist keine Beschreibung eingetragen.';

  @override
  String get yourPictures => 'Eigene Bilder';

  @override
  String get opening => 'Wird geöffnet …';

  @override
  String get add => 'Hinzufügen';

  @override
  String get forExampleAPhotoOf =>
      'Zum Beispiel ein Foto vom Tafelbild oder Lernzettel. Die Bilder bleiben nur auf diesem Gerät.';

  @override
  String get groups => 'Gruppen';

  @override
  String get category => 'Kategorie';

  @override
  String get setBy => 'Gestellt von';

  @override
  String get startDate => 'Starttermin';

  @override
  String get dueDate => 'Abgabetermin';

  @override
  String get taskStatus => 'Aufgabenstatus';

  @override
  String get removePicture2 => 'Bild entfernen';

  @override
  String get editDescription => 'Beschreibung bearbeiten';

  @override
  String get whatWillBeCoveredWhat =>
      'Was kommt dran? Was musst du mitbringen?';

  @override
  String get tipLinesStartingWithOr =>
      'Tipp: Zeilen mit \"• \" oder \"- \" am Anfang werden zu Aufzählungspunkten. Die Änderung bleibt nur auf diesem Gerät, IServ ändert sich nicht.';

  @override
  String get week => 'Woche';

  @override
  String get cafeteria => 'Mensa';

  @override
  String couldNotLoadHomeworkP0(Object p0) {
    return 'Hausaufgaben konnten nicht geladen werden: $p0';
  }

  @override
  String couldNotSaveHomeworkP0(Object p0) {
    return 'Hausaufgabe konnte nicht gespeichert werden: $p0';
  }

  @override
  String couldNotDeleteHomeworkP0(Object p0) {
    return 'Hausaufgabe konnte nicht gelöscht werden: $p0';
  }

  @override
  String get noSubject => 'Ohne Fach';

  @override
  String get theCafeteriaCouldNotBe =>
      'Die Mensa konnte nicht geladen werden. Prüfe deine Internetverbindung.';

  @override
  String get bookNowBinding => 'Jetzt verbindlich buchen?';

  @override
  String get book => 'Buchen';

  @override
  String get reallyCancelTheOrder => 'Bestellung wirklich stornieren?';

  @override
  String get cancelOrder => 'Stornieren';

  @override
  String get legend => 'Legende';

  @override
  String get allergens => 'Allergene';

  @override
  String get additives => 'Zusatzstoffe';

  @override
  String get youNeedYourIservSign =>
      'Für die Mensa brauchst du deine IServ-Anmeldung.';

  @override
  String get loadingMenu => 'Speiseplan wird geladen …';

  @override
  String get noData => 'Keine Daten.';

  @override
  String offlineAsOfP0(Object p0) {
    return 'Offline – Stand $p0';
  }

  @override
  String get iservSignInMissingShowing =>
      'IServ-Anmeldung fehlt – zeige den letzten Stand.';

  @override
  String get yourOrder => 'Deine Bestellung';

  @override
  String get yourOrders => 'Deine Bestellungen';

  @override
  String get thereIsNoMenuAt => 'Zurzeit gibt es keinen Speiseplan.';

  @override
  String get noQrCodeAvailable => 'Kein QR-Code verfügbar.';

  @override
  String get vegetarian => 'Vegetarisch';

  @override
  String get ordered => 'Bestellt';

  @override
  String get signingInToIserv => 'Anmeldung bei IServ…';

  @override
  String get signingInOnLinuxNeeds =>
      'Für die Anmeldung unter Linux wird WebKitGTK benötigt (Paket libwebkit2gtk-4.1-0).';

  @override
  String get signingInTookTooLong =>
      'Die Anmeldung hat zu lange gedauert. Prüfe deine Internetverbindung und versuche es noch einmal.';

  @override
  String get signingInGotStuck => 'Die Anmeldung ist hängen geblieben.';

  @override
  String get timetable2 => 'Stundenplan…';

  @override
  String get consent => 'Freigabe…';

  @override
  String get theTimetableDidNotAccept =>
      'Der Stundenplan hat die Anmeldung nicht angenommen.';

  @override
  String get iservRejectedTheUsernameOr =>
      'IServ hat Benutzername oder Passwort abgelehnt.';

  @override
  String get checkingCode => 'Code wird geprüft…';

  @override
  String get signInOnceWithYour =>
      'Melde dich einmal mit deinem IServ-Konto an. Die App meldet dich damit automatisch beim Stundenplan, bei IServ und in der Mensa an.';

  @override
  String get iservUsername => 'IServ-Benutzername';

  @override
  String get signingInDidNotWork => 'Die Anmeldung hat nicht geklappt.';

  @override
  String get verificationCode => 'Bestätigungscode';

  @override
  String get theCodeDidNotMatch =>
      'Der Code hat nicht gepasst. Gib den aktuellen Code aus deiner Authenticator-App ein.';

  @override
  String get iservAsksForTheCode =>
      'IServ fragt nach dem Code aus deiner Authenticator-App.';

  @override
  String get code => 'Code';

  @override
  String get next => 'Weiter';

  @override
  String get signInFailedAreYour =>
      'Anmeldung fehlgeschlagen. Stimmen E-Mail und Passwort?';

  @override
  String get all => 'Alle';

  @override
  String get notificationsAreNotAllowedYou =>
      'Benachrichtigungen sind nicht freigegeben. Du kannst sie später in den Einstellungen einschalten.';

  @override
  String get back => 'Zurück';

  @override
  String stepP0OfP1(Object p0, Object p1) {
    return 'Schritt $p0 von $p1';
  }

  @override
  String get letSGo => 'Los geht\'s';

  @override
  String get toTheTimetable => 'Zum Stundenplan';

  @override
  String get skip => 'Überspringen';

  @override
  String get yourTimetableWithSubstitutionsHomework =>
      'Dein Stundenplan mit Vertretungen, Hausaufgaben und Klausuren an einem Ort. Die Einrichtung dauert eine Minute.';

  @override
  String get youSeeSubstitutionsAndCancellations =>
      'Vertretungen und Ausfälle siehst du sofort, rot markiert.';

  @override
  String get youAddHomeworkRightIn =>
      'Hausaufgaben trägst du direkt in der Stunde ein. Mit IServ kommen Aufgaben und Klausuren dazu.';

  @override
  String get loginDetailsStayEncryptedOn =>
      'Zugangsdaten bleiben verschlüsselt auf diesem Gerät. Der Entwickler erhält keine Daten.';

  @override
  String get signedIn => 'Angemeldet';

  @override
  String get yourTimetableIsConnected => 'Dein Stundenplan ist verbunden.';

  @override
  String get signInWithYourEmail =>
      'Melde dich mit deiner E-Mail und deinem Passwort von virtueller-stundenplan.org an. Aufgaben, Klausuren und Mensa sind dann aus.';

  @override
  String get pleaseEnterYourEmailAddress =>
      'Bitte gib deine E-Mail-Adresse ein';

  @override
  String get studentCode => 'Passwort';

  @override
  String get pleaseEnterYourStudentCode => 'Bitte gib dein Passwort ein';

  @override
  String get whenYouTapSignIn =>
      'Mit \"Anmelden\" speichert die App E-Mail und Passwort verschlüsselt auf diesem Gerät und sendet sie an virtueller-stundenplan.org, um dich anzumelden.';

  @override
  String get examsInYourTimetable => 'IServ Kalender & Aufgaben';

  @override
  String get theAppCanShowEvents =>
      'Die App kann deinen IServ-Kalender und deine Aufgaben synchronisieren und direkt im Plan anzeigen.';

  @override
  String get syncWithIservCalendar2 =>
      'IServ-Kalender & Aufgaben synchronisieren';

  @override
  String get yourCourseGroup => 'Deine Kursgruppe';

  @override
  String get isYourClassSplitInto =>
      'Ist deine Klasse in Gruppe A und B geteilt? Dann zeigt die App nur die Stunden deiner Gruppe.';

  @override
  String groupP0(Object p0) {
    return 'Gruppe $p0';
  }

  @override
  String get allShowsAllLessonsIncluding =>
      '\"Alle\" zeigt alle Stunden, auch die der anderen Gruppe.';

  @override
  String get reminders => 'Erinnerungen';

  @override
  String get theAppRemindsYouThe =>
      'Die App erinnert dich am Vortag an Hausaufgaben und Termine. Dafür braucht sie die Erlaubnis für Benachrichtigungen.';

  @override
  String get turnOnReminders => 'Erinnerungen einschalten';

  @override
  String get time => 'Uhrzeit';

  @override
  String get homeScreenWidget => 'Widget auf dem Startbildschirm';

  @override
  String get theWidgetShowsYourNext =>
      'Das Widget zeigt deine nächsten Stunden, ohne dass du die App öffnest.';

  @override
  String get addWidget => 'Widget hinzufügen';

  @override
  String get touchAndHoldAnEmpty =>
      'Halte eine freie Stelle auf dem Startbildschirm gedrückt, tippe auf \"Widgets\" und wähle Better Stundenplan.';

  @override
  String get done => 'Fertig!';

  @override
  String get everythingCanBeChangedLater =>
      'Alles lässt sich später in den Einstellungen ändern.';

  @override
  String get couldNotOpenTheBrowser => 'Browser konnte nicht geöffnet werden';

  @override
  String get signInOnceWithYour2 =>
      'Melde dich einmal mit deinem IServ-Account an. Damit sind Stundenplan, Aufgaben, Klausuren und Mensa verbunden. Account und Passwort bleiben verschlüsselt auf dem Gerät und gehen nur an IServ und den Stundenplan.';

  @override
  String groupNameSingle(String group) {
    return 'die Gruppe $group';
  }

  @override
  String groupNamesMany(String groups, String last) {
    return 'die Gruppen $groups und $last';
  }

  @override
  String groupsInTimetable(String names) {
    return 'In deinem Stundenplan gibt es $names. Welche ist deine? Dann zeigt die App nur deine Stunden.';
  }

  @override
  String untilDate(String date) {
    return 'bis $date';
  }
}
