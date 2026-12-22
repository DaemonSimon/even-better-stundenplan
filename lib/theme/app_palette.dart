import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-eigene Flächen- und Textfarben, je nach Hell-/Dunkelmodus.
///
/// Die dunkle Variante entspricht dem ursprünglichen, flachen Design
/// (Regel 1); die helle Variante ist dazu passend abgeleitet.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.card,
    required this.cardSelected,
    required this.onCard,
    required this.muted,
    required this.exam,
    required this.substitute,
    required this.replacement,
  });

  /// App-Hintergrund.
  final Color background;

  /// Karten-Hintergrund.
  final Color card;

  /// Hervorgehobene Fläche auf einer Karte (z. B. gewähltes Segment).
  final Color cardSelected;

  /// Haupt-Textfarbe auf Karten und Hintergrund.
  final Color onCard;

  /// Gedämpfte Textfarbe (Lehrkraft, Raum, Hinweise).
  final Color muted;

  /// Kartenhintergrund bei einer Klausur.
  final Color exam;

  /// Rot für Vertretungen.
  final Color substitute;

  /// Orange für Ersatz-Lehrkräfte und Raumänderungen.
  final Color replacement;

  static const dark = AppPalette(
    background: Color(0xFF1C1C22),
    card: Color(0xFF323642),
    cardSelected: Color(0xFF4A4F5E),
    onCard: Color(0xFFFFFFFF),
    muted: Color(0xFF9AA0AC),
    exam: Color(0xFF6B1A1F),
    substitute: Color(0xFFF23838),
    replacement: Color(0xFFFF9F1C),
  );

  static const light = AppPalette(
    background: Color(0xFFF6F4F0),
    card: Color(0xFFE8E5DF),
    cardSelected: Color(0xFFCFCAC1),
    onCard: Color(0xFF1C1C22),
    muted: Color(0xFF5C6170),
    exam: Color(0xFFF5D0D2),
    substitute: Color(0xFFD32F2F),
    replacement: Color(0xFFC25E00),
  );

  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>() ??
      (Theme.of(context).brightness == Brightness.dark ? dark : light);

  @override
  AppPalette copyWith({
    Color? background,
    Color? card,
    Color? cardSelected,
    Color? onCard,
    Color? muted,
    Color? exam,
    Color? substitute,
    Color? replacement,
  }) => AppPalette(
    background: background ?? this.background,
    card: card ?? this.card,
    cardSelected: cardSelected ?? this.cardSelected,
    onCard: onCard ?? this.onCard,
    muted: muted ?? this.muted,
    exam: exam ?? this.exam,
    substitute: substitute ?? this.substitute,
    replacement: replacement ?? this.replacement,
  );

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      card: Color.lerp(card, other.card, t)!,
      cardSelected: Color.lerp(cardSelected, other.cardSelected, t)!,
      onCard: Color.lerp(onCard, other.onCard, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      exam: Color.lerp(exam, other.exam, t)!,
      substitute: Color.lerp(substitute, other.substitute, t)!,
      replacement: Color.lerp(replacement, other.replacement, t)!,
    );
  }
}

/// Speichert die gewählte Darstellung (System / Hell / Dunkel).
class ThemeModeStore {
  ThemeModeStore._();

  static const _key = 'theme_mode';

  static final ValueNotifier<ThemeMode> mode = ValueNotifier(ThemeMode.system);

  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      mode.value = switch (prefs.getString(_key)) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
    } catch (error) {
      debugPrint('Darstellung konnte nicht geladen werden: $error');
    }
  }

  static Future<void> set(ThemeMode value) async {
    mode.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, value.name);
  }
}
