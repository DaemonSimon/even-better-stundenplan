import 'dart:ui' show FlutterView;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Ab dieser kürzesten Bildschirmseite (in dp) gilt ein Gerät als Tablet
/// bzw. aufgeklapptes Foldable. Android 16 ignoriert dort Ausrichtungs-
/// sperren und erlaubt jede Fenstergröße.
const double kLargeScreenShortestSide = 600;

bool _isLargeScreen(FlutterView view) =>
    view.physicalSize.shortestSide / view.devicePixelRatio >=
    kLargeScreenShortestSide;

/// Standard-Ausrichtung der App: Hochformat auf Handys, frei auf großen
/// Bildschirmen.
Future<void> applyDefaultOrientation() {
  final views = WidgetsBinding.instance.platformDispatcher.views;
  final large = views.isNotEmpty && _isLargeScreen(views.first);
  return SystemChrome.setPreferredOrientations(
    large ? const [] : const [DeviceOrientation.portraitUp],
  );
}

/// Begrenzt die App auf Tablets, aufgeklappten Foldables und in breiten
/// Fenstern auf eine lesbare Breite. Die Seiten sind für Handybreite gebaut
/// und sähen sonst auseinandergezogen aus.
///
/// Passt auch [MediaQuery] an, damit Seiten, die mit der Bildschirmbreite
/// rechnen, die schmale Breite sehen.
class MaxWidthFrame extends StatelessWidget {
  const MaxWidthFrame({super.key, required this.child, this.maxWidth = 640});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // Handys im Querformat (z. B. im Bildbetrachter) bleiben unverändert.
    if (media.size.shortestSide < kLargeScreenShortestSide ||
        media.size.width <= maxWidth) {
      return child;
    }
    final narrow = media
        .removePadding(removeLeft: true, removeRight: true)
        .removeViewPadding(removeLeft: true, removeRight: true)
        .copyWith(size: Size(maxWidth, media.size.height));
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Center(
        child: SizedBox(
          width: maxWidth,
          child: MediaQuery(data: narrow, child: child),
        ),
      ),
    );
  }
}
