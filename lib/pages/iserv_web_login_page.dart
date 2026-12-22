import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:html/parser.dart' as html;

import '../l10n/l10n.dart';
import '../services/http_timeout.dart';
import '../services/iserv_session.dart';
import '../services/linux_web_view.dart';

/// Zeigt die echte IServ-Anmeldeseite, damit auch Zwei-Faktor-Bestätigung,
/// Zustimmung und Umleitungen normal funktionieren. Nach erfolgreicher
/// Anmeldung werden die Browser-Cookies von [session] übernommen und die
/// Seite mit `true` geschlossen.
class IservWebLoginPage extends StatefulWidget {
  const IservWebLoginPage({super.key, required this.session});

  final IservSession session;

  @override
  State<IservWebLoginPage> createState() => _IservWebLoginPageState();
}

class _IservWebLoginPageState extends State<IservWebLoginPage> {
  InAppWebViewController? _controller;

  /// Unter Linux läuft der echte Browser (WebKitGTK) in einem eigenen
  /// Fenster – flutter_inappwebview unterstützt Linux nicht.
  LinuxWebView? _linux;
  int _linuxKey = 0;
  bool get _useLinux => LinuxWebView.supported;

  bool _loading = true;
  bool _finishing = false;
  Uri? _currentUrl;
  String? _error;

  Uri get _loginUri => Uri.parse('${widget.session.baseUrl}/login');

  static bool _hasLoginForm(String body) =>
      html.parse(body).querySelector('input[name="_username"]') != null;

  @override
  void initState() {
    super.initState();
    if (_useLinux) unawaited(_startLinux());
  }

  @override
  void dispose() {
    unawaited(_linux?.dispose());
    super.dispose();
  }

  Future<void> _startLinux() async {
    final key = _linuxKey;
    try {
      final view = await LinuxWebView.create(userAgent: kBrowserUserAgent);
      if (!mounted || key != _linuxKey) {
        await view.dispose();
        return;
      }
      view
        ..onLoadStart = () {
          if (mounted) setState(() => _loading = true);
        }
        ..onLoadStop = (url) async {
          if (!mounted || _linux != view) return;
          setState(() {
            _loading = false;
            _currentUrl = url;
          });
          await _check(url, await view.getHtml());
        };
      _linux = view;
      await view.loadUrl(_loginUri);
    } on PlatformException catch (e) {
      debugPrint('IservWebLogin Linux: ${e.message}');
      if (mounted && !_finishing) {
        setState(() {
          _loading = false;
          _error = '${context.l10n.iservWebLoginWindowFailed} ${e.message ?? ''}';
        });
      }
    } catch (e) {
      debugPrint('IservWebLogin Linux: $e');
      if (mounted && !_finishing) {
        setState(() {
          _loading = false;
          _error = context.l10n.iservWebLoginWindowFailed;
        });
      }
    }
  }

  Future<void> _check(Uri url, String body, {bool force = false}) async {
    if (_finishing || !mounted) return;
    // Solange das Anmeldeformular sichtbar ist, ist die 2FA noch nicht
    // bestätigt. Nur wenn seitens IServ keine Anmeldung mehr verlangt wird,
    // die Cookies übernehmen (und dort serverseitig prüfen).
    if (!force && _hasLoginForm(body)) return;
    await _finish();
  }

  Future<void> _checkNow() async {
    final url = _currentUrl ?? _loginUri;
    if (_useLinux) {
      await _check(url, await _linux?.getHtml() ?? '', force: true);
    } else {
      await _check(
        url,
        await _controller?.getHtml() ?? '',
        force: true,
      );
    }
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    final cookies = await _readCookies();
    final ok = await widget.session.adoptCookies(cookies);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }
    _finishing = false;
    setState(() => _error = context.l10n.loginFailedCheckCredentials);
  }

  Future<List<({String name, String value})>> _readCookies() async {
    if (_useLinux) {
      try {
        return await LinuxWebView.getCookies(widget.session.baseUrl);
      } catch (_) {
        return const [];
      }
    }
    try {
      final cookies = await CookieManager.instance().getCookies(
        url: WebUri(widget.session.baseUrl),
      );
      return [
        for (final cookie in cookies)
          (name: cookie.name, value: '${cookie.value}'),
      ];
    } catch (_) {
      return const [];
    }
  }

  void _reload() {
    if (_finishing) return;
    setState(() {
      _error = null;
      _loading = true;
    });
    if (_useLinux) {
      _linuxKey++;
      final old = _linux;
      _linux = null;
      unawaited(old?.dispose());
      unawaited(_startLinux());
    } else {
      unawaited(_controller?.reload());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final web = _useLinux
        ? const SizedBox.shrink()
        : InAppWebView(
            initialUrlRequest: URLRequest(url: WebUri.uri(_loginUri)),
            initialSettings: InAppWebViewSettings(
              javaScriptEnabled: true,
              userAgent: kBrowserUserAgent,
            ),
            onWebViewCreated: (controller) => _controller = controller,
            onLoadStart: (_, url) {
              if (!mounted) return;
              setState(() {
                _loading = true;
                _currentUrl = url == null ? null : Uri.parse(url.toString());
              });
            },
            onLoadStop: (_, url) async {
              if (!mounted) return;
              final current = url == null ? null : Uri.parse(url.toString());
              setState(() {
                _loading = false;
                _currentUrl = current;
              });
              if (current != null) {
                await _check(current, await _controller?.getHtml() ?? '');
              }
            },
          );

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.iservLogin),
        actions: [
          IconButton(
            tooltip: l10n.iservWebLoginCheck,
            onPressed: _checkNow,
            icon: const Icon(Icons.check),
          ),
          IconButton(
            tooltip: l10n.retry,
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_loading) const LinearProgressIndicator(minHeight: 2),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                _error!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text(
              _useLinux ? l10n.iservWebLoginLinuxHint : l10n.iservWebLoginHint,
              style: theme.textTheme.bodySmall,
            ),
          ),
          if (_currentUrl != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                _currentUrl.toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall,
              ),
            ),
          const SizedBox(height: 4),
          Expanded(child: web),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: OutlinedButton.icon(
                onPressed: _checkNow,
                icon: const Icon(Icons.login),
                label: Text(l10n.iservWebLoginCheck),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
