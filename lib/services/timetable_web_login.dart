import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import 'http_timeout.dart';
import 'linux_web_view.dart';
import 'microsoft_login.dart';

/// Was nach einer geladenen Seite zu tun ist.
enum LoginFlowAction {
  /// Weiter warten, die nächste Seite kommt.
  wait,

  /// Angemeldet: die Sitzung kann gelesen werden.
  done,

  /// Hängt: die Anmeldung ist fehlgeschlagen.
  manual,

  /// IServ will einen Zwei-Faktor-Code.
  needsCode,

  /// IServ hat Benutzername/Passwort abgelehnt.
  rejected,
}

/// Die automatischen Schritte der Anmeldung (Stundenplan -> Microsoft ->
/// IServ -> Stundenplan), unabhängig davon, ob die Web-Ansicht sichtbar ist.
/// Das Passwort bleibt nur im Speicher und wird nie geloggt.
class AutoLoginFlow {
  AutoLoginFlow({
    this.user,
    this.password,
    required this.loadUrl,
    required this.evaluate,
  });

  String? user;
  String? password;
  final void Function(Uri url) loadUrl;
  final Future<dynamic> Function(String script) evaluate;

  bool _redirected = false;
  // Versuche pro Schritt UND Seite: Microsoft zeigt z. B. "Continue" und
  // "Angemeldet bleiben?" nacheinander, beides als derselbe Schritt.
  final Map<String, int> _attempts = {};
  final Map<String, DateTime> _lastAttempt = {};
  static const _maxAttempts = 4;

  /// Microsoft meldet dieselbe Seite oft mehrmals pro Sekunde als geladen;
  /// das zählt als ein Versuch.
  static const _sameLoadWindow = Duration(seconds: 2);

  /// Für Tests ersetzbar.
  DateTime Function() now = DateTime.now;

  /// Der Schritt der zuletzt gemeldeten Seite.
  LoginStep step = LoginStep.unknown;

  bool get hasCredentials =>
      user != null && user!.isNotEmpty && password != null;

  /// [auto] = false: nur zur Microsoft-Seite weiterleiten, sonst nichts tun.
  Future<LoginFlowAction> onPage(
    Uri url,
    String html, {
    bool auto = true,
  }) async {
    step = detectLoginStep(url, html);
    if (step == LoginStep.timetableLogin && !_redirected) {
      final authorize = extractMicrosoftAuthorizeUrl(html, url)!;
      _redirected = true;
      loadUrl(withLoginHints(authorize, user));
      return LoginFlowAction.wait;
    }
    if (step == LoginStep.done) return LoginFlowAction.done;
    if (!auto || !hasCredentials) return LoginFlowAction.wait;
    if (step == LoginStep.iservTwoFactor) return LoginFlowAction.needsCode;

    final key = '$step|${url.host}${url.path}';
    final last = _lastAttempt[key];
    final t = now();
    if (last != null && t.difference(last) < _sameLoadWindow) {
      return LoginFlowAction.wait;
    }
    _lastAttempt[key] = t;
    final tries = _attempts.update(key, (v) => v + 1, ifAbsent: () => 1);
    // Login-Formular kommt wieder: Passwort falsch. Nicht noch einmal
    // probieren, sonst sperrt IServ das Konto.
    if (step == LoginStep.iservLogin && tries > 1) {
      return LoginFlowAction.rejected;
    }
    if (tries > _maxAttempts) return LoginFlowAction.manual;
    final account = user!.contains('@') ? user! : '$user@$schoolDomain';
    final script = loginStepScript(
      step,
      microsoftUser: account,
      iservUser: user,
      iservPassword: password,
    );
    // Ohne Skript (z. B. Microsoft-Zwischenseiten, die sich selbst
    // weiterleiten) warten; hängt es wirklich, greift die Zeitüberschreitung.
    if (script == null) return LoginFlowAction.wait;
    final result = await evaluate(script);
    if ((step == LoginStep.timetableAuthorize ||
            step == LoginStep.iservConsent) &&
        '$result'.startsWith('count:')) {
      return LoginFlowAction.manual;
    }
    return LoginFlowAction.wait;
  }
}

