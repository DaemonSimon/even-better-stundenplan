import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In de, this message translates to:
  /// **'Better Stundenplan'**
  String get appTitle;

  /// No description provided for @timetable.
  ///
  /// In de, this message translates to:
  /// **'Stundenplan'**
  String get timetable;

  /// No description provided for @tasks.
  ///
  /// In de, this message translates to:
  /// **'Aufgaben'**
  String get tasks;

  /// No description provided for @homework.
  ///
  /// In de, this message translates to:
  /// **'Hausaufgaben'**
  String get homework;

  /// No description provided for @homeworkSingular.
  ///
  /// In de, this message translates to:
  /// **'Hausaufgabe'**
  String get homeworkSingular;

  /// No description provided for @calendar.
  ///
  /// In de, this message translates to:
  /// **'Kalender'**
  String get calendar;

  /// No description provided for @settings.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen'**
  String get settings;

  /// No description provided for @cancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get delete;

  /// No description provided for @close.
  ///
  /// In de, this message translates to:
  /// **'Schließen'**
  String get close;

  /// No description provided for @copy.
  ///
  /// In de, this message translates to:
  /// **'Kopieren'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In de, this message translates to:
  /// **'Kopiert'**
  String get copied;

  /// No description provided for @rename.
  ///
  /// In de, this message translates to:
  /// **'Umbenennen'**
  String get rename;

  /// No description provided for @retry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get retry;

  /// No description provided for @signIn.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get signIn;

  /// No description provided for @logout.
  ///
  /// In de, this message translates to:
  /// **'Abmelden'**
  String get logout;

  /// No description provided for @today.
  ///
  /// In de, this message translates to:
  /// **'Heute'**
  String get today;

  /// No description provided for @description.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung'**
  String get description;

  /// No description provided for @privacyPolicy.
  ///
  /// In de, this message translates to:
  /// **'Datenschutzerklärung'**
  String get privacyPolicy;

  /// No description provided for @password.
  ///
  /// In de, this message translates to:
  /// **'Passwort'**
  String get password;

  /// No description provided for @subject.
  ///
  /// In de, this message translates to:
  /// **'Fach'**
  String get subject;

  /// No description provided for @teacher.
  ///
  /// In de, this message translates to:
  /// **'Lehrkraft'**
  String get teacher;

  /// No description provided for @room.
  ///
  /// In de, this message translates to:
  /// **'Raum'**
  String get room;

  /// No description provided for @building.
  ///
  /// In de, this message translates to:
  /// **'Gebäude'**
  String get building;

  /// No description provided for @floor.
  ///
  /// In de, this message translates to:
  /// **'Etage'**
  String get floor;

  /// No description provided for @exam.
  ///
  /// In de, this message translates to:
  /// **'Klausur'**
  String get exam;

  /// No description provided for @errorWithDetails.
  ///
  /// In de, this message translates to:
  /// **'Fehler: {details}'**
  String errorWithDetails(String details);

  /// No description provided for @linkOpenFailed.
  ///
  /// In de, this message translates to:
  /// **'Link konnte nicht geöffnet werden'**
  String get linkOpenFailed;

  /// No description provided for @browserOpenFailed.
  ///
  /// In de, this message translates to:
  /// **'Browser konnte nicht geöffnet werden.'**
  String get browserOpenFailed;

  /// No description provided for @photosOpenFailed.
  ///
  /// In de, this message translates to:
  /// **'Fotos konnten nicht geöffnet werden: {error}'**
  String photosOpenFailed(String error);

  /// No description provided for @photosSaveFailed.
  ///
  /// In de, this message translates to:
  /// **'Fotos konnten nicht gespeichert werden: {error}'**
  String photosSaveFailed(String error);

  /// No description provided for @openingPhotos.
  ///
  /// In de, this message translates to:
  /// **'Fotos werden geöffnet'**
  String get openingPhotos;

  /// No description provided for @addPhotos.
  ///
  /// In de, this message translates to:
  /// **'Fotos hinzufügen'**
  String get addPhotos;

  /// No description provided for @addImages.
  ///
  /// In de, this message translates to:
  /// **'Bilder hinzufügen'**
  String get addImages;

  /// No description provided for @periodSingle.
  ///
  /// In de, this message translates to:
  /// **'{period}. Stunde'**
  String periodSingle(String period);

  /// No description provided for @periodDouble.
  ///
  /// In de, this message translates to:
  /// **'{first}.+{last}. Stunde'**
  String periodDouble(String first, String last);

  /// No description provided for @periodShort.
  ///
  /// In de, this message translates to:
  /// **'{periods}. Std'**
  String periodShort(String periods);

  /// No description provided for @periodOnDate.
  ///
  /// In de, this message translates to:
  /// **'{period}. Stunde - {date}'**
  String periodOnDate(String period, String date);

  /// No description provided for @subjectPeriodTitle.
  ///
  /// In de, this message translates to:
  /// **'{subject} · {periods}. Stunde'**
  String subjectPeriodTitle(String subject, String periods);

  /// No description provided for @startsIn.
  ///
  /// In de, this message translates to:
  /// **'Beginnt in {minutes}m'**
  String startsIn(int minutes);

  /// No description provided for @freePeriod.
  ///
  /// In de, this message translates to:
  /// **'Freie Stunde'**
  String get freePeriod;

  /// No description provided for @lunchBreak.
  ///
  /// In de, this message translates to:
  /// **'Mittagspause 13:15 – 13:45'**
  String get lunchBreak;

  /// No description provided for @nameSubjectPlaceholder.
  ///
  /// In de, this message translates to:
  /// **'✎ Benennen'**
  String get nameSubjectPlaceholder;

  /// No description provided for @noSubjectName.
  ///
  /// In de, this message translates to:
  /// **'Ohne Fachnamen ✎'**
  String get noSubjectName;

  /// No description provided for @substituteFor.
  ///
  /// In de, this message translates to:
  /// **'{substitute} statt {teacher}'**
  String substituteFor(String substitute, String teacher);

  /// No description provided for @roomChange.
  ///
  /// In de, this message translates to:
  /// **'Raumänderung: {note}'**
  String roomChange(String note);

  /// No description provided for @roomBlocked.
  ///
  /// In de, this message translates to:
  /// **'{room} gesperrt'**
  String roomBlocked(String room);

  /// No description provided for @roomBlockedReason.
  ///
  /// In de, this message translates to:
  /// **'{room} gesperrt: {reason}'**
  String roomBlockedReason(String room, String reason);

  /// No description provided for @noLessonsToday.
  ///
  /// In de, this message translates to:
  /// **'Kein Unterricht an diesem Tag'**
  String get noLessonsToday;

  /// No description provided for @noLessonsThisWeek.
  ///
  /// In de, this message translates to:
  /// **'Kein Unterricht in dieser Woche'**
  String get noLessonsThisWeek;

  /// No description provided for @homeworkPresent.
  ///
  /// In de, this message translates to:
  /// **'Hausaufgaben vorhanden'**
  String get homeworkPresent;

  /// No description provided for @showCalendarEntries.
  ///
  /// In de, this message translates to:
  /// **'Kalendereinträge anzeigen'**
  String get showCalendarEntries;

  /// No description provided for @nextWeek.
  ///
  /// In de, this message translates to:
  /// **'Nächste Woche'**
  String get nextWeek;

  /// No description provided for @previousWeek.
  ///
  /// In de, this message translates to:
  /// **'Vorherige Woche'**
  String get previousWeek;

  /// No description provided for @noDataFound.
  ///
  /// In de, this message translates to:
  /// **'Keine Daten gefunden'**
  String get noDataFound;

  /// No description provided for @sessionExpired.
  ///
  /// In de, this message translates to:
  /// **'Sitzung abgelaufen – bitte neu anmelden.'**
  String get sessionExpired;

  /// No description provided for @networkError.
  ///
  /// In de, this message translates to:
  /// **'Netzwerkfehler – bitte erneut versuchen.'**
  String get networkError;

  /// No description provided for @dayView.
  ///
  /// In de, this message translates to:
  /// **'Tagesansicht'**
  String get dayView;

  /// No description provided for @refreshIservCalendar.
  ///
  /// In de, this message translates to:
  /// **'IServ-Kalender aktualisieren'**
  String get refreshIservCalendar;

  /// No description provided for @calendarSyncFailed.
  ///
  /// In de, this message translates to:
  /// **'Kalender-Sync fehlgeschlagen. Gespeicherte Termine bleiben sichtbar.'**
  String get calendarSyncFailed;

  /// No description provided for @loginBanner.
  ///
  /// In de, this message translates to:
  /// **'Für den Stundenplan anmelden. Hausaufgaben kannst du auch ohne Anmeldung lokal eintragen.'**
  String get loginBanner;

  /// No description provided for @offlineBanner.
  ///
  /// In de, this message translates to:
  /// **'Offline – gespeicherter Stand. Wird automatisch aktualisiert, sobald du wieder Internet hast.'**
  String get offlineBanner;

  /// No description provided for @allDataDeleted.
  ///
  /// In de, this message translates to:
  /// **'Alle App-Daten gelöscht'**
  String get allDataDeleted;

  /// No description provided for @deleteIncomplete.
  ///
  /// In de, this message translates to:
  /// **'Nicht alles konnte gelöscht werden. Lösche die App-Daten in den Android-Einstellungen.'**
  String get deleteIncomplete;

  /// No description provided for @details.
  ///
  /// In de, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @namesRestored.
  ///
  /// In de, this message translates to:
  /// **'Namen aus dem Stundenplan wiederhergestellt'**
  String get namesRestored;

  /// No description provided for @resetNames.
  ///
  /// In de, this message translates to:
  /// **'Namen zurücksetzen'**
  String get resetNames;

  /// No description provided for @enterName.
  ///
  /// In de, this message translates to:
  /// **'Name eingeben'**
  String get enterName;

  /// No description provided for @authorization.
  ///
  /// In de, this message translates to:
  /// **'Autorisierung'**
  String get authorization;

  /// No description provided for @email.
  ///
  /// In de, this message translates to:
  /// **'E-Mail'**
  String get email;

  /// No description provided for @enterEmail.
  ///
  /// In de, this message translates to:
  /// **'Bitte geben Sie eine E-Mail-Adresse ein'**
  String get enterEmail;

  /// No description provided for @enterPassword.
  ///
  /// In de, this message translates to:
  /// **'Bitte geben Sie ein Passwort ein'**
  String get enterPassword;

  /// No description provided for @authorize.
  ///
  /// In de, this message translates to:
  /// **'Autorisieren'**
  String get authorize;

  /// No description provided for @loginConsent.
  ///
  /// In de, this message translates to:
  /// **'Mit \"Autorisieren\" speichert die App E-Mail und Passwort verschlüsselt auf diesem Gerät und sendet sie an virtueller-stundenplan.org, um dich anzumelden.'**
  String get loginConsent;

  /// No description provided for @loginFailed.
  ///
  /// In de, this message translates to:
  /// **'Anmeldung fehlgeschlagen :/'**
  String get loginFailed;

  /// No description provided for @noCalendarEntries.
  ///
  /// In de, this message translates to:
  /// **'Keine Kalendereinträge für diesen Tag'**
  String get noCalendarEntries;

  /// No description provided for @calendarName.
  ///
  /// In de, this message translates to:
  /// **'Kalender: {name}'**
  String calendarName(String name);

  /// No description provided for @allDay.
  ///
  /// In de, this message translates to:
  /// **'Ganztägig'**
  String get allDay;

  /// No description provided for @allDayLower.
  ///
  /// In de, this message translates to:
  /// **'ganztägig'**
  String get allDayLower;

  /// No description provided for @task.
  ///
  /// In de, this message translates to:
  /// **'Aufgabe'**
  String get task;

  /// No description provided for @noAppToOpen.
  ///
  /// In de, this message translates to:
  /// **'Keine App zum Öffnen gefunden: {message}'**
  String noAppToOpen(String message);

  /// No description provided for @fileLoadFailed.
  ///
  /// In de, this message translates to:
  /// **'Datei konnte nicht geladen werden: {error}'**
  String fileLoadFailed(String error);

  /// No description provided for @openInIserv.
  ///
  /// In de, this message translates to:
  /// **'In IServ öffnen'**
  String get openInIserv;

  /// No description provided for @taskLoadFailed.
  ///
  /// In de, this message translates to:
  /// **'Aufgabe konnte nicht geladen werden.'**
  String get taskLoadFailed;

  /// No description provided for @createdBy.
  ///
  /// In de, this message translates to:
  /// **'Erstellt von'**
  String get createdBy;

  /// No description provided for @start.
  ///
  /// In de, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @filesCount.
  ///
  /// In de, this message translates to:
  /// **'Dateien ({count})'**
  String filesCount(int count);

  /// No description provided for @noSubmissionInfo.
  ///
  /// In de, this message translates to:
  /// **'Keine Abgabe-Informationen.'**
  String get noSubmissionInfo;

  /// No description provided for @nothingSubmitted.
  ///
  /// In de, this message translates to:
  /// **'Noch nichts abgegeben.'**
  String get nothingSubmitted;

  /// No description provided for @submitInIserv.
  ///
  /// In de, this message translates to:
  /// **'In IServ abgeben'**
  String get submitInIserv;

  /// No description provided for @relToday.
  ///
  /// In de, this message translates to:
  /// **'heute'**
  String get relToday;

  /// No description provided for @relTomorrow.
  ///
  /// In de, this message translates to:
  /// **'morgen'**
  String get relTomorrow;

  /// No description provided for @relYesterday.
  ///
  /// In de, this message translates to:
  /// **'gestern'**
  String get relYesterday;

  /// No description provided for @relInDays.
  ///
  /// In de, this message translates to:
  /// **'in {days} Tagen'**
  String relInDays(int days);

  /// No description provided for @relDaysAgo.
  ///
  /// In de, this message translates to:
  /// **'vor {days} Tagen'**
  String relDaysAgo(int days);

  /// No description provided for @homeworkLoadFailed.
  ///
  /// In de, this message translates to:
  /// **'Hausaufgaben konnten nicht geladen werden: {error}'**
  String homeworkLoadFailed(String error);

  /// No description provided for @homeworkSaveFailed.
  ///
  /// In de, this message translates to:
  /// **'Hausaufgabe konnte nicht gespeichert werden: {error}'**
  String homeworkSaveFailed(String error);

  /// No description provided for @homeworkDeleteFailed.
  ///
  /// In de, this message translates to:
  /// **'Hausaufgabe konnte nicht gelöscht werden: {error}'**
  String homeworkDeleteFailed(String error);

  /// No description provided for @addHomework.
  ///
  /// In de, this message translates to:
  /// **'Hausaufgabe hinzufügen'**
  String get addHomework;

  /// No description provided for @noHomeworkForPeriod.
  ///
  /// In de, this message translates to:
  /// **'Für diese Stunde gibt es noch keine Hausaufgaben.'**
  String get noHomeworkForPeriod;

  /// No description provided for @enterHomework.
  ///
  /// In de, this message translates to:
  /// **'Hausaufgabe eintragen'**
  String get enterHomework;

  /// No description provided for @editHomework.
  ///
  /// In de, this message translates to:
  /// **'Hausaufgabe bearbeiten'**
  String get editHomework;

  /// No description provided for @pleaseEnterHomework.
  ///
  /// In de, this message translates to:
  /// **'Bitte Hausaufgabe eingeben'**
  String get pleaseEnterHomework;

  /// No description provided for @homeworkRequired.
  ///
  /// In de, this message translates to:
  /// **'Hausaufgabe *'**
  String get homeworkRequired;

  /// No description provided for @titleRequired.
  ///
  /// In de, this message translates to:
  /// **'Titel *'**
  String get titleRequired;

  /// No description provided for @welcomeTitle.
  ///
  /// In de, this message translates to:
  /// **'Willkommen bei Better Stundenplan'**
  String get welcomeTitle;

  /// No description provided for @featureTimetableTitle.
  ///
  /// In de, this message translates to:
  /// **'Dein Stundenplan'**
  String get featureTimetableTitle;

  /// No description provided for @featureTimetableText.
  ///
  /// In de, this message translates to:
  /// **'Melde dich mit deiner E-Mail und deinem Passwort von virtueller-stundenplan.org an. Vertretungen werden rot markiert.'**
  String get featureTimetableText;

  /// No description provided for @featureHomeworkTitle.
  ///
  /// In de, this message translates to:
  /// **'Hausaufgaben & Klausuren'**
  String get featureHomeworkTitle;

  /// No description provided for @featureHomeworkText.
  ///
  /// In de, this message translates to:
  /// **'Trage Hausaufgaben direkt in einer Stunde ein. Optional kannst du dich bei IServ anmelden – dann siehst du auch deine IServ-Aufgaben und Klausuren.'**
  String get featureHomeworkText;

  /// No description provided for @featurePrivacyTitle.
  ///
  /// In de, this message translates to:
  /// **'Deine Daten bleiben bei dir'**
  String get featurePrivacyTitle;

  /// No description provided for @featurePrivacyText.
  ///
  /// In de, this message translates to:
  /// **'Zugangsdaten werden verschlüsselt auf diesem Gerät gespeichert und nur zur Anmeldung an die jeweilige Schulseite gesendet. Der Entwickler erhält keine Daten.'**
  String get featurePrivacyText;

  /// No description provided for @unofficialNotice.
  ///
  /// In de, this message translates to:
  /// **'Inoffizielle App eines Schülerprojekts. Nicht verbunden mit der BBS Papenburg, dem Betreiber von Virtueller Stundenplan oder der IServ GmbH.'**
  String get unofficialNotice;

  /// No description provided for @getStarted.
  ///
  /// In de, this message translates to:
  /// **'Los geht\'s – anmelden'**
  String get getStarted;

  /// No description provided for @lookAround.
  ///
  /// In de, this message translates to:
  /// **'Erst mal umsehen'**
  String get lookAround;

  /// No description provided for @notificationsNotAllowed.
  ///
  /// In de, this message translates to:
  /// **'Benachrichtigungen sind nicht freigegeben'**
  String get notificationsNotAllowed;

  /// No description provided for @logoutQuestion.
  ///
  /// In de, this message translates to:
  /// **'Abmelden?'**
  String get logoutQuestion;

  /// No description provided for @logoutTimetableText.
  ///
  /// In de, this message translates to:
  /// **'Gespeicherte Zugangsdaten für den Stundenplan werden gelöscht.'**
  String get logoutTimetableText;

  /// No description provided for @deleteAllQuestion.
  ///
  /// In de, this message translates to:
  /// **'Alle App-Daten löschen?'**
  String get deleteAllQuestion;

  /// No description provided for @deleteAllText.
  ///
  /// In de, this message translates to:
  /// **'Zugangsdaten, gespeicherte Pläne und Aufgaben, eigene Hausaufgaben mit Fotos und alle Einstellungen werden von diesem Gerät gelöscht. Deine Schulkonten bleiben bestehen.'**
  String get deleteAllText;

  /// No description provided for @iservLogoutQuestion.
  ///
  /// In de, this message translates to:
  /// **'Von IServ abmelden?'**
  String get iservLogoutQuestion;

  /// No description provided for @iservLogoutText.
  ///
  /// In de, this message translates to:
  /// **'Gespeicherte IServ-Aufgaben und vorab geladene Dateien werden vom Gerät gelöscht.'**
  String get iservLogoutText;

  /// No description provided for @iservLoggedOut.
  ///
  /// In de, this message translates to:
  /// **'Von IServ abgemeldet'**
  String get iservLoggedOut;

  /// No description provided for @courseGroup.
  ///
  /// In de, this message translates to:
  /// **'Kursgruppe'**
  String get courseGroup;

  /// No description provided for @courseGroupHint.
  ///
  /// In de, this message translates to:
  /// **'Zeigt nur die Kurse deiner Gruppe an'**
  String get courseGroupHint;

  /// No description provided for @appearance.
  ///
  /// In de, this message translates to:
  /// **'Darstellung'**
  String get appearance;

  /// No description provided for @themeSystem.
  ///
  /// In de, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In de, this message translates to:
  /// **'Hell'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In de, this message translates to:
  /// **'Dunkel'**
  String get themeDark;

  /// No description provided for @language.
  ///
  /// In de, this message translates to:
  /// **'Sprache'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In de, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// No description provided for @homeworkReminder.
  ///
  /// In de, this message translates to:
  /// **'Hausaufgabenerinnerung'**
  String get homeworkReminder;

  /// No description provided for @enableReminders.
  ///
  /// In de, this message translates to:
  /// **'Erinnerungen aktivieren'**
  String get enableReminders;

  /// No description provided for @calendarEntries.
  ///
  /// In de, this message translates to:
  /// **'Kalendertermine'**
  String get calendarEntries;

  /// No description provided for @enableCalendarSyncFirst.
  ///
  /// In de, this message translates to:
  /// **'Aktiviere zuerst die IServ-Kalendersynchronisierung'**
  String get enableCalendarSyncFirst;

  /// No description provided for @remind.
  ///
  /// In de, this message translates to:
  /// **'Erinnern'**
  String get remind;

  /// No description provided for @sameDay.
  ///
  /// In de, this message translates to:
  /// **'Am selben Tag'**
  String get sameDay;

  /// No description provided for @daysBefore.
  ///
  /// In de, this message translates to:
  /// **'{days, plural, =1{1 Tag vorher} other{{days} Tage vorher}}'**
  String daysBefore(int days);

  /// No description provided for @reminderTime.
  ///
  /// In de, this message translates to:
  /// **'Uhrzeit {time}'**
  String reminderTime(String time);

  /// No description provided for @syncWithIservCalendar.
  ///
  /// In de, this message translates to:
  /// **'Mit IServ-Kalender synchronisieren'**
  String get syncWithIservCalendar;

  /// No description provided for @preloadFiles.
  ///
  /// In de, this message translates to:
  /// **'Aufgaben-Dateien vorab laden'**
  String get preloadFiles;

  /// No description provided for @preloadFilesHint.
  ///
  /// In de, this message translates to:
  /// **'Anhänge laufender Aufgaben automatisch speichern, damit sie auch offline öffnen. Ausschalten löscht die gespeicherten Dateien.'**
  String get preloadFilesHint;

  /// No description provided for @iservLogoutButton.
  ///
  /// In de, this message translates to:
  /// **'Von IServ abmelden'**
  String get iservLogoutButton;

  /// No description provided for @account.
  ///
  /// In de, this message translates to:
  /// **'Konto'**
  String get account;

  /// No description provided for @timetableLogoutButton.
  ///
  /// In de, this message translates to:
  /// **'Vom Stundenplan abmelden'**
  String get timetableLogoutButton;

  /// No description provided for @privacyLegal.
  ///
  /// In de, this message translates to:
  /// **'Datenschutz & Rechtliches'**
  String get privacyLegal;

  /// No description provided for @openSourceLicenses.
  ///
  /// In de, this message translates to:
  /// **'Open-Source-Lizenzen'**
  String get openSourceLicenses;

  /// No description provided for @deleteAllData.
  ///
  /// In de, this message translates to:
  /// **'Alle App-Daten löschen'**
  String get deleteAllData;

  /// No description provided for @version.
  ///
  /// In de, this message translates to:
  /// **'Version {version}'**
  String version(String version);

  /// No description provided for @iservUnreachable.
  ///
  /// In de, this message translates to:
  /// **'IServ nicht erreichbar'**
  String get iservUnreachable;

  /// No description provided for @iservUnreachableDetail.
  ///
  /// In de, this message translates to:
  /// **'IServ nicht erreichbar: {error}'**
  String iservUnreachableDetail(String error);

  /// No description provided for @localHomeworkLoadFailed.
  ///
  /// In de, this message translates to:
  /// **'Lokale Hausaufgaben konnten nicht geladen werden: {error}'**
  String localHomeworkLoadFailed(String error);

  /// No description provided for @loginFailedCheckCredentials.
  ///
  /// In de, this message translates to:
  /// **'Anmeldung fehlgeschlagen – Zugangsdaten prüfen'**
  String get loginFailedCheckCredentials;

  /// No description provided for @loginFailedDetail.
  ///
  /// In de, this message translates to:
  /// **'Anmeldung fehlgeschlagen: {error}'**
  String loginFailedDetail(String error);

  /// No description provided for @deleteTaskQuestion.
  ///
  /// In de, this message translates to:
  /// **'Aufgabe löschen?'**
  String get deleteTaskQuestion;

  /// No description provided for @taskWillBeRemoved.
  ///
  /// In de, this message translates to:
  /// **'\"{title}\" wird entfernt.'**
  String taskWillBeRemoved(String title);

  /// No description provided for @statusSaveFailed.
  ///
  /// In de, this message translates to:
  /// **'Status konnte nicht gespeichert werden: {error}'**
  String statusSaveFailed(String error);

  /// No description provided for @iservLogin.
  ///
  /// In de, this message translates to:
  /// **'IServ-Anmeldung'**
  String get iservLogin;

  /// No description provided for @iservLoginHint.
  ///
  /// In de, this message translates to:
  /// **'Mit deinem IServ-Account anmelden, um die Aufgaben zu sehen. Die App speichert Account und Passwort verschlüsselt auf diesem Gerät und sendet sie nur an IServ. Falls eine Bestätigung nötig ist, nutze den Web-Login.'**
  String get iservLoginHint;

  /// No description provided for @iservWebLoginButton.
  ///
  /// In de, this message translates to:
  /// **'Im Browser / mit 2FA anmelden'**
  String get iservWebLoginButton;

  /// No description provided for @iservWebLoginHint.
  ///
  /// In de, this message translates to:
  /// **'Melde dich direkt bei IServ an und bestätige ggf. die 2-Faktor-Anmeldung. Danach übernimmt die App die Sitzung automatisch.'**
  String get iservWebLoginHint;

  /// No description provided for @iservWebLoginLinuxHint.
  ///
  /// In de, this message translates to:
  /// **'Es öffnet sich ein eigenes Browser-Fenster. Bestätige dort die Anmeldung; die App kehrt automatisch zurück.'**
  String get iservWebLoginLinuxHint;

  /// No description provided for @iservWebLoginCheck.
  ///
  /// In de, this message translates to:
  /// **'Anmeldung prüfen'**
  String get iservWebLoginCheck;

  /// No description provided for @iservWebLoginWindowFailed.
  ///
  /// In de, this message translates to:
  /// **'Browser-Fenster konnte nicht geöffnet werden.'**
  String get iservWebLoginWindowFailed;

  /// No description provided for @iservAccountLabel.
  ///
  /// In de, this message translates to:
  /// **'IServ-Account der BBS Papenburg'**
  String get iservAccountLabel;

  /// No description provided for @iservAccountHelper.
  ///
  /// In de, this message translates to:
  /// **'Der Name vor dem @ reicht.'**
  String get iservAccountHelper;

  /// No description provided for @iservDownLocalAvailable.
  ///
  /// In de, this message translates to:
  /// **'IServ gerade nicht erreichbar. Lokale Aufgaben bleiben verfügbar.'**
  String get iservDownLocalAvailable;

  /// No description provided for @notLoggedInIserv.
  ///
  /// In de, this message translates to:
  /// **'Nicht bei IServ angemeldet – IServ-Aufgaben werden erst nach der Anmeldung angezeigt.'**
  String get notLoggedInIserv;

  /// No description provided for @autoLoginFailed.
  ///
  /// In de, this message translates to:
  /// **'Automatische Anmeldung fehlgeschlagen: {error}'**
  String autoLoginFailed(String error);

  /// No description provided for @upcomingEvents.
  ///
  /// In de, this message translates to:
  /// **'Termine (nächste 2 Wochen)'**
  String get upcomingEvents;

  /// No description provided for @openTasks.
  ///
  /// In de, this message translates to:
  /// **'Offene Aufgaben ({count})'**
  String openTasks(int count);

  /// No description provided for @noOpenTasks.
  ///
  /// In de, this message translates to:
  /// **'Keine offenen Aufgaben'**
  String get noOpenTasks;

  /// No description provided for @pastTasks.
  ///
  /// In de, this message translates to:
  /// **'Vergangene Aufgaben ({count})'**
  String pastTasks(int count);

  /// No description provided for @lastRequests.
  ///
  /// In de, this message translates to:
  /// **'Letzte Requests:'**
  String get lastRequests;

  /// No description provided for @requestLogCopied.
  ///
  /// In de, this message translates to:
  /// **'Request-Log kopiert'**
  String get requestLogCopied;

  /// No description provided for @copyLog.
  ///
  /// In de, this message translates to:
  /// **'Log kopieren'**
  String get copyLog;

  /// No description provided for @dueWithDate.
  ///
  /// In de, this message translates to:
  /// **'Abgabe: {date}'**
  String dueWithDate(String date);

  /// No description provided for @reopen.
  ///
  /// In de, this message translates to:
  /// **'Wieder öffnen'**
  String get reopen;

  /// No description provided for @markDone.
  ///
  /// In de, this message translates to:
  /// **'Als erledigt markieren'**
  String get markDone;

  /// No description provided for @noDueDate.
  ///
  /// In de, this message translates to:
  /// **'Ohne Termin'**
  String get noDueDate;

  /// No description provided for @demoIservBrowser.
  ///
  /// In de, this message translates to:
  /// **'Demo-Modus: Hier würde sich IServ im Browser öffnen, zum Beispiel um Dateien abzugeben.'**
  String get demoIservBrowser;

  /// No description provided for @teacherPhotoHint.
  ///
  /// In de, this message translates to:
  /// **'Das Foto steht auf der Website der Schule. Der Name ist dort farbig markiert.'**
  String get teacherPhotoHint;

  /// No description provided for @viewPhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto ansehen'**
  String get viewPhoto;

  /// No description provided for @examTomorrow.
  ///
  /// In de, this message translates to:
  /// **'Klausur morgen'**
  String get examTomorrow;

  /// No description provided for @reminderChannelName.
  ///
  /// In de, this message translates to:
  /// **'Hausaufgaben- und Kalender-Erinnerungen'**
  String get reminderChannelName;

  /// No description provided for @reminderChannelDescription.
  ///
  /// In de, this message translates to:
  /// **'Erinnerungen an Hausaufgaben und Kalendereinträge'**
  String get reminderChannelDescription;

  /// No description provided for @credentialsStoredEncrypted.
  ///
  /// In de, this message translates to:
  /// **'Deine Zugangsdaten werden verschlüsselt auf deinem Gerät gespeichert.'**
  String get credentialsStoredEncrypted;

  /// No description provided for @dueLabel.
  ///
  /// In de, this message translates to:
  /// **'Abgabe'**
  String get dueLabel;

  /// No description provided for @submission.
  ///
  /// In de, this message translates to:
  /// **'Abgabe'**
  String get submission;

  /// No description provided for @timetableOnly.
  ///
  /// In de, this message translates to:
  /// **'Nur Stundenplan'**
  String get timetableOnly;

  /// No description provided for @freeUntilP0LessonsStart.
  ///
  /// In de, this message translates to:
  /// **'Frei bis {p0} · Unterricht ab der {p1}. Stunde'**
  String freeUntilP0LessonsStart(Object p0, Object p1);

  /// No description provided for @periodsP0P1.
  ///
  /// In de, this message translates to:
  /// **'{p0}.+{p1}. Stunde'**
  String periodsP0P1(Object p0, Object p1);

  /// No description provided for @periodP0.
  ///
  /// In de, this message translates to:
  /// **'{p0}. Stunde'**
  String periodP0(Object p0);

  /// No description provided for @p0InsteadOfP1.
  ///
  /// In de, this message translates to:
  /// **'{p0} statt {p1}'**
  String p0InsteadOfP1(Object p0, Object p1);

  /// No description provided for @roomChangeP0.
  ///
  /// In de, this message translates to:
  /// **'Raumänderung: {p0}'**
  String roomChangeP0(Object p0);

  /// No description provided for @signInWithIserv.
  ///
  /// In de, this message translates to:
  /// **'Mit IServ anmelden'**
  String get signInWithIserv;

  /// No description provided for @setupTimetableTitle.
  ///
  /// In de, this message translates to:
  /// **'Stundenplan verbinden'**
  String get setupTimetableTitle;

  /// No description provided for @setupTimetableHint.
  ///
  /// In de, this message translates to:
  /// **'Melde dich mit deiner E-Mail und deinem Passwort von virtueller-stundenplan.org an.'**
  String get setupTimetableHint;

  /// No description provided for @setupIservOptional.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get setupIservOptional;

  /// No description provided for @setupIservOptionalHint.
  ///
  /// In de, this message translates to:
  /// **'Damit siehst du auch Aufgaben, Klausuren und die Mensa. Du kannst dich auch später in den Einstellungen anmelden.'**
  String get setupIservOptionalHint;

  /// No description provided for @setupWithoutIserv.
  ///
  /// In de, this message translates to:
  /// **'Ohne IServ weiter'**
  String get setupWithoutIserv;

  /// No description provided for @timeP0.
  ///
  /// In de, this message translates to:
  /// **'Uhrzeit {p0}'**
  String timeP0(Object p0);

  /// No description provided for @unlocksTasksExamsAndThe.
  ///
  /// In de, this message translates to:
  /// **'Schaltet Aufgaben, Klausuren und Mensa frei.'**
  String get unlocksTasksExamsAndThe;

  /// No description provided for @versionP0.
  ///
  /// In de, this message translates to:
  /// **'Version {p0}'**
  String versionP0(Object p0);

  /// No description provided for @signInFailedCheckYour.
  ///
  /// In de, this message translates to:
  /// **'Anmeldung fehlgeschlagen. Zugangsdaten prüfen.'**
  String get signInFailedCheckYour;

  /// No description provided for @signInFailedP0.
  ///
  /// In de, this message translates to:
  /// **'Anmeldung fehlgeschlagen: {p0}'**
  String signInFailedP0(Object p0);

  /// No description provided for @signingInToTheTimetable.
  ///
  /// In de, this message translates to:
  /// **'Die Anmeldung beim Stundenplan hat nicht geklappt.'**
  String get signingInToTheTimetable;

  /// No description provided for @withIservYouAlsoSee.
  ///
  /// In de, this message translates to:
  /// **'Mit IServ siehst du auch Aufgaben, Klausuren und die Mensa. Die Zugangsdaten bleiben verschlüsselt auf dem Gerät.'**
  String get withIservYouAlsoSee;

  /// No description provided for @iservUnreachableP0.
  ///
  /// In de, this message translates to:
  /// **'IServ nicht erreichbar: {p0}'**
  String iservUnreachableP0(Object p0);

  /// No description provided for @couldNotLoadLocalHomework.
  ///
  /// In de, this message translates to:
  /// **'Lokale Hausaufgaben konnten nicht geladen werden: {p0}'**
  String couldNotLoadLocalHomework(Object p0);

  /// No description provided for @couldNotSaveStatusP0.
  ///
  /// In de, this message translates to:
  /// **'Status konnte nicht gespeichert werden: {p0}'**
  String couldNotSaveStatusP0(Object p0);

  /// No description provided for @automaticSignInFailedP0.
  ///
  /// In de, this message translates to:
  /// **'Automatische Anmeldung fehlgeschlagen: {p0}'**
  String automaticSignInFailedP0(Object p0);

  /// No description provided for @examsNext2Weeks.
  ///
  /// In de, this message translates to:
  /// **'Klausuren (nächste 2 Wochen)'**
  String get examsNext2Weeks;

  /// No description provided for @examsNext2WeeksP0.
  ///
  /// In de, this message translates to:
  /// **'Klausuren (nächste 2 Wochen: {p0})'**
  String examsNext2WeeksP0(Object p0);

  /// No description provided for @noExamsInTheNext.
  ///
  /// In de, this message translates to:
  /// **'Keine Klausuren in den nächsten 2 Wochen'**
  String get noExamsInTheNext;

  /// No description provided for @otherEvents.
  ///
  /// In de, this message translates to:
  /// **'Weitere Termine'**
  String get otherEvents;

  /// No description provided for @openTasksP0.
  ///
  /// In de, this message translates to:
  /// **'Offene Aufgaben ({p0})'**
  String openTasksP0(Object p0);

  /// No description provided for @holidays.
  ///
  /// In de, this message translates to:
  /// **'Ferien & Feiertage'**
  String get holidays;

  /// No description provided for @pastTasksP0.
  ///
  /// In de, this message translates to:
  /// **'Vergangene Aufgaben ({p0})'**
  String pastTasksP0(Object p0);

  /// No description provided for @inP0Days.
  ///
  /// In de, this message translates to:
  /// **'in {p0} Tagen'**
  String inP0Days(Object p0);

  /// No description provided for @dueP0.
  ///
  /// In de, this message translates to:
  /// **'Abgabe: {p0}'**
  String dueP0(Object p0);

  /// No description provided for @couldNotOpenPhotosP0.
  ///
  /// In de, this message translates to:
  /// **'Fotos konnten nicht geöffnet werden: {p0}'**
  String couldNotOpenPhotosP0(Object p0);

  /// No description provided for @couldNotSavePhotosP0.
  ///
  /// In de, this message translates to:
  /// **'Fotos konnten nicht gespeichert werden: {p0}'**
  String couldNotSavePhotosP0(Object p0);

  /// No description provided for @errorP0.
  ///
  /// In de, this message translates to:
  /// **'Fehler: {p0}'**
  String errorP0(Object p0);

  /// No description provided for @onlyTheTimetableWithoutTasks.
  ///
  /// In de, this message translates to:
  /// **'Nur der Stundenplan, ohne Aufgaben und Mensa.'**
  String get onlyTheTimetableWithoutTasks;

  /// No description provided for @p0.
  ///
  /// In de, this message translates to:
  /// **'{p0} Uhr'**
  String p0(Object p0);

  /// No description provided for @p0ToP1.
  ///
  /// In de, this message translates to:
  /// **'{p0} bis {p1}'**
  String p0ToP1(Object p0, Object p1);

  /// No description provided for @couldNotOpenPicturesP0.
  ///
  /// In de, this message translates to:
  /// **'Bilder konnten nicht geöffnet werden: {p0}'**
  String couldNotOpenPicturesP0(Object p0);

  /// No description provided for @takePhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto aufnehmen'**
  String get takePhoto;

  /// No description provided for @fromGallery.
  ///
  /// In de, this message translates to:
  /// **'Aus der Galerie'**
  String get fromGallery;

  /// No description provided for @removePicture.
  ///
  /// In de, this message translates to:
  /// **'Bild entfernen?'**
  String get removePicture;

  /// No description provided for @thePictureWillBeDeleted.
  ///
  /// In de, this message translates to:
  /// **'Das Bild wird von diesem Gerät gelöscht.'**
  String get thePictureWillBeDeleted;

  /// No description provided for @remove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get remove;

  /// No description provided for @event.
  ///
  /// In de, this message translates to:
  /// **'Termin'**
  String get event;

  /// No description provided for @edit.
  ///
  /// In de, this message translates to:
  /// **'Bearbeiten'**
  String get edit;

  /// No description provided for @editedByYouOnlyOn.
  ///
  /// In de, this message translates to:
  /// **'Von dir bearbeitet, nur auf diesem Gerät'**
  String get editedByYouOnlyOn;

  /// No description provided for @iservVersion.
  ///
  /// In de, this message translates to:
  /// **'IServ-Fassung'**
  String get iservVersion;

  /// No description provided for @youClearedTheDescription.
  ///
  /// In de, this message translates to:
  /// **'Du hast die Beschreibung geleert.'**
  String get youClearedTheDescription;

  /// No description provided for @thereIsNoDescriptionIn.
  ///
  /// In de, this message translates to:
  /// **'In IServ ist keine Beschreibung eingetragen.'**
  String get thereIsNoDescriptionIn;

  /// No description provided for @yourPictures.
  ///
  /// In de, this message translates to:
  /// **'Eigene Bilder'**
  String get yourPictures;

  /// No description provided for @opening.
  ///
  /// In de, this message translates to:
  /// **'Wird geöffnet …'**
  String get opening;

  /// No description provided for @add.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get add;

  /// No description provided for @forExampleAPhotoOf.
  ///
  /// In de, this message translates to:
  /// **'Zum Beispiel ein Foto vom Tafelbild oder Lernzettel. Die Bilder bleiben nur auf diesem Gerät.'**
  String get forExampleAPhotoOf;

  /// No description provided for @groups.
  ///
  /// In de, this message translates to:
  /// **'Gruppen'**
  String get groups;

  /// No description provided for @category.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get category;

  /// No description provided for @setBy.
  ///
  /// In de, this message translates to:
  /// **'Gestellt von'**
  String get setBy;

  /// No description provided for @startDate.
  ///
  /// In de, this message translates to:
  /// **'Starttermin'**
  String get startDate;

  /// No description provided for @dueDate.
  ///
  /// In de, this message translates to:
  /// **'Abgabetermin'**
  String get dueDate;

  /// No description provided for @taskStatus.
  ///
  /// In de, this message translates to:
  /// **'Aufgabenstatus'**
  String get taskStatus;

  /// No description provided for @removePicture2.
  ///
  /// In de, this message translates to:
  /// **'Bild entfernen'**
  String get removePicture2;

  /// No description provided for @editDescription.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung bearbeiten'**
  String get editDescription;

  /// No description provided for @whatWillBeCoveredWhat.
  ///
  /// In de, this message translates to:
  /// **'Was kommt dran? Was musst du mitbringen?'**
  String get whatWillBeCoveredWhat;

  /// No description provided for @tipLinesStartingWithOr.
  ///
  /// In de, this message translates to:
  /// **'Tipp: Zeilen mit \"• \" oder \"- \" am Anfang werden zu Aufzählungspunkten. Die Änderung bleibt nur auf diesem Gerät, IServ ändert sich nicht.'**
  String get tipLinesStartingWithOr;

  /// No description provided for @week.
  ///
  /// In de, this message translates to:
  /// **'Woche'**
  String get week;

  /// No description provided for @cafeteria.
  ///
  /// In de, this message translates to:
  /// **'Mensa'**
  String get cafeteria;

  /// No description provided for @couldNotLoadHomeworkP0.
  ///
  /// In de, this message translates to:
  /// **'Hausaufgaben konnten nicht geladen werden: {p0}'**
  String couldNotLoadHomeworkP0(Object p0);

  /// No description provided for @couldNotSaveHomeworkP0.
  ///
  /// In de, this message translates to:
  /// **'Hausaufgabe konnte nicht gespeichert werden: {p0}'**
  String couldNotSaveHomeworkP0(Object p0);

  /// No description provided for @couldNotDeleteHomeworkP0.
  ///
  /// In de, this message translates to:
  /// **'Hausaufgabe konnte nicht gelöscht werden: {p0}'**
  String couldNotDeleteHomeworkP0(Object p0);

  /// No description provided for @noSubject.
  ///
  /// In de, this message translates to:
  /// **'Ohne Fach'**
  String get noSubject;

  /// No description provided for @theCafeteriaCouldNotBe.
  ///
  /// In de, this message translates to:
  /// **'Die Mensa konnte nicht geladen werden. Prüfe deine Internetverbindung.'**
  String get theCafeteriaCouldNotBe;

  /// No description provided for @bookNowBinding.
  ///
  /// In de, this message translates to:
  /// **'Jetzt verbindlich buchen?'**
  String get bookNowBinding;

  /// No description provided for @book.
  ///
  /// In de, this message translates to:
  /// **'Buchen'**
  String get book;

  /// No description provided for @reallyCancelTheOrder.
  ///
  /// In de, this message translates to:
  /// **'Bestellung wirklich stornieren?'**
  String get reallyCancelTheOrder;

  /// No description provided for @cancelOrder.
  ///
  /// In de, this message translates to:
  /// **'Stornieren'**
  String get cancelOrder;

  /// No description provided for @legend.
  ///
  /// In de, this message translates to:
  /// **'Legende'**
  String get legend;

  /// No description provided for @allergens.
  ///
  /// In de, this message translates to:
  /// **'Allergene'**
  String get allergens;

  /// No description provided for @additives.
  ///
  /// In de, this message translates to:
  /// **'Zusatzstoffe'**
  String get additives;

  /// No description provided for @youNeedYourIservSign.
  ///
  /// In de, this message translates to:
  /// **'Für die Mensa brauchst du deine IServ-Anmeldung.'**
  String get youNeedYourIservSign;

  /// No description provided for @loadingMenu.
  ///
  /// In de, this message translates to:
  /// **'Speiseplan wird geladen …'**
  String get loadingMenu;

  /// No description provided for @noData.
  ///
  /// In de, this message translates to:
  /// **'Keine Daten.'**
  String get noData;

  /// No description provided for @offlineAsOfP0.
  ///
  /// In de, this message translates to:
  /// **'Offline – Stand {p0}'**
  String offlineAsOfP0(Object p0);

  /// No description provided for @iservSignInMissingShowing.
  ///
  /// In de, this message translates to:
  /// **'IServ-Anmeldung fehlt – zeige den letzten Stand.'**
  String get iservSignInMissingShowing;

  /// No description provided for @yourOrder.
  ///
  /// In de, this message translates to:
  /// **'Deine Bestellung'**
  String get yourOrder;

  /// No description provided for @yourOrders.
  ///
  /// In de, this message translates to:
  /// **'Deine Bestellungen'**
  String get yourOrders;

  /// No description provided for @thereIsNoMenuAt.
  ///
  /// In de, this message translates to:
  /// **'Zurzeit gibt es keinen Speiseplan.'**
  String get thereIsNoMenuAt;

  /// No description provided for @noQrCodeAvailable.
  ///
  /// In de, this message translates to:
  /// **'Kein QR-Code verfügbar.'**
  String get noQrCodeAvailable;

  /// No description provided for @vegetarian.
  ///
  /// In de, this message translates to:
  /// **'Vegetarisch'**
  String get vegetarian;

  /// No description provided for @ordered.
  ///
  /// In de, this message translates to:
  /// **'Bestellt'**
  String get ordered;

  /// No description provided for @signingInToIserv.
  ///
  /// In de, this message translates to:
  /// **'Anmeldung bei IServ…'**
  String get signingInToIserv;

  /// No description provided for @signingInOnLinuxNeeds.
  ///
  /// In de, this message translates to:
  /// **'Für die Anmeldung unter Linux wird WebKitGTK benötigt (Paket libwebkit2gtk-4.1-0).'**
  String get signingInOnLinuxNeeds;

  /// No description provided for @signingInTookTooLong.
  ///
  /// In de, this message translates to:
  /// **'Die Anmeldung hat zu lange gedauert. Prüfe deine Internetverbindung und versuche es noch einmal.'**
  String get signingInTookTooLong;

  /// No description provided for @signingInGotStuck.
  ///
  /// In de, this message translates to:
  /// **'Die Anmeldung ist hängen geblieben.'**
  String get signingInGotStuck;

  /// No description provided for @timetable2.
  ///
  /// In de, this message translates to:
  /// **'Stundenplan…'**
  String get timetable2;

  /// No description provided for @consent.
  ///
  /// In de, this message translates to:
  /// **'Freigabe…'**
  String get consent;

  /// No description provided for @theTimetableDidNotAccept.
  ///
  /// In de, this message translates to:
  /// **'Der Stundenplan hat die Anmeldung nicht angenommen.'**
  String get theTimetableDidNotAccept;

  /// No description provided for @iservRejectedTheUsernameOr.
  ///
  /// In de, this message translates to:
  /// **'IServ hat Benutzername oder Passwort abgelehnt.'**
  String get iservRejectedTheUsernameOr;

  /// No description provided for @checkingCode.
  ///
  /// In de, this message translates to:
  /// **'Code wird geprüft…'**
  String get checkingCode;

  /// No description provided for @signInOnceWithYour.
  ///
  /// In de, this message translates to:
  /// **'Melde dich einmal mit deinem IServ-Konto an. Die App meldet dich damit automatisch beim Stundenplan, bei IServ und in der Mensa an.'**
  String get signInOnceWithYour;

  /// No description provided for @iservUsername.
  ///
  /// In de, this message translates to:
  /// **'IServ-Benutzername'**
  String get iservUsername;

  /// No description provided for @signingInDidNotWork.
  ///
  /// In de, this message translates to:
  /// **'Die Anmeldung hat nicht geklappt.'**
  String get signingInDidNotWork;

  /// No description provided for @verificationCode.
  ///
  /// In de, this message translates to:
  /// **'Bestätigungscode'**
  String get verificationCode;

  /// No description provided for @theCodeDidNotMatch.
  ///
  /// In de, this message translates to:
  /// **'Der Code hat nicht gepasst. Gib den aktuellen Code aus deiner Authenticator-App ein.'**
  String get theCodeDidNotMatch;

  /// No description provided for @iservAsksForTheCode.
  ///
  /// In de, this message translates to:
  /// **'IServ fragt nach dem Code aus deiner Authenticator-App.'**
  String get iservAsksForTheCode;

  /// No description provided for @code.
  ///
  /// In de, this message translates to:
  /// **'Code'**
  String get code;

  /// No description provided for @next.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get next;

  /// No description provided for @signInFailedAreYour.
  ///
  /// In de, this message translates to:
  /// **'Anmeldung fehlgeschlagen. Stimmen E-Mail und Passwort?'**
  String get signInFailedAreYour;

  /// No description provided for @all.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get all;

  /// No description provided for @notificationsAreNotAllowedYou.
  ///
  /// In de, this message translates to:
  /// **'Benachrichtigungen sind nicht freigegeben. Du kannst sie später in den Einstellungen einschalten.'**
  String get notificationsAreNotAllowedYou;

  /// No description provided for @back.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get back;

  /// No description provided for @stepP0OfP1.
  ///
  /// In de, this message translates to:
  /// **'Schritt {p0} von {p1}'**
  String stepP0OfP1(Object p0, Object p1);

  /// No description provided for @letSGo.
  ///
  /// In de, this message translates to:
  /// **'Los geht\'s'**
  String get letSGo;

  /// No description provided for @toTheTimetable.
  ///
  /// In de, this message translates to:
  /// **'Zum Stundenplan'**
  String get toTheTimetable;

  /// No description provided for @skip.
  ///
  /// In de, this message translates to:
  /// **'Überspringen'**
  String get skip;

  /// No description provided for @yourTimetableWithSubstitutionsHomework.
  ///
  /// In de, this message translates to:
  /// **'Dein Stundenplan mit Vertretungen, Hausaufgaben und Klausuren an einem Ort. Die Einrichtung dauert eine Minute.'**
  String get yourTimetableWithSubstitutionsHomework;

  /// No description provided for @youSeeSubstitutionsAndCancellations.
  ///
  /// In de, this message translates to:
  /// **'Vertretungen und Ausfälle siehst du sofort, rot markiert.'**
  String get youSeeSubstitutionsAndCancellations;

  /// No description provided for @youAddHomeworkRightIn.
  ///
  /// In de, this message translates to:
  /// **'Hausaufgaben trägst du direkt in der Stunde ein. Mit IServ kommen Aufgaben und Klausuren dazu.'**
  String get youAddHomeworkRightIn;

  /// No description provided for @loginDetailsStayEncryptedOn.
  ///
  /// In de, this message translates to:
  /// **'Zugangsdaten bleiben verschlüsselt auf diesem Gerät. Der Entwickler erhält keine Daten.'**
  String get loginDetailsStayEncryptedOn;

  /// No description provided for @signedIn.
  ///
  /// In de, this message translates to:
  /// **'Angemeldet'**
  String get signedIn;

  /// No description provided for @yourTimetableIsConnected.
  ///
  /// In de, this message translates to:
  /// **'Dein Stundenplan ist verbunden.'**
  String get yourTimetableIsConnected;

  /// No description provided for @signInWithYourEmail.
  ///
  /// In de, this message translates to:
  /// **'Melde dich mit deiner E-Mail und deinem Passwort von virtueller-stundenplan.org an. Aufgaben, Klausuren und Mensa sind dann aus.'**
  String get signInWithYourEmail;

  /// No description provided for @pleaseEnterYourEmailAddress.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib deine E-Mail-Adresse ein'**
  String get pleaseEnterYourEmailAddress;

  /// No description provided for @studentCode.
  ///
  /// In de, this message translates to:
  /// **'Passwort'**
  String get studentCode;

  /// No description provided for @pleaseEnterYourStudentCode.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib dein Passwort ein'**
  String get pleaseEnterYourStudentCode;

  /// No description provided for @whenYouTapSignIn.
  ///
  /// In de, this message translates to:
  /// **'Mit \"Anmelden\" speichert die App E-Mail und Passwort verschlüsselt auf diesem Gerät und sendet sie an virtueller-stundenplan.org, um dich anzumelden.'**
  String get whenYouTapSignIn;

  /// No description provided for @examsInYourTimetable.
  ///
  /// In de, this message translates to:
  /// **'IServ Kalender & Aufgaben'**
  String get examsInYourTimetable;

  /// No description provided for @theAppCanShowEvents.
  ///
  /// In de, this message translates to:
  /// **'Die App kann deinen IServ-Kalender und deine Aufgaben synchronisieren und direkt im Plan anzeigen.'**
  String get theAppCanShowEvents;

  /// No description provided for @syncWithIservCalendar2.
  ///
  /// In de, this message translates to:
  /// **'IServ-Kalender & Aufgaben synchronisieren'**
  String get syncWithIservCalendar2;

  /// No description provided for @yourCourseGroup.
  ///
  /// In de, this message translates to:
  /// **'Deine Kursgruppe'**
  String get yourCourseGroup;

  /// No description provided for @isYourClassSplitInto.
  ///
  /// In de, this message translates to:
  /// **'Ist deine Klasse in Gruppe A und B geteilt? Dann zeigt die App nur die Stunden deiner Gruppe.'**
  String get isYourClassSplitInto;

  /// No description provided for @groupP0.
  ///
  /// In de, this message translates to:
  /// **'Gruppe {p0}'**
  String groupP0(Object p0);

  /// No description provided for @allShowsAllLessonsIncluding.
  ///
  /// In de, this message translates to:
  /// **'\"Alle\" zeigt alle Stunden, auch die der anderen Gruppe.'**
  String get allShowsAllLessonsIncluding;

  /// No description provided for @reminders.
  ///
  /// In de, this message translates to:
  /// **'Erinnerungen'**
  String get reminders;

  /// No description provided for @theAppRemindsYouThe.
  ///
  /// In de, this message translates to:
  /// **'Die App erinnert dich am Vortag an Hausaufgaben und Termine. Dafür braucht sie die Erlaubnis für Benachrichtigungen.'**
  String get theAppRemindsYouThe;

  /// No description provided for @turnOnReminders.
  ///
  /// In de, this message translates to:
  /// **'Erinnerungen einschalten'**
  String get turnOnReminders;

  /// No description provided for @time.
  ///
  /// In de, this message translates to:
  /// **'Uhrzeit'**
  String get time;

  /// No description provided for @homeScreenWidget.
  ///
  /// In de, this message translates to:
  /// **'Widget auf dem Startbildschirm'**
  String get homeScreenWidget;

  /// No description provided for @theWidgetShowsYourNext.
  ///
  /// In de, this message translates to:
  /// **'Das Widget zeigt deine nächsten Stunden, ohne dass du die App öffnest.'**
  String get theWidgetShowsYourNext;

  /// No description provided for @addWidget.
  ///
  /// In de, this message translates to:
  /// **'Widget hinzufügen'**
  String get addWidget;

  /// No description provided for @touchAndHoldAnEmpty.
  ///
  /// In de, this message translates to:
  /// **'Halte eine freie Stelle auf dem Startbildschirm gedrückt, tippe auf \"Widgets\" und wähle Better Stundenplan.'**
  String get touchAndHoldAnEmpty;

  /// No description provided for @done.
  ///
  /// In de, this message translates to:
  /// **'Fertig!'**
  String get done;

  /// No description provided for @everythingCanBeChangedLater.
  ///
  /// In de, this message translates to:
  /// **'Alles lässt sich später in den Einstellungen ändern.'**
  String get everythingCanBeChangedLater;

  /// No description provided for @couldNotOpenTheBrowser.
  ///
  /// In de, this message translates to:
  /// **'Browser konnte nicht geöffnet werden'**
  String get couldNotOpenTheBrowser;

  /// No description provided for @signInOnceWithYour2.
  ///
  /// In de, this message translates to:
  /// **'Melde dich einmal mit deinem IServ-Account an. Damit sind Stundenplan, Aufgaben, Klausuren und Mensa verbunden. Account und Passwort bleiben verschlüsselt auf dem Gerät und gehen nur an IServ und den Stundenplan.'**
  String get signInOnceWithYour2;

  /// No description provided for @groupNameSingle.
  ///
  /// In de, this message translates to:
  /// **'die Gruppe {group}'**
  String groupNameSingle(String group);

  /// No description provided for @groupNamesMany.
  ///
  /// In de, this message translates to:
  /// **'die Gruppen {groups} und {last}'**
  String groupNamesMany(String groups, String last);

  /// No description provided for @groupsInTimetable.
  ///
  /// In de, this message translates to:
  /// **'In deinem Stundenplan gibt es {names}. Welche ist deine? Dann zeigt die App nur deine Stunden.'**
  String groupsInTimetable(String names);

  /// No description provided for @untilDate.
  ///
  /// In de, this message translates to:
  /// **'bis {date}'**
  String untilDate(String date);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
