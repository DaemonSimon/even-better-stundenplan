import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../services/http_timeout.dart';
import '../services/iserv_session.dart';
import '../services/microsoft_login.dart';
import '../services/session_manager.dart';

void _log(String m) => debugPrint('MsLogin $m');

/// Meldet per Web-Ansicht über Microsoft und IServ am Stundenplan an. Pop mit
/// `true`, sobald die Sitzung übernommen wurde. Mit gespeicherten
/// IServ-Zugangsdaten läuft alles automatisch hinter einer Fortschrittsanzeige;
/// sonst (oder bei Problemen) ist die Web-Ansicht sichtbar.
class MicrosoftLoginPage extends StatefulWidget {
  const MicrosoftLoginPage({
    super.key,
    required this.sessionManager,
    this.iservUsername,
    this.iservPassword,
    this.webViewBuilder,
    this.readSessionId,
    this.readCredentials,
  });

  final SessionManager sessionManager;

  /// Optional: Benutzername/Passwort aus dem Formular (nur im Speicher).
  /// Fehlen sie, werden die gespeicherten IServ-Zugangsdaten gelesen.
  final String? iservUsername;
  final String? iservPassword;

  /// Für Tests: ersetzt die Web-Ansicht. Die Seite meldet geladene Seiten
  /// über den Rückruf.
  final Widget Function(
    BuildContext,
    void Function(Uri url, String html) onPageLoaded,
  )?
  webViewBuilder;

  /// Für Tests: liefert den Cookie-Wert/-Header statt des CookieManagers.
  final Future<String?> Function()? readSessionId;

  /// Für Tests: ersetzt das Lesen der gespeicherten IServ-Zugangsdaten.
  final Future<({String username, String password})?> Function()?
  readCredentials;

  @override
  State<MicrosoftLoginPage> createState() => _MicrosoftLoginPageState();
}

class _MicrosoftLoginPageState extends State<MicrosoftLoginPage> {
  static const _stepTimeout = Duration(seconds: 25);

  InAppWebViewController? _controller;
  bool _redirected = false;
  bool _finishing = false;
  bool _loading = true;
  bool _showWeb = false;
  bool _credsLoaded = false;
  // Kein IServ-Konto gespeichert: erst nativ danach fragen.
  bool _needCreds = false;
  final _userCtrl = TextEditingController();
  final _pwCtrl = TextEditingController();
  String? _user;
  String? _password;
  String _status = 'Anmeldung bei IServ…';
  String? _error;
  Timer? _timer;
  final Map<LoginStep, int> _attempts = {};

  bool get _auto =>
      !_showWeb && _user != null && _user!.isNotEmpty && _password != null;

