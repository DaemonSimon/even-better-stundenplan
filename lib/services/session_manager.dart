import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

import 'demo_mode.dart';
import 'http_timeout.dart';
import 'school_account.dart';
import 'secure_storage.dart';

/// Verwaltet Anmeldung, Sitzung und Abmeldung gegenüber virtueller-stundenplan.org.
class SessionManager extends ChangeNotifier {
  SessionManager({required CredentialStorage storage, http.Client? client})
    : _storage = storage,
      _client = client ?? DemoAwareClient();

  final CredentialStorage _storage;
  final http.Client _client;

  static const String _baseLoginUrl =
      'https://virtueller-stundenplan.org/index.php';

  bool _isLoggedIn = false;
  String? _sessionId;

  bool get isLoggedIn => _isLoggedIn;

  String? get sessionId => _sessionId;

  /// Übernimmt die gespeicherte Sitzung ohne Netzwerk-Anfrage, damit die
  /// App sofort starten kann. Ob sie noch gültig ist, prüft die Startseite
  /// gleich danach mit [checkAuthentication].
  Future<void> restoreSession() async {
    final storedSessionId = await _storage.getSessionId();
    final hasSession = storedSessionId != null && storedSessionId.isNotEmpty;
    _sessionId = hasSession ? storedSessionId : null;
    _setLoggedIn(hasSession);
  }

  /// Prüft, ob die gespeicherte Sitzung noch gültig ist.
  /// Eine gültige Sitzung liefert die Stundenplan-Seite; abgelaufene
  /// Sitzungen werden per Redirect zur Login-Seite geschickt.
  Future<bool> checkAuthentication({bool diagnostics = false}) async {
    final storedSessionId = await _storage.getSessionId();
    if (storedSessionId == null || storedSessionId.isEmpty) {
      _setLoggedIn(false);
      _sessionId = null;
      return false;
    }

    // Beliebiges Datum: entscheidend ist nur, ob ein Redirect kommt.
    // Bewusst dieselbe Seite wie der Wochen-Abruf (page-5): Ein Aufruf von
    // page2 (Klassenbuch) stellt die Ansicht der Sitzung um, danach liefert
    // page-5 keine Vertretungs-Markierung (<del>Original</del> + Vertreter)
    // mehr und der Vertreter erscheint als regulärer Lehrer.
    final checkUrl =
        'https://virtueller-stundenplan.org/page-5/index.php'
        '?KlaBuDatum=${DateFormat('dd.MM.yyyy').format(DateTime.now())}&RES=';

    try {
      final request = http.Request('GET', Uri.parse(checkUrl));
      request.followRedirects = false;
      request.headers['Cookie'] = cookieHeaderFor(storedSessionId);
      request.headers['User-Agent'] = kUserAgent;
      final response = await _client.send(request).timeout(kHttpTimeout);

      final valid = !response.isRedirect;
      if (diagnostics) {
        debugPrint(
          'MsLogin check: status=${response.statusCode} '
          'location=${response.headers['location']} '
          'cookies=${cookieNames(storedSessionId)} valid=$valid',
        );
      }
      _sessionId = valid ? storedSessionId : null;
      _setLoggedIn(valid);
      return valid;
    } catch (e) {
      if (diagnostics) debugPrint('MsLogin check: Fehler $e');
      // Offline/Netzwerkfehler: Gültigkeit unbekannt. Die gespeicherte
      // Sitzung behalten, damit der Cache angezeigt wird statt auf die
      // Login-Seite zu springen – ist sie abgelaufen, meldet das
      // Repository beim nächsten Abruf AuthExpired und meldet still neu an.
      _sessionId = storedSessionId;
      _setLoggedIn(true);
      return true;
    }
  }

  /// Meldet mit E-Mail und Passwort an.
  /// Zugangsdaten werden optional gespeichert, damit eine erneute Anmeldung
  /// ohne erneute Eingabe möglich ist.
  Future<bool> login({
    required String email,
    required String password,
    bool saveCredentials = true,
  }) async {
    try {
      if (DemoMode.isDemoLogin(email, password)) {
        await DemoMode.enter();
      } else {
        await DemoMode.leave();
      }
      final newSessionId = await _authenticate(email, password);
      if (newSessionId == null) {
        _setLoggedIn(false);
        return false;
      }

      await _storage.saveSessionId(newSessionId);
      if (saveCredentials) {
        await _storage.saveCredentials(email: email, password: password);
      }
      _sessionId = newSessionId;
      SchoolAccount.update(email);
      _setLoggedIn(true);
      return true;
    } catch (_) {
      _setLoggedIn(false);
      return false;
    }
  }

  /// Übernimmt eine PHPSESSID oder einen Cookie-Header aus der Web-Anmeldung (Microsoft/IServ) und
  /// prüft sie. Bei ungültiger Sitzung wird sie wieder verworfen.
  Future<bool> loginWithSessionId(String sessionId) async {
    if (sessionId.isEmpty) return false;
    await DemoMode.leave();
    await _storage.saveSessionId(sessionId);
    final valid = await checkAuthentication(diagnostics: true);
    if (!valid) await _storage.clear();
    return valid;
  }

  /// Versucht, sich mit den gespeicherten Zugangsdaten erneut anzumelden.
  Future<bool> tryReAuthenticate() async {
    final email = await _storage.getEmail();
    final password = await _storage.getPassword();
    if (email == null ||
        email.isEmpty ||
        password == null ||
        password.isEmpty) {
      return false;
    }
    return login(email: email, password: password, saveCredentials: false);
  }

  /// Meldet ab und entfernt alle gespeicherten Zugangsdaten.
  Future<void> logout() async {
    await DemoMode.leave();
    await _storage.clear();
    SchoolAccount.update(null);
    _sessionId = null;
    _setLoggedIn(false);
  }

  /// Führt den Login-Request aus und extrahiert die Sitzungs-ID.
  Future<String?> _authenticate(String email, String password) async {
    final request = http.Request('POST', Uri.parse(_baseLoginUrl));
    request.followRedirects = true;

    final encodedBody = {
      'MAIL': Uri.encodeComponent(email),
      'SCHUELERCODE': Uri.encodeComponent(password),
      'formAction': 'login',
      'formName': 'stacks_in_368_page1',
    };
    request.body = encodedBody.entries
        .map((e) => '${e.key}=${e.value}')
        .join('&');
    request.headers['Content-Type'] = 'application/x-www-form-urlencoded';
    request.headers['User-Agent'] = kUserAgent;

    final response = await _client.send(request).timeout(kHttpTimeout);

    // Bei falschen Zugangsdaten liefert der Server einen Redirect auf die
    // Basis-URL; dann ist kein Set-Cookie zu erwarten.
    if (response.headers.containsValue(
      'https://virtueller-stundenplan.org:443/',
    )) {
      return null;
    }

    final setCookieHeader = response.headers['set-cookie'];
    if (setCookieHeader == null) return null;
    final cookies = setCookieHeader.split(',');
    for (final cookie in cookies) {
      if (cookie.trim().startsWith('PHPSESSID=')) {
        return cookie.split(';')[0].split('=')[1];
      }
    }
    return null;
  }

  void _setLoggedIn(bool value) {
    if (_isLoggedIn != value) {
      _isLoggedIn = value;
      notifyListeners();
    }
  }
}
