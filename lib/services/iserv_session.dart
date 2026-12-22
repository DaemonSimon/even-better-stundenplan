import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:html/parser.dart' as html;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'demo_mode.dart';
import 'http_timeout.dart';

/// Fehler bei der Kommunikation mit IServ.
/// Domain der IServ-Accounts der Schule.
const String kIservMailDomain = 'bbs-papenburg.eu';

/// Account-Name, wie IServ ihn erwartet: "max.mustermann@bbs-papenburg.eu"
/// wird zu "max.mustermann". IServ lehnt die Anmeldung mit der ganzen
/// Adresse ab. Andere Adressen bleiben, wie sie sind.
String iservAccountName(String input) {
  final account = input.trim();
  final suffix = '@$kIservMailDomain';
  if (account.toLowerCase().endsWith(suffix)) {
    return account.substring(0, account.length - suffix.length);
  }
  return account;
}

class IservException implements Exception {
  const IservException(this.message);

  final String message;

  @override
  String toString() => message;
}

class IservLoginException extends IservException {
  const IservLoginException(super.message);
}

/// Verschlüsselte Ablage der IServ-Zugangsdaten (Android Keystore),
/// damit die App sich nach Ablauf der Session still neu anmelden kann.
class IservCredentialStore {
  IservCredentialStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _userKey = 'iserv_username';
  static const _passwordKey = 'iserv_password';

  Future<({String username, String password})?> read() async {
    try {
      final user = await _storage.read(key: _userKey);
      final password = await _storage.read(key: _passwordKey);
      if (user == null || user.isEmpty || password == null) return null;
      return (username: user, password: password);
    } catch (_) {
      return null; // z. B. in Tests ohne Plugin
    }
  }

  Future<void> save(String username, String password) async {
    try {
      await _storage.write(key: _userKey, value: username);
      await _storage.write(key: _passwordKey, value: password);
    } catch (_) {}
  }

  Future<void> clear() async {
    try {
      await _storage.delete(key: _userKey);
      await _storage.delete(key: _passwordKey);
    } catch (_) {}
  }
}

/// Cookie-basierte IServ-Session direkt in der App.
///
/// Der Login folgt den Redirects manuell, sammelt dabei die Session-Cookies
/// (Set-Cookie-Header) und schickt sie bei jedem Folge-Request mit.
/// Die Cookies werden in SharedPreferences gespeichert, damit die Session
/// einen App-Neustart überlebt – nach jeder Anfrage, weil IServ die
/// Cookies während der Nutzung erneuert. Mehrere Instanzen (Kalender,
/// Aufgaben) lesen vor jeder Anfrage den neuesten gespeicherten Stand,
/// damit keine die erneuerten Cookies einer anderen mit alten überschreibt.
///
/// Ist die Session trotzdem abgelaufen, meldet [ensureAuthenticated] mit
/// den gespeicherten Zugangsdaten still neu an.
///
/// Unterstützt sowohl ältere IServ-Versionen mit CSRF-`_token` als auch
/// neuere (OAuth2-/`/iserv/auth/login`-basiert) ohne Token.
class IservSession {
  IservSession({
    http.Client? client,
    this.baseUrl = 'https://bbs-papenburg.eu/iserv',
    IservCredentialStore? credentials,
  }) : _client = client ?? DemoAwareClient(),
       _credentials = credentials ?? IservCredentialStore();

  static const String _prefsKey = 'iserv_cookies';
  static const String _reloginPauseKey = 'iserv_relogin_paused_until';
  static const String _reloginErrorKey = 'iserv_relogin_last_error';

  /// Nach einer abgelehnten stillen Anmeldung so lange warten, bevor es
  /// erneut versucht wird (schützt vor einer Kontosperre bei geändertem
  /// Passwort, gibt aber nach einem Server-Ausfall nicht auf).
  static const Duration reloginPause = Duration(minutes: 30);

  final http.Client _client;
  final String baseUrl;

  final IservCredentialStore _credentials;

  final Map<String, String> _cookies = {};

  /// Diese Instanz nutzt die gespeicherten Cookies (nach [restore]).
  bool _usesStore = false;

