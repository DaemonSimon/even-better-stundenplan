import '../l10n/l10n.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../services/http_timeout.dart';
import '../services/iserv_session.dart';
import '../services/linux_web_view.dart';
import '../services/microsoft_login.dart';
import '../services/session_manager.dart';
import '../services/timetable_web_login.dart';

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

  /// Linux: unsichtbarer WebKitGTK-Browser statt [InAppWebView].
  LinuxWebView? _linux;
  int _linuxKey = -1;
  bool get _useLinux => LinuxWebView.supported && widget.webViewBuilder == null;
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

  /// Fortschrittstext; null = "Anmeldung bei IServ…".
  String? _status;
  String? _error;
  // Anmeldung gescheitert: eigene Fehleransicht statt der Webseite.
  bool _failed = false;
  String? _credsError;
  bool _askingCode = false;
  int _codeTries = 0;
  // Neue Web-Ansicht bei "Erneut versuchen".
  int _webKey = 0;
  Timer? _timer;
  late AutoLoginFlow _flow = _newFlow();

  AutoLoginFlow _newFlow() => AutoLoginFlow(
    loadUrl: (url) => _useLinux
        ? _linux?.loadUrl(url)
        : _controller?.loadUrl(urlRequest: URLRequest(url: WebUri.uri(url))),
    evaluate: (script) async => _useLinux
        ? _linux?.evaluate(script)
        : _controller?.evaluateJavascript(source: script),
  );

  /// Startet unter Linux für jeden Anmeldeversuch ([_webKey]) einen neuen
  /// Browser, so wie die InAppWebView mit neuem Key neu entsteht.
  Future<void> _ensureLinuxView() async {
    if (!_useLinux || !_credsLoaded || _needCreds || _linuxKey == _webKey) {
      return;
    }
    final key = _linuxKey = _webKey;
    final old = _linux;
    _linux = null;
    await old?.dispose();
    try {
      final view = await LinuxWebView.create(userAgent: kBrowserUserAgent);
      if (!mounted || key != _webKey) {
        await view.dispose();
        return;
      }
      view
        ..onLoadStart = () {
          if (mounted) setState(() => _loading = true);
        }
        ..onLoadStop = (url) async {
          if (mounted) setState(() => _loading = false);
          final html = await view.getHtml();
          if (!mounted || _linux != view) return;
          await _onPageLoaded(url, html);
        }
        ..onMessage = (handler, args) {
          if (handler == iservLoginHandler) _onJsMessage(args);
        };
      _linux = view;
      await view.loadUrl(Uri.parse(timetableLoginUrl));
    } on PlatformException catch (e) {
      _log('Linux-Browser nicht verfügbar: ${e.message}');
      if (mounted) _fail(context.l10n.signingInOnLinuxNeeds);
    }
  }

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
    _linux?.dispose();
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
      _log('Zeitüberschreitung');
      if (mounted && !_finishing && !_askingCode) {
        _fail(context.l10n.signingInTookTooLong);
      }
    });
  }

  void _setStatus(String s) {
    if (mounted) setState(() => _status = s);
  }

  Future<String?> _readSessionId() async {
    if (widget.readSessionId != null) return widget.readSessionId!();
    final header = await readTimetableCookieHeader();
    _log('Cookies: ${cookieNames(header ?? '')}');
    return header;
  }

  Future<void> _onPageLoaded(Uri url, String html) async {
    if (_finishing || !mounted) return;
    _flow
      ..user = _user
      ..password = _password;
    if (_auto) _armTimer();
    final action = await _flow.onPage(
      url,
      html,
      auto: _auto && (_controller != null || _linux != null),
    );
    final step = _flow.step;
    _log('Seite ${url.host}${url.path} Schritt=$step auto=$_auto');
    if (step != LoginStep.done) _log(describePage(html));
    if (!mounted) return;
    switch (action) {
      case LoginFlowAction.done:
        await _finish();
      case LoginFlowAction.manual:
        if (_auto) _fail(context.l10n.signingInGotStuck);
      case LoginFlowAction.needsCode:
        if (_auto) await _askCode();
      case LoginFlowAction.rejected:
        if (_auto) _onRejected(null);
      case LoginFlowAction.wait:
        if (_auto) {
          _setStatus(
            step == LoginStep.timetableAuthorize
                ? context.l10n.timetable2
                : step == LoginStep.iservConsent
                ? context.l10n.consent
                : context.l10n.signingInToIserv,
          );
        }
    }
  }

  Future<void> _finish() async {
    _finishing = true;
    _timer?.cancel();
    _setStatus(context.l10n.timetable2);
    final id = await _readSessionId();
    final ok = id != null && await widget.sessionManager.loginWithSessionId(id);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      _finishing = false;
      _fail(context.l10n.theTimetableDidNotAccept);
    }
  }

  /// Zeigt die eigene Fehleransicht (nie die Webseite).
  void _fail(String message) {
    _timer?.cancel();
    if (!mounted) return;
    setState(() {
      _failed = true;
      _error = message;
    });
  }

  /// Von vorn: neue Web-Ansicht, neuer Ablauf.
  void _retry() {
    setState(() {
      _failed = false;
      _error = null;
      _codeTries = 0;
      _status = context.l10n.signingInToIserv;
      _controller = null;
      _flow = _newFlow();
      _webKey++;
    });
    _armTimer();
  }

  /// IServ lehnt Benutzername/Passwort ab: im eigenen Formular neu fragen.
  void _onRejected(String? message) {
    _timer?.cancel();
    if (!mounted) return;
    _log('Passwort abgelehnt');
    setState(() {
      _needCreds = true;
      _password = null;
      _pwCtrl.clear();
      _credsError = (message != null && message.isNotEmpty)
          ? message
          : context.l10n.iservRejectedTheUsernameOr;
      _controller = null;
      _flow = _newFlow();
      _webKey++;
    });
  }

  /// Zwei-Faktor: Code in einem Fenster der App abfragen und eintragen.
  Future<void> _askCode() async {
    if (_askingCode || !mounted) return;
    _askingCode = true;
    _timer?.cancel();
    final retry = _codeTries > 0;
    _codeTries++;
    final code = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _CodeDialog(retry: retry),
    );
    _askingCode = false;
    if (!mounted) return;
    if (code == null || code.trim().isEmpty) {
      Navigator.of(context).pop(false);
      return;
    }
    _setStatus(context.l10n.checkingCode);
    _armTimer();
    final script = twoFactorCodeScript(code.trim());
    if (_useLinux) {
      await _linux?.evaluate(script);
    } else {
      await _controller?.evaluateJavascript(source: script);
    }
  }

  void _onJsMessage(List<dynamic> args) {
    final m = args.isEmpty ? '' : '${args.first}';
    _log('Meldung aus der Seite: ${m.startsWith('failed:') ? 'failed' : m}');
    if (_finishing || _failed) return;
    if (m == 'twoFactor') {
      _askCode();
    } else if (m.startsWith('failed:')) {
      _onRejected(m.substring(7).trim());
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
      _credsError = null;
      _failed = false;
      _error = null;
    });
    _log('auto=$_auto');
    _armTimer();
  }

  Widget _credsForm(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.signInWithIserv)),
      body: AutofillGroup(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              context.l10n.signInOnceWithYour,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            if (_credsError != null) ...[
              const SizedBox(height: 16),
              Text(
                _credsError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 24),
            TextField(
              controller: _userCtrl,
              autofillHints: const [AutofillHints.username],
              decoration: InputDecoration(
                labelText: context.l10n.iservUsername,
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
              decoration: InputDecoration(
                labelText: context.l10n.password,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _submitCreds,
              child: Text(context.l10n.signIn),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_needCreds) return _credsForm(context);
    if (_useLinux && _credsLoaded && _linuxKey != _webKey) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _ensureLinuxView());
    }
    final web =
        widget.webViewBuilder?.call(context, _onPageLoaded) ??
        (!_credsLoaded || _useLinux
            ? const SizedBox.shrink()
            : InAppWebView(
                key: ValueKey(_webKey),
                initialUrlRequest: URLRequest(url: WebUri(timetableLoginUrl)),
                initialSettings: InAppWebViewSettings(
                  javaScriptEnabled: true,
                  userAgent: kBrowserUserAgent,
                ),
                onWebViewCreated: (c) {
                  _controller = c;
                  c.addJavaScriptHandler(
                    handlerName: iservLoginHandler,
                    callback: _onJsMessage,
                  );
                },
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
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.signInWithIserv)),
      body: Stack(
        children: [
          // Die Webseite läuft nur im Hintergrund (sichtbar nur in Tests
          // ohne Zugangsdaten).
          Column(
            children: [
              if (_loading && widget.webViewBuilder == null && _showWeb)
                const LinearProgressIndicator(),
              Expanded(child: web),
            ],
          ),
          if (!_showWeb)
            Positioned.fill(
              child: ColoredBox(
                color: theme.scaffoldBackgroundColor,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: _failed
                          ? [
                              Icon(
                                Icons.error_outline,
                                size: 48,
                                color: theme.colorScheme.error,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _error ?? context.l10n.signingInDidNotWork,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 24),
                              FilledButton(
                                onPressed: _retry,
                                child: Text(context.l10n.retry),
                              ),
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(context).pop(false),
                                child: Text(context.l10n.cancel),
                              ),
                            ]
                          : [
                              const CircularProgressIndicator(),
                              const SizedBox(height: 16),
                              Text(_status ?? context.l10n.signingInToIserv),
                            ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Fenster für den Zwei-Faktor-Code von IServ.
class _CodeDialog extends StatefulWidget {
  const _CodeDialog({required this.retry});

  /// Der vorige Code hat nicht gepasst.
  final bool retry;

  @override
  State<_CodeDialog> createState() => _CodeDialogState();
}

class _CodeDialogState extends State<_CodeDialog> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _submit() {
    final code = _code.text.trim();
    if (code.isNotEmpty) Navigator.of(context).pop(code);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.verificationCode),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.retry
                ? context.l10n.theCodeDidNotMatch
                : context.l10n.iservAsksForTheCode,
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('twoFactorCode'),
            controller: _code,
            autofocus: true,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: context.l10n.code,
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(context.l10n.next)),
      ],
    );
  }
}
