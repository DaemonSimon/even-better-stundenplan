// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Better Stundenplan';

  @override
  String get timetable => 'Timetable';

  @override
  String get tasks => 'Tasks';

  @override
  String get homework => 'Homework';

  @override
  String get homeworkSingular => 'Homework';

  @override
  String get calendar => 'Calendar';

  @override
  String get settings => 'Settings';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get close => 'Close';

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Copied';

  @override
  String get rename => 'Rename';

  @override
  String get retry => 'Try again';

  @override
  String get signIn => 'Sign in';

  @override
  String get logout => 'Sign out';

  @override
  String get today => 'Today';

  @override
  String get description => 'Description';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get password => 'Password';

  @override
  String get subject => 'Subject';

  @override
  String get teacher => 'Teacher';

  @override
  String get room => 'Room';

  @override
  String get building => 'Building';

  @override
  String get floor => 'Floor';

  @override
  String get exam => 'Exam';

  @override
  String errorWithDetails(String details) {
    return 'Error: $details';
  }

  @override
  String get linkOpenFailed => 'Could not open link';

  @override
  String get browserOpenFailed => 'Could not open the browser.';

  @override
  String photosOpenFailed(String error) {
    return 'Could not open photos: $error';
  }

  @override
  String photosSaveFailed(String error) {
    return 'Could not save photos: $error';
  }

  @override
  String get openingPhotos => 'Opening photos';

  @override
  String get addPhotos => 'Add photos';

  @override
  String get addImages => 'Add pictures';

  @override
  String periodSingle(String period) {
    return 'Period $period';
  }

  @override
  String periodDouble(String first, String last) {
    return 'Periods $first+$last';
  }

  @override
  String periodShort(String periods) {
    return 'P. $periods';
  }

  @override
  String periodOnDate(String period, String date) {
    return 'Period $period - $date';
  }

  @override
  String subjectPeriodTitle(String subject, String periods) {
    return '$subject · Period $periods';
  }

  @override
  String startsIn(int minutes) {
    return 'Starts in ${minutes}m';
  }

  @override
  String get freePeriod => 'Free period';

  @override
  String get lunchBreak => 'Lunch break 13:15 – 13:45';

  @override
  String get nameSubjectPlaceholder => '✎ Name it';

  @override
  String get noSubjectName => 'No subject name ✎';

  @override
  String substituteFor(String substitute, String teacher) {
    return '$substitute instead of $teacher';
  }

  @override
  String roomChange(String note) {
    return 'Room change: $note';
  }

  @override
  String roomBlocked(String room) {
    return '$room closed';
  }

  @override
  String roomBlockedReason(String room, String reason) {
    return '$room closed: $reason';
  }

  @override
  String get noLessonsToday => 'No lessons on this day';

  @override
  String get noLessonsThisWeek => 'No lessons this week';

  @override
  String get homeworkPresent => 'Homework set';

  @override
  String get showCalendarEntries => 'Show calendar entries';

  @override
  String get nextWeek => 'Next week';

  @override
  String get previousWeek => 'Previous week';

  @override
  String get noDataFound => 'No data found';

  @override
  String get sessionExpired => 'Session expired – please sign in again.';

  @override
  String get networkError => 'Network error – please try again.';

  @override
  String get dayView => 'Day view';

  @override
  String get refreshIservCalendar => 'Refresh IServ calendar';

  @override
  String get calendarSyncFailed =>
      'Calendar sync failed. Saved events stay visible.';

  @override
  String get loginBanner =>
      'Sign in for your timetable. You can also add homework locally without signing in.';

  @override
  String get offlineBanner =>
      'Offline – showing saved data. It updates automatically once you are back online.';

  @override
  String get allDataDeleted => 'All app data deleted';

  @override
  String get deleteIncomplete =>
      'Not everything could be deleted. Clear the app data in the Android settings.';

  @override
  String get details => 'Details';

  @override
  String get namesRestored => 'Names restored from the timetable';

  @override
  String get resetNames => 'Reset names';

  @override
  String get enterName => 'Enter a name';

  @override
  String get authorization => 'Sign in';

  @override
  String get email => 'Email';

  @override
  String get enterEmail => 'Please enter an email address';

  @override
  String get enterPassword => 'Please enter a password';

  @override
  String get authorize => 'Sign in';

  @override
  String get loginConsent =>
      'When you tap \"Sign in\", the app stores your email and password encrypted on this device and sends them to virtueller-stundenplan.org to sign you in.';

  @override
  String get loginFailed => 'Sign-in failed :/';

  @override
  String get noCalendarEntries => 'No calendar entries for this day';

  @override
  String calendarName(String name) {
    return 'Calendar: $name';
  }

  @override
  String get allDay => 'All day';

  @override
  String get allDayLower => 'all day';

  @override
  String get task => 'Task';

  @override
  String noAppToOpen(String message) {
    return 'No app found to open this: $message';
  }

  @override
  String fileLoadFailed(String error) {
    return 'Could not load file: $error';
  }

  @override
  String get openInIserv => 'Open in IServ';

  @override
  String get taskLoadFailed => 'Could not load task.';

  @override
  String get createdBy => 'Created by';

  @override
  String get start => 'Start';

  @override
  String filesCount(int count) {
    return 'Files ($count)';
  }

  @override
  String get noSubmissionInfo => 'No submission information.';

  @override
  String get nothingSubmitted => 'Nothing submitted yet.';

  @override
  String get submitInIserv => 'Submit in IServ';

  @override
  String get relToday => 'today';

  @override
  String get relTomorrow => 'tomorrow';

  @override
  String get relYesterday => 'yesterday';

  @override
  String relInDays(int days) {
    return 'in $days days';
  }

  @override
  String relDaysAgo(int days) {
    return '$days days ago';
  }

  @override
  String homeworkLoadFailed(String error) {
    return 'Could not load homework: $error';
  }

  @override
  String homeworkSaveFailed(String error) {
    return 'Could not save homework: $error';
  }

  @override
  String homeworkDeleteFailed(String error) {
    return 'Could not delete homework: $error';
  }

  @override
  String get addHomework => 'Add homework';

  @override
  String get noHomeworkForPeriod => 'There is no homework for this period yet.';

  @override
  String get enterHomework => 'Add homework';

  @override
  String get editHomework => 'Edit homework';

  @override
  String get pleaseEnterHomework => 'Please enter the homework';

  @override
  String get homeworkRequired => 'Homework *';

  @override
  String get titleRequired => 'Title *';

  @override
  String get welcomeTitle => 'Welcome to Better Stundenplan';

  @override
  String get featureTimetableTitle => 'Your timetable';

  @override
  String get featureTimetableText =>
      'Sign in with your email and your password from virtueller-stundenplan.org. Substitutions are marked in red.';

  @override
  String get featureHomeworkTitle => 'Homework & exams';

  @override
  String get featureHomeworkText =>
      'Add homework right in a lesson. Optionally sign in to IServ to also see your IServ tasks and exams.';

  @override
  String get featurePrivacyTitle => 'Your data stays with you';

  @override
  String get featurePrivacyText =>
      'Login details are stored encrypted on this device and only sent to the respective school site to sign in. The developer receives no data.';

  @override
  String get unofficialNotice =>
      'Unofficial app from a student project. Not affiliated with BBS Papenburg, the operator of Virtueller Stundenplan or IServ GmbH.';

  @override
  String get getStarted => 'Let\'s go – sign in';

  @override
  String get lookAround => 'Just look around';

  @override
  String get notificationsNotAllowed => 'Notifications are not allowed';

  @override
  String get logoutQuestion => 'Sign out?';

  @override
  String get logoutTimetableText =>
      'Saved login details for the timetable will be deleted.';

  @override
  String get deleteAllQuestion => 'Delete all app data?';

  @override
  String get deleteAllText =>
      'Login details, saved timetables and tasks, your own homework with photos and all settings will be deleted from this device. Your school accounts remain.';

  @override
  String get iservLogoutQuestion => 'Sign out of IServ?';

  @override
  String get iservLogoutText =>
      'Saved IServ tasks and preloaded files will be deleted from the device.';

  @override
  String get iservLoggedOut => 'Signed out of IServ';

  @override
  String get courseGroup => 'Course group';

  @override
  String get courseGroupHint => 'Only shows the courses of your group';

  @override
  String get appearance => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get homeworkReminder => 'Homework reminder';

  @override
  String get enableReminders => 'Enable reminders';

  @override
  String get calendarEntries => 'Calendar events';

  @override
  String get enableCalendarSyncFirst => 'Turn on IServ calendar sync first';

  @override
  String get remind => 'Remind';

  @override
  String get sameDay => 'On the same day';

  @override
  String daysBefore(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days before',
      one: '1 day before',
    );
    return '$_temp0';
  }

  @override
  String reminderTime(String time) {
    return 'Time $time';
  }

  @override
  String get syncWithIservCalendar => 'Sync with IServ calendar';

  @override
  String get preloadFiles => 'Preload task files';

  @override
  String get preloadFilesHint =>
      'Automatically save attachments of current tasks so they open offline too. Turning this off deletes the saved files.';

  @override
  String get iservLogoutButton => 'Sign out of IServ';

  @override
  String get account => 'Account';

  @override
  String get timetableLogoutButton => 'Sign out of timetable';

  @override
  String get privacyLegal => 'Privacy & legal';

  @override
  String get openSourceLicenses => 'Open-source licences';

  @override
  String get deleteAllData => 'Delete all app data';

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String get iservUnreachable => 'IServ unreachable';

  @override
  String iservUnreachableDetail(String error) {
    return 'IServ unreachable: $error';
  }

  @override
  String localHomeworkLoadFailed(String error) {
    return 'Could not load local homework: $error';
  }

  @override
  String get loginFailedCheckCredentials =>
      'Sign-in failed – check your login details';

  @override
  String loginFailedDetail(String error) {
    return 'Sign-in failed: $error';
  }

  @override
  String get deleteTaskQuestion => 'Delete task?';

  @override
  String taskWillBeRemoved(String title) {
    return '\"$title\" will be removed.';
  }

  @override
  String statusSaveFailed(String error) {
    return 'Could not save status: $error';
  }

  @override
  String get iservLogin => 'IServ sign-in';

  @override
  String get iservLoginHint =>
      'Sign in with your IServ account to see your tasks. The app stores account and password encrypted on this device and only sends them to IServ. If confirmation is required, use web sign-in.';

  @override
  String get iservWebLoginButton => 'Sign in in browser / with 2FA';

  @override
  String get iservWebLoginHint =>
      'Sign in to IServ directly and confirm two-factor authentication if needed. The app then takes over the session automatically.';

  @override
  String get iservWebLoginLinuxHint =>
      'A separate browser window opens. Confirm the sign-in there; the app returns automatically.';

  @override
  String get iservWebLoginCheck => 'Check sign-in';

  @override
  String get iservWebLoginWindowFailed => 'Could not open browser window.';

  @override
  String get iservAccountLabel => 'BBS Papenburg IServ account';

  @override
  String get iservAccountHelper => 'The name before the @ is enough.';

  @override
  String get iservDownLocalAvailable =>
      'IServ is currently unreachable. Local tasks remain available.';

  @override
  String get notLoggedInIserv =>
      'Not signed in to IServ – IServ tasks are shown after signing in.';

  @override
  String autoLoginFailed(String error) {
    return 'Automatic sign-in failed: $error';
  }

  @override
  String get upcomingEvents => 'Events (next 2 weeks)';

  @override
  String openTasks(int count) {
    return 'Open tasks ($count)';
  }

  @override
  String get noOpenTasks => 'No open tasks';

  @override
  String pastTasks(int count) {
    return 'Past tasks ($count)';
  }

  @override
  String get lastRequests => 'Last requests:';

  @override
  String get requestLogCopied => 'Request log copied';

  @override
  String get copyLog => 'Copy log';

  @override
  String dueWithDate(String date) {
    return 'Due: $date';
  }

  @override
  String get reopen => 'Reopen';

  @override
  String get markDone => 'Mark as done';

  @override
  String get noDueDate => 'No due date';

  @override
  String get demoIservBrowser =>
      'Demo mode: IServ would open in the browser here, for example to submit files.';

  @override
  String get teacherPhotoHint =>
      'The photo is on the school website. The name is highlighted there.';

  @override
  String get viewPhoto => 'View photo';

  @override
  String get examTomorrow => 'Exam tomorrow';

  @override
  String get reminderChannelName => 'Homework and calendar reminders';

  @override
  String get reminderChannelDescription =>
      'Reminders for homework and calendar entries';

  @override
  String get credentialsStoredEncrypted =>
      'Your login details are stored encrypted on your device.';

  @override
  String get dueLabel => 'Due';

  @override
  String get submission => 'Submission';

  @override
  String get timetableOnly => 'Timetable only';

  @override
  String freeUntilP0LessonsStart(Object p0, Object p1) {
    return 'Free until $p0 · lessons start in period $p1';
  }

  @override
  String periodsP0P1(Object p0, Object p1) {
    return 'Periods $p0+$p1';
  }

  @override
  String periodP0(Object p0) {
    return 'Period $p0';
  }

  @override
  String p0InsteadOfP1(Object p0, Object p1) {
    return '$p0 instead of $p1';
  }

  @override
  String roomChangeP0(Object p0) {
    return 'Room change: $p0';
  }

  @override
  String get signInWithIserv => 'Sign in with IServ';

  @override
  String get setupTimetableTitle => 'Connect your timetable';

  @override
  String get setupTimetableHint =>
      'Sign in with your email and password from virtueller-stundenplan.org.';

  @override
  String get setupIservOptional => 'Sign in';

  @override
  String get setupIservOptionalHint =>
      'This also gives you tasks, exams and the cafeteria. You can sign in later in the settings as well.';

  @override
  String get setupWithoutIserv => 'Continue without IServ';

  @override
  String timeP0(Object p0) {
    return 'Time $p0';
  }

  @override
  String get unlocksTasksExamsAndThe =>
      'Unlocks tasks, exams and the cafeteria.';

  @override
  String versionP0(Object p0) {
    return 'Version $p0';
  }

  @override
  String get signInFailedCheckYour =>
      'Sign-in failed. Check your login details.';

  @override
  String signInFailedP0(Object p0) {
    return 'Sign-in failed: $p0';
  }

  @override
  String get signingInToTheTimetable =>
      'Signing in to the timetable did not work.';

  @override
  String get withIservYouAlsoSee =>
      'With IServ you also see tasks, exams and the cafeteria. Your login details stay encrypted on the device.';

  @override
  String iservUnreachableP0(Object p0) {
    return 'IServ unreachable: $p0';
  }

  @override
  String couldNotLoadLocalHomework(Object p0) {
    return 'Could not load local homework: $p0';
  }

  @override
  String couldNotSaveStatusP0(Object p0) {
    return 'Could not save status: $p0';
  }

  @override
  String automaticSignInFailedP0(Object p0) {
    return 'Automatic sign-in failed: $p0';
  }

  @override
  String get examsNext2Weeks => 'Exams (next 2 weeks)';

  @override
  String examsNext2WeeksP0(Object p0) {
    return 'Exams (next 2 weeks: $p0)';
  }

  @override
  String get noExamsInTheNext => 'No exams in the next 2 weeks';

  @override
  String get otherEvents => 'Other events';

  @override
  String openTasksP0(Object p0) {
    return 'Open tasks ($p0)';
  }

  @override
  String get holidays => 'Holidays';

  @override
  String pastTasksP0(Object p0) {
    return 'Past tasks ($p0)';
  }

  @override
  String inP0Days(Object p0) {
    return 'in $p0 days';
  }

  @override
  String dueP0(Object p0) {
    return 'Due: $p0';
  }

  @override
  String couldNotOpenPhotosP0(Object p0) {
    return 'Could not open photos: $p0';
  }

  @override
  String couldNotSavePhotosP0(Object p0) {
    return 'Could not save photos: $p0';
  }

  @override
  String errorP0(Object p0) {
    return 'Error: $p0';
  }

  @override
  String get onlyTheTimetableWithoutTasks =>
      'Only the timetable, without tasks and cafeteria.';

  @override
  String p0(Object p0) {
    return '$p0';
  }

  @override
  String p0ToP1(Object p0, Object p1) {
    return '$p0 to $p1';
  }

  @override
  String couldNotOpenPicturesP0(Object p0) {
    return 'Could not open pictures: $p0';
  }

  @override
  String get takePhoto => 'Take photo';

  @override
  String get fromGallery => 'From gallery';

  @override
  String get removePicture => 'Remove picture?';

  @override
  String get thePictureWillBeDeleted =>
      'The picture will be deleted from this device.';

  @override
  String get remove => 'Remove';

  @override
  String get event => 'Event';

  @override
  String get edit => 'Edit';

  @override
  String get editedByYouOnlyOn => 'Edited by you, only on this device';

  @override
  String get iservVersion => 'IServ version';

  @override
  String get youClearedTheDescription => 'You cleared the description.';

  @override
  String get thereIsNoDescriptionIn => 'There is no description in IServ.';

  @override
  String get yourPictures => 'Your pictures';

  @override
  String get opening => 'Opening …';

  @override
  String get add => 'Add';

  @override
  String get forExampleAPhotoOf =>
      'For example a photo of the whiteboard or your notes. The pictures stay on this device only.';

  @override
  String get groups => 'Groups';

  @override
  String get category => 'Category';

  @override
  String get setBy => 'Set by';

  @override
  String get startDate => 'Start date';

  @override
  String get dueDate => 'Due date';

  @override
  String get taskStatus => 'Task status';

  @override
  String get removePicture2 => 'Remove picture';

  @override
  String get editDescription => 'Edit description';

  @override
  String get whatWillBeCoveredWhat =>
      'What will be covered? What do you need to bring?';

  @override
  String get tipLinesStartingWithOr =>
      'Tip: lines starting with \"• \" or \"- \" become bullet points. The change stays on this device only; IServ is not changed.';

  @override
  String get week => 'Week';

  @override
  String get cafeteria => 'Cafeteria';

  @override
  String couldNotLoadHomeworkP0(Object p0) {
    return 'Could not load homework: $p0';
  }

  @override
  String couldNotSaveHomeworkP0(Object p0) {
    return 'Could not save homework: $p0';
  }

  @override
  String couldNotDeleteHomeworkP0(Object p0) {
    return 'Could not delete homework: $p0';
  }

  @override
  String get noSubject => 'No subject';

  @override
  String get theCafeteriaCouldNotBe =>
      'The cafeteria could not be loaded. Check your internet connection.';

  @override
  String get bookNowBinding => 'Book now (binding)?';

  @override
  String get book => 'Book';

  @override
  String get reallyCancelTheOrder => 'Really cancel the order?';

  @override
  String get cancelOrder => 'Cancel order';

  @override
  String get legend => 'Legend';

  @override
  String get allergens => 'Allergens';

  @override
  String get additives => 'Additives';

  @override
  String get youNeedYourIservSign =>
      'You need your IServ sign-in for the cafeteria.';

  @override
  String get loadingMenu => 'Loading menu …';

  @override
  String get noData => 'No data.';

  @override
  String offlineAsOfP0(Object p0) {
    return 'Offline – as of $p0';
  }

  @override
  String get iservSignInMissingShowing =>
      'IServ sign-in missing – showing the last saved state.';

  @override
  String get yourOrder => 'Your order';

  @override
  String get yourOrders => 'Your orders';

  @override
  String get thereIsNoMenuAt => 'There is no menu at the moment.';

  @override
  String get noQrCodeAvailable => 'No QR code available.';

  @override
  String get vegetarian => 'Vegetarian';

  @override
  String get ordered => 'Ordered';

  @override
  String get signingInToIserv => 'Signing in to IServ…';

  @override
  String get signingInOnLinuxNeeds =>
      'Signing in on Linux needs WebKitGTK (package libwebkit2gtk-4.1-0).';

  @override
  String get signingInTookTooLong =>
      'Signing in took too long. Check your internet connection and try again.';

  @override
  String get signingInGotStuck => 'Signing in got stuck.';

  @override
  String get timetable2 => 'Timetable…';

  @override
  String get consent => 'Consent…';

  @override
  String get theTimetableDidNotAccept =>
      'The timetable did not accept the sign-in.';

  @override
  String get iservRejectedTheUsernameOr =>
      'IServ rejected the username or password.';

  @override
  String get checkingCode => 'Checking code…';

  @override
  String get signInOnceWithYour =>
      'Sign in once with your IServ account. The app then signs you in automatically to the timetable, IServ and the cafeteria.';

  @override
  String get iservUsername => 'IServ username';

  @override
  String get signingInDidNotWork => 'Signing in did not work.';

  @override
  String get verificationCode => 'Verification code';

  @override
  String get theCodeDidNotMatch =>
      'The code did not match. Enter the current code from your authenticator app.';

  @override
  String get iservAsksForTheCode =>
      'IServ asks for the code from your authenticator app.';

  @override
  String get code => 'Code';

  @override
  String get next => 'Next';

  @override
  String get signInFailedAreYour =>
      'Sign-in failed. Are your email and password correct?';

  @override
  String get all => 'All';

  @override
  String get notificationsAreNotAllowedYou =>
      'Notifications are not allowed. You can turn them on later in the settings.';

  @override
  String get back => 'Back';

  @override
  String stepP0OfP1(Object p0, Object p1) {
    return 'Step $p0 of $p1';
  }

  @override
  String get letSGo => 'Let\'s go';

  @override
  String get toTheTimetable => 'To the timetable';

  @override
  String get skip => 'Skip';

  @override
  String get yourTimetableWithSubstitutionsHomework =>
      'Your timetable with substitutions, homework and exams in one place. Setting up takes a minute.';

  @override
  String get youSeeSubstitutionsAndCancellations =>
      'You see substitutions and cancellations right away, marked in red.';

  @override
  String get youAddHomeworkRightIn =>
      'You add homework right in the lesson. With IServ, tasks and exams are added.';

  @override
  String get loginDetailsStayEncryptedOn =>
      'Login details stay encrypted on this device. The developer receives no data.';

  @override
  String get signedIn => 'Signed in';

  @override
  String get yourTimetableIsConnected => 'Your timetable is connected.';

  @override
  String get signInWithYourEmail =>
      'Sign in with your email and password from virtueller-stundenplan.org. Tasks, exams and the cafeteria are then off.';

  @override
  String get pleaseEnterYourEmailAddress => 'Please enter your email address';

  @override
  String get studentCode => 'Password';

  @override
  String get pleaseEnterYourStudentCode => 'Please enter your password';

  @override
  String get whenYouTapSignIn =>
      'When you tap \"Sign in\", the app stores your email and password encrypted on this device and sends them to virtueller-stundenplan.org to sign you in.';

  @override
  String get examsInYourTimetable => 'IServ Calendar & Tasks';

  @override
  String get theAppCanShowEvents =>
      'The app can sync your IServ calendar and tasks and show them directly in the timetable.';

  @override
  String get syncWithIservCalendar2 => 'Sync IServ calendar & tasks';

  @override
  String get yourCourseGroup => 'Your course group';

  @override
  String get isYourClassSplitInto =>
      'Is your class split into group A and B? Then the app only shows the lessons of your group.';

  @override
  String groupP0(Object p0) {
    return 'Group $p0';
  }

  @override
  String get allShowsAllLessonsIncluding =>
      '\"All\" shows all lessons, including those of the other group.';

  @override
  String get reminders => 'Reminders';

  @override
  String get theAppRemindsYouThe =>
      'The app reminds you the day before about homework and events. For this it needs permission to send notifications.';

  @override
  String get turnOnReminders => 'Turn on reminders';

  @override
  String get time => 'Time';

  @override
  String get homeScreenWidget => 'Home screen widget';

  @override
  String get theWidgetShowsYourNext =>
      'The widget shows your next lessons without opening the app.';

  @override
  String get addWidget => 'Add widget';

  @override
  String get touchAndHoldAnEmpty =>
      'Touch and hold an empty spot on the home screen, tap \"Widgets\" and choose Better Stundenplan.';

  @override
  String get done => 'Done!';

  @override
  String get everythingCanBeChangedLater =>
      'Everything can be changed later in the settings.';

  @override
  String get couldNotOpenTheBrowser => 'Could not open the browser';

  @override
  String get signInOnceWithYour2 =>
      'Sign in once with your IServ account. This connects the timetable, tasks, exams and cafeteria. Account and password stay encrypted on the device and are only sent to IServ and the timetable.';

  @override
  String groupNameSingle(String group) {
    return 'group $group';
  }

  @override
  String groupNamesMany(String groups, String last) {
    return 'groups $groups and $last';
  }

  @override
  String groupsInTimetable(String names) {
    return 'Your timetable has $names. Which one is yours? Then the app only shows your lessons.';
  }

  @override
  String untilDate(String date) {
    return 'until $date';
  }
}
