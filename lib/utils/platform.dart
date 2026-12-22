import 'package:flutter/foundation.dart';

/// Linux, Windows oder macOS. Dort gibt es keine Custom Tabs und kein
/// open_filex – Seiten öffnet der normale Browser, Dateien das
/// Standardprogramm des Systems.
///
/// Über [defaultTargetPlatform] statt dart:io: entspricht in der App dem
/// echten System und lässt sich in Tests festlegen (dort standardmäßig
/// Android, auch wenn die Tests unter Linux laufen).
bool get isDesktop =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS);

bool get isLinuxDesktop =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;