  @override
  void initState() {
    super.initState();
    _loadCredentials();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _userCtrl.dispose();
    _pwCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCredentials() async {
    var user = widget.iservUsername?.trim();
    var password = widget.iservPassword;
    if (user == null || user.isEmpty || password == null || password.isEmpty) {
      final saved = widget.readCredentials != null
          ? await widget.readCredentials!()
          : (widget.webViewBuilder == null
                ? await IservCredentialStore().read()
                : null);
      if (saved != null) {
        user = saved.username;
        password = saved.password;
      }
    }
    if (!mounted) return;
    setState(() {
      _user = user;
      _password = (password == null || password.isEmpty) ? null : password;
      _credsLoaded = true;
      if (!_auto) {
        if (widget.webViewBuilder == null) {
          _needCreds = true;
          _userCtrl.text = user ?? '';
        } else {
          _showWeb = true;
        }
      }
    });
    _log('auto=$_auto');
    if (_auto) _armTimer();
  }

  void _armTimer() {
    _timer?.cancel();
    _timer = Timer(_stepTimeout, () {
      _log('Zeitüberschreitung, zeige Web-Ansicht');
      if (mounted && !_finishing) setState(() => _showWeb = true);
    });
  }

  void _setStatus(String s) {
    if (mounted) setState(() => _status = s);
  }

  Future<String?> _readSessionId() async {
    if (widget.readSessionId != null) return widget.readSessionId!();
    const hosts = [
      'https://virtueller-stundenplan.org/',
      'https://Virtueller-Stundenplan.org/',
      'https://www.virtueller-stundenplan.org/',
    ];
    final all = <({String name, String value})>[];
    for (final h in hosts) {
      final list = await CookieManager.instance().getCookies(url: WebUri(h));
      for (final c in list) {
        all.add((name: c.name, value: '${c.value}'));
      }
    }
    final header = buildCookieHeader(all);
    _log('Cookies: ${cookieNames(header)}');
    return header.isEmpty ? null : header;
  }

  Future<void> _onPageLoaded(Uri url, String html) async {
    if (_finishing || !mounted) return;
    final step = detectLoginStep(url, html);
    _log('Seite ${url.host}${url.path} Schritt=$step auto=$_auto');
    if (_auto) _armTimer();

    if (step == LoginStep.timetableLogin && !_redirected) {
      final authorize = extractMicrosoftAuthorizeUrl(html, url)!;
      _redirected = true;
      _setStatus('Anmeldung bei IServ…');
      _controller?.loadUrl(
        urlRequest: URLRequest(
          url: WebUri.uri(withLoginHints(authorize, _user)),
        ),
      );
      return;
    }
    if (step == LoginStep.done) {
      await _finish();
      return;
    }
    if (!_auto || _controller == null) return;

    final tries = _attempts.update(step, (v) => v + 1, ifAbsent: () => 1);
    if (tries > 2) {
      _log('Schritt $step wiederholt sich, zeige Web-Ansicht');
      setState(() => _showWeb = true);
      return;
    }
    final account = _user!.contains('@') ? _user! : '${_user!}@$schoolDomain';
    final script = loginStepScript(
      step,
      microsoftUser: account,
      iservUser: _user,
      iservPassword: _password,
    );
    if (script == null) {
      if (step != LoginStep.timetableLogin && step != LoginStep.unknown) {
        _log('Schritt $step nicht automatisierbar, zeige Web-Ansicht');
        setState(() => _showWeb = true);
      }
      return;
    }
    _setStatus(
      step == LoginStep.timetableAuthorize
          ? 'Stundenplan…'
          : step == LoginStep.iservConsent
          ? 'Freigabe…'
          : 'Anmeldung bei IServ…',
    );
    final result = await _controller!.evaluateJavascript(source: script);
    if (step == LoginStep.timetableAuthorize ||
        step == LoginStep.iservConsent) {
      _log('Knopf: $result');
      if ('$result'.startsWith('count:') && mounted) {
        setState(() => _showWeb = true);
      }
    }
  }

  Future<void> _finish() async {
    _finishing = true;
    _timer?.cancel();
    _setStatus('Stundenplan…');
    final id = await _readSessionId();
    final ok = id != null && await widget.sessionManager.loginWithSessionId(id);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      _finishing = false;
      setState(() {
        _showWeb = true;
        _error = 'Die Sitzung wurde nicht akzeptiert.';
      });
    }
  }

  Future<void> _submitCreds() async {
    final user = _userCtrl.text.trim();
    final pw = _pwCtrl.text;
    if (user.isEmpty || pw.isEmpty) return;
    // Dasselbe Konto nutzen auch IServ-Aufgaben und Mensa.
    await IservCredentialStore().save(user, pw);
    if (!mounted) return;
    setState(() {
      _user = user;
      _password = pw;
      _needCreds = false;
    });
    _log('auto=$_auto');
    _armTimer();
  }

  Widget _credsForm(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mit IServ anmelden')),
      body: AutofillGroup(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Melde dich einmal mit deinem IServ-Konto an. Die App meldet '
              'dich damit automatisch beim Stundenplan, bei IServ und in '
              'der Mensa an.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _userCtrl,
              autofillHints: const [AutofillHints.username],
              decoration: const InputDecoration(
                labelText: 'IServ-Benutzername',
                hintText: 'vorname.nachname',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _pwCtrl,
              obscureText: true,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => _submitCreds(),
              decoration: const InputDecoration(
                labelText: 'Passwort',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _submitCreds,
              child: const Text('Anmelden'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_needCreds) return _credsForm(context);
    final web =
        widget.webViewBuilder?.call(context, _onPageLoaded) ??
        (!_credsLoaded
            ? const SizedBox.shrink()
            : InAppWebView(
                initialUrlRequest: URLRequest(url: WebUri(timetableLoginUrl)),
                initialSettings: InAppWebViewSettings(
                  javaScriptEnabled: true,
                  userAgent: kBrowserUserAgent,
                ),
                onWebViewCreated: (c) => _controller = c,
                onLoadStart: (_, _) {
                  if (mounted) setState(() => _loading = true);
                },
                onLoadStop: (c, url) async {
                  if (mounted) setState(() => _loading = false);
                  if (url == null) return;
                  final html = await c.getHtml() ?? '';
                  await _onPageLoaded(Uri.parse(url.toString()), html);
                },
              ));
    return Scaffold(
      appBar: AppBar(title: const Text('Mit IServ (Microsoft) anmelden')),
      body: Stack(
        children: [
          Column(
            children: [
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              if (_loading && widget.webViewBuilder == null && _showWeb)
                const LinearProgressIndicator(),
              Expanded(child: web),
            ],
          ),
          if (!_showWeb)
            Positioned.fill(
              child: ColoredBox(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 16),
                      Text(_status),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () => setState(() => _showWeb = true),
                        child: const Text('Anmeldung anzeigen'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