  /// Läuft gerade eine stille Neuanmeldung? (nur eine gleichzeitig)
  Future<bool>? _reloginInFlight;

  /// Wird erhöht, wenn sich jemand (z. B. in den Einstellungen) von IServ
  /// abmeldet, damit offene Ansichten ihre Session ebenfalls verwerfen.
  static final ValueNotifier<int> logoutRevision = ValueNotifier(0);

  /// Sind Anmelde-Cookies vorhanden (nach [restore])?
  bool get hasCookies => _cookies.isNotEmpty;

  /// Debug-Log der letzten HTTP-Hops (für Fehleranzeige in der App).
  final List<String> requestLog = [];

  Future<void> restore() async {
    _usesStore = true;
    try {
      final raw = await _readStoredCookies();
      if (raw == null || raw.isEmpty) {
        // Woanders abgemeldet: auch hier keine Cookies mehr verwenden.
        _cookies.clear();
      } else {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        _cookies
          ..clear()
          ..addAll(
            Map.fromEntries(
              data.entries
                  .map((e) => MapEntry(e.key, e.value.toString()))
                  .where(
                    (e) =>
                        e.value.isNotEmpty &&
                        !e.key.contains(';') &&
                        !e.key.contains(',') &&
                        !e.key.contains(' ') &&
                        !e.key.contains('='),
                  ),
            ),
          );
      }
    } catch (_) {
      // Ohne SharedPreferences (Tests) startet die Session leer.
    }
  }

  /// Vor einer Anfrage den neuesten gespeicherten Cookie-Stand laden
  /// (andere Instanzen könnten ihn inzwischen erneuert haben).
  Future<void> _syncFromStore() async {
    if (_usesStore) await restore();
  }

  /// Session-Cookies sind so schützenswert wie ein Passwort und liegen
  /// deshalb verschlüsselt. Ältere Versionen haben sie im Klartext in den
  /// SharedPreferences gespeichert; diese werden hier umgezogen.
  Future<String?> _readStoredCookies() async {
    const storage = FlutterSecureStorage();
    final prefs = await SharedPreferences.getInstance();
    final legacy = prefs.getString(_prefsKey);
    if (legacy == null) return storage.read(key: _prefsKey);
    await storage.write(key: _prefsKey, value: legacy);
    await prefs.remove(_prefsKey);
    return legacy;
  }

  Future<void> _persist() async {
    try {
      await const FlutterSecureStorage().write(
        key: _prefsKey,
        value: jsonEncode(_cookies),
      );
    } catch (_) {
      // Ohne Plugin (Tests) wird nichts gespeichert.
    }
  }

  /// Zugangsdaten für die stille Neuanmeldung merken (z. B. nach einem
  /// Web-Login, bei dem der Nutzer die Felder der App ausgefüllt hat).
  Future<void> saveCredentials(String username, String password) async {
    await _credentials.save(iservAccountName(username), password);
  }