/// Liest die Cookies des Stundenplans aus der Web-Ansicht als Cookie-Header,
/// oder null.
Future<String?> readTimetableCookieHeader() async {
  const hosts = [
    'https://virtueller-stundenplan.org/',
    'https://Virtueller-Stundenplan.org/',
    'https://www.virtueller-stundenplan.org/',
  ];
  final all = <({String name, String value})>[];
  for (final h in hosts) {
    if (LinuxWebView.supported) {
      all.addAll(await LinuxWebView.getCookies(h));
      continue;
    }
    final list = await CookieManager.instance().getCookies(url: WebUri(h));
    for (final c in list) {
      all.add((name: c.name, value: '${c.value}'));
    }
  }
  final header = buildCookieHeader(all);
  return header.isEmpty ? null : header;
}

/// Meldet ohne sichtbare Oberfläche an und liefert den Cookie-Header der
/// neuen Sitzung, oder null bei Fehler/Zeitüberschreitung.
typedef HeadlessLoginRunner =
    Future<String?> Function(String user, String password);

const Duration kHeadlessLoginTimeout = Duration(seconds: 45);

/// Standard-Runner: [HeadlessInAppWebView] mit denselben Schritten wie die
/// sichtbare Anmeldeseite.
Future<String?> runHeadlessTimetableLogin(
  String user,
  String password, {
  Duration timeout = kHeadlessLoginTimeout,
}) async {
  if (LinuxWebView.supported) {
    return _runLinuxHeadlessLogin(user, password, timeout);
  }
  final done = Completer<String?>();
  InAppWebViewController? controller;
  late final AutoLoginFlow flow;
  flow = AutoLoginFlow(
    user: user,
    password: password,
    loadUrl: (url) =>
        controller?.loadUrl(urlRequest: URLRequest(url: WebUri.uri(url))),
    evaluate: (script) async => controller?.evaluateJavascript(source: script),
  );
  final view = HeadlessInAppWebView(
    initialUrlRequest: URLRequest(url: WebUri(timetableLoginUrl)),
    initialSettings: InAppWebViewSettings(
      javaScriptEnabled: true,
      userAgent: kBrowserUserAgent,
    ),
    onWebViewCreated: (c) => controller = c,
    onLoadStop: (c, url) async {
      if (url == null || done.isCompleted) return;
      try {
        final html = await c.getHtml() ?? '';
        final action = await flow.onPage(Uri.parse(url.toString()), html);
        if (done.isCompleted) return;
        if (action == LoginFlowAction.done) {
          done.complete(await readTimetableCookieHeader());
        } else if (action != LoginFlowAction.wait) {
          // Hängt, Code nötig oder Passwort abgelehnt: still aufgeben, die
          // App fragt dann sichtbar nach.
          done.complete(null);
        }
      } catch (e) {
        debugPrint('MsLogin headless: Fehler $e');
        if (!done.isCompleted) done.complete(null);
      }
    },
  );
  try {
    await view.run();
    return await done.future.timeout(timeout, onTimeout: () => null);
  } catch (_) {
    return null;
  } finally {
    try {
      await view.dispose();
    } catch (_) {}
  }
}

/// Linux: dieselben Schritte mit dem WebKitGTK-Browser (siehe
/// [LinuxWebView]), da es flutter_inappwebview dort nicht gibt.
Future<String?> _runLinuxHeadlessLogin(
  String user,
  String password,
  Duration timeout,
) async {
  final done = Completer<String?>();
  LinuxWebView? view;
  try {
    view = await LinuxWebView.create(userAgent: kBrowserUserAgent);
    final browser = view;
    final flow = AutoLoginFlow(
      user: user,
      password: password,
      loadUrl: browser.loadUrl,
      evaluate: browser.evaluate,
    );
    browser.onLoadStop = (url) async {
      if (done.isCompleted) return;
      try {
        final html = await browser.getHtml();
        final action = await flow.onPage(url, html);
        if (done.isCompleted) return;
        if (action == LoginFlowAction.done) {
          done.complete(await readTimetableCookieHeader());
        } else if (action != LoginFlowAction.wait) {
          done.complete(null);
        }
      } catch (e) {
        debugPrint('MsLogin headless (Linux): Fehler $e');
        if (!done.isCompleted) done.complete(null);
      }
    };
    await browser.loadUrl(Uri.parse(timetableLoginUrl));
    return await done.future.timeout(timeout, onTimeout: () => null);
  } catch (e) {
    debugPrint('MsLogin headless (Linux): $e');
    return null;
  } finally {
    await view?.dispose();
  }
}
