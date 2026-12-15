import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../services/microsoft_login.dart';
import '../services/session_manager.dart';

/// Meldet per Web-Ansicht über Microsoft und IServ am Stundenplan an. Pop mit
/// `true`, sobald die Sitzung übernommen wurde.
class MicrosoftLoginPage extends StatefulWidget {
  const MicrosoftLoginPage({
    super.key,
    required this.sessionManager,
    this.iservUsername,
    this.webViewBuilder,
    this.readSessionId,
  });

  final SessionManager sessionManager;

  /// Optional: wird im IServ-Formular als Benutzername vorausgefüllt.
  /// Passwörter werden nie übergeben.
  final String? iservUsername;

  /// Für Tests: ersetzt die Web-Ansicht. Die Seite meldet geladene Seiten
  /// über den Rückruf.
  final Widget Function(
    BuildContext,
    void Function(Uri url, String html) onPageLoaded,
  )?
  webViewBuilder;

  /// Für Tests: liefert die PHPSESSID statt des CookieManagers.
  final Future<String?> Function()? readSessionId;

  @override
  State<MicrosoftLoginPage> createState() => _MicrosoftLoginPageState();
}

class _MicrosoftLoginPageState extends State<MicrosoftLoginPage> {
  InAppWebViewController? _controller;
  bool _redirected = false;
  bool _finishing = false;
  bool _loading = true;
  String? _error;

  Future<String?> _readSessionId() async {
    if (widget.readSessionId != null) return widget.readSessionId!();
    final cookie = await CookieManager.instance().getCookie(
      url: WebUri(timetableLoginUrl),
      name: 'PHPSESSID',
    );
    return cookie?.value as String?;
  }

  Future<void> _onPageLoaded(Uri url, String html) async {
    if (_finishing || !mounted) return;
    if (url.host.toLowerCase() == timetableHost && !_redirected) {
      final authorize = extractMicrosoftAuthorizeUrl(html, url);
      if (authorize != null) {
        _redirected = true;
        _controller?.loadUrl(
          urlRequest: URLRequest(url: WebUri.uri(authorize)),
        );
        return;
      }
    }
    if (!looksLoggedIn(url, html)) return;
    _finishing = true;
    final id = await _readSessionId();
    final ok = id != null && await widget.sessionManager.loginWithSessionId(id);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      _finishing = false;
      setState(() => _error = 'Die Sitzung wurde nicht akzeptiert.');
    }
  }

  String _iservFillScript(String user) {
    final escaped = user.replaceAll(r'\', r'\\').replaceAll("'", r"\'");
    return "(function(){var f=document.querySelector("
        "'input[name=_username]');if(f&&!f.value){f.value='$escaped';}})();";
  }

  @override
  Widget build(BuildContext context) {
    final web =
        widget.webViewBuilder?.call(context, _onPageLoaded) ??
        InAppWebView(
          initialUrlRequest: URLRequest(url: WebUri(timetableLoginUrl)),
          initialSettings: InAppWebViewSettings(javaScriptEnabled: true),
          onWebViewCreated: (c) => _controller = c,
          onLoadStart: (_, _) {
            if (mounted) setState(() => _loading = true);
          },
          onLoadStop: (c, url) async {
            if (mounted) setState(() => _loading = false);
            if (url == null) return;
            final user = widget.iservUsername;
            if (user != null &&
                user.isNotEmpty &&
                url.host.contains('bbs-papenburg')) {
              await c.evaluateJavascript(source: _iservFillScript(user));
            }
            final html = await c.getHtml() ?? '';
            await _onPageLoaded(Uri.parse(url.toString()), html);
          },
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Mit IServ (Microsoft) anmelden')),
      body: Column(
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (_loading && widget.webViewBuilder == null)
            const LinearProgressIndicator(),
          Expanded(child: web),
        ],
      ),
    );
  }
}
