import 'package:flutter/foundation.dart';

/// Ist der Stundenplan mit einer Adresse der BBS Papenburg angemeldet?
/// Nur dann verlinkt die App Lehrkräfte auf die Kollegiumsseite der Schule.
class SchoolAccount {
  SchoolAccount._();

  static final ValueNotifier<bool> active = ValueNotifier(false);

  static final RegExp _schoolMail = RegExp(
    r'@bbs-papenburg\.(eu|de)$',
    caseSensitive: false,
  );

  static bool matches(String? email) =>
      _schoolMail.hasMatch(email?.trim() ?? '');

  static void update(String? email) => active.value = matches(email);
}
