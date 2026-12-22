import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

/// Läuft vor allen Tests: Das Testgerät ist auf Deutsch eingestellt, so wie
/// die meisten Nutzer der App. Tests für andere Gerätesprachen setzen
/// `platformDispatcher.localesTestValue` selbst.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  binding.platformDispatcher.localesTestValue = const [Locale('de', 'DE')];
  binding.platformDispatcher.localeTestValue = const Locale('de', 'DE');
  // Datumsformate wie auf einem deutschen Gerät ("Mittwoch, 9. Dezember").
  await initializeDateFormatting();
  Intl.defaultLocale = 'de_DE';
  await testMain();
}
