import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

/// Kurzer Zugriff auf die übersetzten Texte: `context.l10n.settings`.
///
/// Registriert eine Abhängigkeit – Widgets bauen sich beim Sprachwechsel
/// sofort neu.
extension L10nContext on BuildContext {
  AppLocalizations get l10n =>
      Localizations.of<AppLocalizations>(this, AppLocalizations) ??
      // Ohne App-Umgebung (z. B. einzelne Widgets in Tests): Deutsch, die
      // ursprüngliche Sprache der App.
      lookupAppLocalizations(const Locale('de'));
}

/// Unterstützte App-Sprachen. Englisch zuerst: Ist das Gerät auf einer
/// anderen Sprache eingestellt, startet die App auf Englisch.
const List<Locale> kAppLocales = [Locale('en'), Locale('de')];

/// Gewählte App-Sprache: `null` = wie das Gerät, sonst 'de' oder 'en'.
class LocaleStore {
  LocaleStore._();

  static const _key = 'app_language';

  static final ValueNotifier<String?> language = ValueNotifier(null);

  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString(_key);
      language.value = _isSupported(stored) ? stored : null;
    } catch (error) {
      debugPrint('Sprache konnte nicht geladen werden: $error');
    }
  }

  /// [code] `null` = Gerätesprache.
  static Future<void> set(String? code) async {
    language.value = _isSupported(code) ? code : null;
    final prefs = await SharedPreferences.getInstance();
    if (language.value == null) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, language.value!);
    }
  }

  static bool _isSupported(String? code) =>
      code != null && kAppLocales.any((l) => l.languageCode == code);

  /// Sprache des Geräts, sofern die App sie anbietet, sonst Englisch.
  static Locale get deviceLocale {
    for (final locale in _platformLocales) {
      if (_isSupported(locale.languageCode)) {
        return Locale(locale.languageCode);
      }
    }
    return kAppLocales.first;
  }

  /// Gerätesprachen. Über WidgetsBinding, wenn vorhanden (dort lassen sie
  /// sich in Tests festlegen), sonst direkt vom System – etwa in
  /// Hintergrundaufgaben ohne initialisierte Widgets.
  static List<Locale> get _platformLocales {
    try {
      return WidgetsBinding.instance.platformDispatcher.locales;
    } catch (_) {
      return PlatformDispatcher.instance.locales;
    }
  }

  /// Die tatsächlich verwendete Sprache.
  static Locale get effectiveLocale =>
      language.value == null ? deviceLocale : Locale(language.value!);

  /// Für Datumsformate (`Intl.defaultLocale`): de -> de_DE, en -> en.
  static String intlLocaleFor(Locale locale) =>
      locale.languageCode == 'de' ? 'de_DE' : 'en';
}

/// Texte für Stellen ohne BuildContext (Benachrichtigungen, Hilfsklassen).
class L10n {
  L10n._();

  static AppLocalizations get current =>
      lookupAppLocalizations(LocaleStore.effectiveLocale);

  /// Datumsformate passend zur aktuellen App-Sprache.
  static void applyIntlLocale(Locale locale) {
    Intl.defaultLocale = LocaleStore.intlLocaleFor(locale);
  }
}