  /// Übernimmt Cookies aus einem echten Browser-Login (2FA/Zustimmung).
  /// Gibt zurück, ob die resultierende IServ-Sitzung gültig ist.
  Future<bool> adoptCookies(
    Iterable<({String name, String value})> cookies,
  ) async {
    for (final c in cookies) {
      final name = c.name.trim();
      final value = c.value.trim();
      if (name.isEmpty ||
          value.isEmpty ||
          name.contains(';') ||
          name.contains(',') ||
          name.contains(' ') ||
          name.contains('=')) {
        continue;
      }
      _cookies[name] = value;
    }
    if (_cookies.isEmpty) return false;
    _usesStore = true;
    await _persist();
    try {
      final ok = await isAuthenticated();
      if (ok) await _resetReloginState();
      return ok;
    } on IservException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> clear() async {
    _reloginInFlight = null;
    _cookies.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefsKey);
      await const FlutterSecureStorage().delete(key: _prefsKey);
    } catch (_) {}
  }

  String _cookieHeader() =>
      _cookies.entries.map((e) => '${e.key}=${e.value}').join('; ');

  Uri _resolve(String path) =>
      path.startsWith('/') ? Uri.parse('$baseUrl$path') : Uri.parse(path);

  Future<http.Response> _request(
    String method,
    Uri uri, {
    Map<String, String>? headers,
    Map<String, String>? form,
  }) async {
    final before = _cookieHeader();
    try {
      return await _requestChain(method, uri, headers: headers, form: form);
    } finally {
      // Erneuerte Cookies sofort sichern, sonst gilt nach einem
      // App-Neustart wieder der alte (abgelaufene) Stand.
      if (_usesStore && _cookieHeader() != before) await _persist();
    }
  }

  Future<http.Response> _requestChain(
    String method,
    Uri uri, {
    Map<String, String>? headers,
    Map<String, String>? form,
  }) async {
    var current = uri;
    var requestMethod = method;
    var requestForm = form;
    for (var i = 0; i < 10; i++) {
      final request = http.Request(requestMethod, current);
      // IServ weist Anfragen ohne Browser-Header mit HTTP 401 ab.
      request.headers['user-agent'] =
          'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 '
          '(KHTML, like Gecko) Chrome/143.0.0.0 Mobile Safari/537.36';
      request.headers['accept'] =
          'text/html,application/xhtml+xml,application/xml;q=0.9,'
          'image/avif,image/webp,*/*;q=0.8';
      request.headers.addAll(headers ?? const {});
      // Session-Cookies nur an den IServ-Host schicken – Redirects auf
      // fremde Hosts dürfen die Session nicht mitbekommen.
      final sameHost = _isIservHost(current);
      if (_cookies.isNotEmpty && sameHost) {
        request.headers['cookie'] = _cookieHeader();
      }
      // Das Formular enthält Passwort bzw. Login-Code: nie an fremde Hosts
      // oder unverschlüsselt weitergeben.
      if (requestForm != null && !sameHost) {
        throw const IservException(
          'Anmeldung abgebrochen: Weiterleitung auf eine fremde Adresse',
        );
      }
      if (requestForm != null) {
        request.headers['content-type'] = 'application/x-www-form-urlencoded';
        request.body = requestForm.entries
            .map(
              (e) =>
                  '${Uri.encodeQueryComponent(e.key)}='
                  '${Uri.encodeQueryComponent(e.value)}',
            )
            .join('&');
      }

      final response = await sendWithTimeout(_client, request);
      if (sameHost) {
        _captureCookies(response.headers['set-cookie']);
      }

      // Ohne Cookie-Werte und Query (enthält OAuth-Codes): Das Protokoll
      // wird bei Fehlern in der App angezeigt und kann kopiert werden.
      requestLog.add(
        '[$i] $requestMethod ${response.statusCode} '
        '${current.host}${current.path}'
        ' | cookie: ${_cookies.keys.join(',')}',
      );
      if (requestLog.length > 20) {
        requestLog.removeAt(0);
      }

      if (_isRedirect(response.statusCode)) {
        final location = response.headers['location'];
        if (location == null) return response;
        current = current.resolve(location);
        // IServ schleppt beim Login POST + Formular durch die 302-Kette
        // innerhalb von /iserv/auth/ (auth/auth -> auth/login -> auth/auth).
        // Außerhalb davon gilt wie im Browser: 301/302/303 -> GET,
        // 307/308 behalten Methode und Formular.
        final targetIsAuth = current.path.contains('/auth/');
        if ((targetIsAuth && requestMethod == 'POST') ||
            response.statusCode == 307 ||
            response.statusCode == 308) {
          requestMethod = method;
          requestForm = form;
        } else {
          requestMethod = 'GET';
          requestForm = null;
        }
        continue;
      }
      // Neuere IServ-Versionen liefern statt HTTP-Redirects eine Seite
      // mit Meta-Refresh (OIDC-Code-Austausch, z. B. auf
      // /iserv/app/authentication/redirect?…&code=…). Der Code-Austausch
      // auf /iserv/app/authentication/redirect funktioniert nur per POST –
      // GET liefert eine Seite, die endlos auf dieselbe URL weiterleitet.
      if (response.statusCode == 200) {
        final metaRefresh = _metaRefreshUrl(response.body);
        if (metaRefresh != null) {
          current = current.resolve(metaRefresh);
          if (current.path.contains('/authentication/redirect')) {
            requestMethod = 'POST';
          } else {
            requestMethod = 'GET';
            requestForm = null;
          }
          continue;
        }
      }
      return response;
    }
    throw const IservException('Zu viele Redirects beim IServ-Abruf');
  }

  /// Aktuelle Session-Cookies (z. B. für die In-App-Ansicht von IServ).
  Map<String, String> get cookies => Map.unmodifiable(_cookies);

  /// Gehört [url] zu diesem IServ (gleicher Host und Schema)?
  bool isIservUrl(String url) {
    final uri = Uri.tryParse(url);
    return uri != null && _isIservHost(uri);
  }

  /// Gleicher Host und gleiches Schema wie [baseUrl].
  bool _isIservHost(Uri uri) {
    final base = Uri.parse(baseUrl);
    return uri.host.toLowerCase() == base.host.toLowerCase() &&
        uri.scheme == base.scheme;
  }

  static bool _isRedirect(int status) =>
      status == 301 ||
      status == 302 ||
      status == 303 ||
      status == 307 ||
      status == 308;

  static final RegExp _metaRefreshTag = RegExp(
    r'''<meta[^>]*http-equiv=["']?refresh["']?[^>]*>''',
    caseSensitive: false,
  );
  static final RegExp _metaRefreshTarget = RegExp(
    r'''url\s*=\s*["']?([^"'>\s]+)''',
    caseSensitive: false,
  );

  /// Liest die Ziel-URL aus einem Meta-Refresh
  /// (`<meta http-equiv="refresh" content="0;url=…">`). HTML-Entities
  /// (z. B. `&amp;`) werden aufgelöst.
  static String? _metaRefreshUrl(String body) {
    final match = _metaRefreshTag.firstMatch(body);
    if (match == null) return null;
    final url = _metaRefreshTarget.firstMatch(match.group(0)!);
    if (url == null) return null;
    final decoded = url.group(1)!.replaceAll('&amp;', '&');
    return decoded.isEmpty ? null : decoded;
  }

  void _captureCookies(String? header) {
    if (header == null || header.isEmpty) return;
    for (final block in _splitCookieBlocks(header)) {
      final eq = block.indexOf('=');
      if (eq <= 0) continue;
      final name = block.substring(0, eq).trim();
      if (_cookieAttributes.contains(name.toLowerCase())) continue;
      var value = block.substring(eq + 1).split(';').first.trim();
      if (value.length >= 2 && value.startsWith('"') && value.endsWith('"')) {
        value = value.substring(1, value.length - 1);
      }
      if (value.isEmpty) continue;
      if (value == 'deleted') {
        _cookies.remove(name);
        continue;
      }
      _cookies[name] = value;
    }
  }

  /// Zerlegt einen Set-Cookie-Header in einzelne Cookie-Blöcke
  /// ("name=value; Attr=…"). Kommas trennen Blöcke, außer innerhalb
  /// eines Expires-Werts ("expires=Fri, 15 Aug 2026 …") oder innerhalb
  /// von Anführungszeichen.
  static List<String> _splitCookieBlocks(String header) {
    final blocks = <String>[];
    var start = 0;
    var inExpiresValue = false;
    var inQuotes = false;
    for (var i = 0; i < header.length; i++) {
      final c = header[i];
      if (inQuotes) {
        if (c == '"') inQuotes = false;
        continue;
      }
      if (c == '"') {
        inQuotes = true;
        continue;
      }
      if (c == ';') {
        inExpiresValue = false;
        continue;
      }
      if (c == ',') {
        if (!inExpiresValue) {
          blocks.add(header.substring(start, i));
          start = i + 1;
        }
        continue;
      }
      if (c == '=') {
        final name = header.substring(start, i).trim().toLowerCase();
        if (name.endsWith('expires') || name.endsWith('max-age')) {
          inExpiresValue = true;
        }
      }
    }
    blocks.add(header.substring(start));
    return blocks;
  }

  static const _cookieAttributes = {
    'path',
    'domain',
    'expires',
    'max-age',
    'secure',
    'httponly',
    'samesite',
    'priority',
  };

  /// Prüft, ob die Session gültig ist: Die IServ-Startseite liefert ohne
  /// gültige Session das Login-Formular, mit gültiger Session die
  /// Dashboard-Seite. Wirft [IservException] bei Netzwerkfehlern.
  Future<bool> isAuthenticated() async {
    await _syncFromStore();
    try {
      final response = await _request('GET', _resolve('/'));
      return response.statusCode == 200 && !_hasLoginForm(response.body);
    } on IservException {
      rethrow;
    } catch (exc) {
      throw IservException('IServ nicht erreichbar: $exc');
    }
  }

  Future<bool> login(String username, String password) async {
    if (username.trim().isEmpty || password.isEmpty) {
      throw const IservLoginException('Benutzername und Passwort erforderlich');
    }
    // Auch gespeicherte Anmeldungen mit ganzer Adresse (bis 1.5.8).
    final account = iservAccountName(username);

    final http.Response page;
    try {
      page = await _request('GET', _resolve('/login'));
    } catch (exc) {
      throw IservException('Login-Seite nicht erreichbar: $exc');
    }
    if (page.statusCode >= 400) {
      throw IservException('Login-Seite lieferte HTTP ${page.statusCode}');
    }

    final doc = html.parse(page.body);
    final tokenInput = doc.querySelector('input[name="_token"]');
    final hasForm = doc.querySelector('input[name="_username"]') != null;
    if (tokenInput == null && !hasForm) {
      throw const IservLoginException(
        'Kein Login-Formular gefunden – Basis-URL prüfen',
      );
    }

    final data = <String, String>{
      '_username': account,
      '_password': password,
      '_remember_me': 'on',
    };
    final token = tokenInput?.attributes['value'];
    if (token != null && token.isNotEmpty) {
      data['_token'] = token;
    }

    // Neuere IServ-Versionen: das Formular postet auf die (finale) URL
    // der Login-Seite, z. B. /iserv/auth/login?_target_path=…
    final loginUrl = page.request?.url ?? _resolve('/login');

    final http.Response response;
    try {
      response = await _request('POST', loginUrl, form: data);
    } on IservLoginException {
      rethrow;
    } catch (exc) {
      // IServ leitet bei falschen Zugangsdaten in eine Endlos-Redirect-
      // Schleife (OIDC: auth/login -> auth/login mit frischem state).
      if (exc.toString().contains('Zu viele Redirects')) {
        throw const IservLoginException(
          'Anmeldung abgelehnt – Zugangsdaten prüfen',
        );
      }
      throw IservException('Anmeldung fehlgeschlagen: $exc');
    }
    if (response.statusCode == 400 ||
        response.statusCode == 401 ||
        response.statusCode == 403) {
      throw const IservLoginException(
        'Anmeldung abgelehnt – Zugangsdaten prüfen',
      );
    }
    if (response.statusCode == 200 && _hasLoginForm(response.body)) {
      throw const IservLoginException(
        'Anmeldung abgelehnt – Zugangsdaten prüfen',
      );
    }
    if (response.statusCode >= 400) {
      throw IservException(
        'Anmeldung fehlgeschlagen: HTTP ${response.statusCode}',
      );
    }

    // Erfolgreich, sobald wir auf einer Seite ohne Login-Formular
    // gelandet sind – NICHT über /tasks prüfen (existiert auf manchen
    // IServ-Versionen nicht und würde einen Erfolg als Fehler melden).
    await _persist();
    // Für die stille Neuanmeldung merken.
    await _credentials.save(account, password);
    await _resetReloginState();
    return true;
  }

  /// Wie [isAuthenticated], meldet bei abgelaufener Session aber mit den
  /// gespeicherten Zugangsdaten still neu an. `false` nur, wenn keine
  /// Zugangsdaten gespeichert sind oder IServ sie ablehnt.
  Future<bool> ensureAuthenticated() async {
    if (await isAuthenticated()) return true;
    return _reloginInFlight ??= _relogin().whenComplete(
      () => _reloginInFlight = null,
    );
  }

  Future<bool> _relogin() async {
    final saved = await _credentials.read();
    if (saved == null) return false;
    final prefs = await _prefs();
    final pausedUntil = prefs?.getInt(_reloginPauseKey) ?? 0;
    if (DateTime.now().millisecondsSinceEpoch < pausedUntil) return false;
    try {
      return await login(saved.username, saved.password);
    } on IservLoginException catch (exc) {
      // Abgelehnt – kann ein geändertes Passwort sein, aber auch ein
      // IServ-Ausfall (Weiterleitungsschleifen, 401/403). Zugangsdaten
      // deshalb behalten und erst nach einer Pause erneut versuchen.
      await _rememberReloginFailure(prefs, exc.message, pause: true);
      return false;
    } on IservException catch (exc) {
      await _rememberReloginFailure(prefs, exc.message, pause: false);
      rethrow;
    }
  }

  static Future<SharedPreferences?> _prefs() async {
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  static Future<void> _rememberReloginFailure(
    SharedPreferences? prefs,
    String message, {
    required bool pause,
  }) async {
    if (prefs == null) return;
    final now = DateTime.now();
    final time =
        '${now.day}.${now.month}. ${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}';
    await prefs.setString(_reloginErrorKey, '$time – $message');
    if (pause) {
      await prefs.setInt(
        _reloginPauseKey,
        now.add(reloginPause).millisecondsSinceEpoch,
      );
    }
  }

  static Future<void> _resetReloginState() async {
    final prefs = await _prefs();
    await prefs?.remove(_reloginPauseKey);
    await prefs?.remove(_reloginErrorKey);
  }

  /// Warum die letzte automatische Anmeldung fehlgeschlagen ist (mit
  /// Uhrzeit), oder `null`, wenn es keinen Fehler gab.
  static Future<String?> lastReloginError() async =>
      (await _prefs())?.getString(_reloginErrorKey);

  Future<void> logout() async {
    try {
      await _request('GET', _resolve('/logout'));
    } catch (_) {
      // Server nicht erreichbar – lokale Cookies trotzdem löschen.
    }
    await clear();
    await _credentials.clear();
    await _resetReloginState();
  }

  Future<http.Response> get(String path) async {
    await _syncFromStore();
    return _request('GET', _resolve(path));
  }

  /// Sammelt alle absoluten Modul-Links der Dashboard-Seite (für
  /// Modul-Suche und Debug-Ausgaben). Leer, wenn die Navigation per JS
  /// gerendert wird.
  Future<List<String>> discoverModuleLinks() async {
    try {
      final response = await _request('GET', _resolve('/'));
      if (response.statusCode != 200) return const [];
      final doc = html.parse(response.body);
      final base = Uri.parse(baseUrl);
      final links = <String>[];
      for (final anchor in doc.querySelectorAll('a[href]')) {
        final href = (anchor.attributes['href'] ?? '').trim();
        if (href.isEmpty ||
            href.startsWith('#') ||
            href.startsWith('javascript:')) {
          continue;
        }
        final resolved = base.resolve(href).toString();
        if (!links.contains(resolved)) links.add(resolved);
        if (links.length >= 20) break;
      }
      return links;
    } catch (_) {
      return const [];
    }
  }

  /// Findet den Pfad eines Moduls (z. B. Aufgaben) über die
  /// Links auf der Dashboard-Seite. IServ-Instanzen verwenden
  /// unterschiedliche Modul-URLs – die Navigation verrät die echten.
  Future<String?> discoverModulePath(List<String> keywords) async {
    final links = await discoverModuleLinks();
    final matches = <String>[];
    for (final link in links) {
      final lower = link.toLowerCase();
      if (keywords.any((k) => lower.contains(k))) {
        matches.add(link);
      }
    }
    if (matches.isEmpty) return null;
    // Pfade, die exakt auf ein Keyword enden (z. B. /iserv/tasks),
    // zuerst probieren.
    matches.sort((a, b) {
      bool exact(String url) {
        final path = Uri.parse(url).path.toLowerCase();
        return keywords.any(
          (k) => path.endsWith('/$k') || path.endsWith('/$k/'),
        );
      }

      final ea = exact(a) ? 0 : 1;
      final eb = exact(b) ? 0 : 1;
      return ea - eb;
    });
    return matches.first;
  }

  static bool _hasLoginForm(String body) =>
      html.parse(body).querySelector('input[name="_username"]') != null;
}
