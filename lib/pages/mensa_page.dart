import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../services/iserv_session.dart';
import '../services/mensa_qr.dart';

const mensaUrl = 'https://smartmensa.bbs-papenburg.de/index.php';
const mensaQrPrefsKey = 'mensa_last_qr';

/// Sammelt QR-Kandidaten der Seite als PNG-data-URLs: img, canvas und
/// inline-SVG. Wird als Funktionskörper asynchron ausgeführt.
const _candidatesBody = r'''
const out = [];
function add(u){ if (u && out.length < 30) out.push(u); }
for (const e of document.querySelectorAll('img')) {
  try {
    if ((e.src||'').indexOf('data:image') === 0) { add(e.src); continue; }
    if (e.naturalWidth > 0 && e.naturalWidth <= 2000) {
      const c = document.createElement('canvas');
      c.width = e.naturalWidth; c.height = e.naturalHeight;
      c.getContext('2d').drawImage(e,0,0);
      add(c.toDataURL('image/png'));
    }
  } catch (err) {}
}
for (const e of document.querySelectorAll('canvas')) {
  try { add(e.toDataURL('image/png')); } catch (err) {}
}
for (const e of document.querySelectorAll('svg')) {
  try {
    const xml = new XMLSerializer().serializeToString(e);
    const img = new Image();
    await new Promise((res, rej) => {
      img.onload = res; img.onerror = rej;
      img.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(xml);
    });
    const c = document.createElement('canvas');
    c.width = 400; c.height = 400;
    const g = c.getContext('2d');
    g.fillStyle = '#fff'; g.fillRect(0,0,400,400);
    g.drawImage(img,0,0,400,400);
    add(c.toDataURL('image/png'));
  } catch (err) {}
}
return out;
''';

const _linksScript =
    "Array.from(document.querySelectorAll('a[href]')).map(a=>a.href)";

const mensaQrPageKey = 'mensa_qr_page';
const mensaQrTextKey = 'mensa_qr_text';
const _maxPages = 15;
const _maxDepth = 2;

/// Dekodiert eine data-URL ("data:image/png;base64,...") zu Bytes.
Uint8List? decodeDataUrl(String? dataUrl) {
  if (dataUrl == null) return null;
  final i = dataUrl.indexOf('base64,');
  if (i < 0) return null;
  try {
    return base64Decode(dataUrl.substring(i + 7));
  } catch (_) {
    return null;
  }
}

/// Mensa-Tab: SmartMensa in einer WebView (Anmeldung über IServ-OAuth läuft
/// auf der Seite selbst) plus Kurzzugriff auf den zuletzt gesehenen QR-Code,
/// der offline gespeichert wird.
class MensaPage extends StatefulWidget {
  /// Für Tests: ersetzt die WebView.
  final Widget Function(BuildContext)? webViewBuilder;

  /// Für Tests: liefert den gespeicherten IServ-Benutzernamen.
  final Future<String?> Function()? readIservUser;

  const MensaPage({super.key, this.webViewBuilder, this.readIservUser});

  @override
  State<MensaPage> createState() => _MensaPageState();
}

class _MensaPageState extends State<MensaPage> {
  InAppWebViewController? _controller;
  Uint8List? _qr;
  bool _loading = true;
  bool _manualSchool = false;
  bool _searching = false;
  String? _status;
  Completer<void>? _loadDone;

  @override
  void initState() {
    super.initState();
    _loadQr();
  }

  Future<void> _loadQr() async {
    final prefs = await SharedPreferences.getInstance();
    final bytes = decodeDataUrl(prefs.getString(mensaQrPrefsKey));
    if (mounted && bytes != null) setState(() => _qr = bytes);
  }

  Future<void> _saveQr(String dataUrl, String text, String? pageUrl) async {
    final bytes = decodeDataUrl(dataUrl);
    if (bytes == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(mensaQrPrefsKey, dataUrl);
    await prefs.setString(mensaQrTextKey, text);
    if (pageUrl != null) await prefs.setString(mensaQrPageKey, pageUrl);
    if (mounted) setState(() => _qr = bytes);
  }

  /// Sucht auf der aktuellen Seite nach einem echten QR-Code. true = gefunden.
  Future<bool> _scanCurrentPage() async {
    final c = _controller;
    if (c == null) return false;
    try {
      final result = await c.callAsyncJavaScript(functionBody: _candidatesBody);
      final list = (result?.value as List?) ?? const [];
      final url = (await c.getUrl())?.toString();
      for (final cand in list) {
        final data = cand.toString();
        final bytes = decodeDataUrl(data);
        if (bytes == null) continue;
        final text = decodeQrText(bytes);
        if (text != null) {
          await _saveQr(data, text, url);
          return true;
        }
      }
    } catch (_) {}
    return false;
  }

  Future<void> _goTo(Uri url) async {
    _loadDone = Completer<void>();
    await _controller?.loadUrl(urlRequest: URLRequest(url: WebUri.uri(url)));
    await _loadDone!.future.timeout(
      const Duration(seconds: 15),
      onTimeout: () {},
    );
    await Future<void>.delayed(const Duration(milliseconds: 800));
  }

  /// Besucht von der aktuellen Seite aus bis zu 15 Seiten (Tiefe 2) im
  /// angemeldeten Web-View. Es werden nur Links gelesen, nie Formulare
  /// abgeschickt; gefährliche Links filtert [filterSearchLinks].
  Future<void> _searchQr() async {
    final c = _controller;
    if (c == null || _searching) return;
    setState(() {
      _searching = true;
      _status = 'Suche QR-Code…';
    });
    final prefs = await SharedPreferences.getInstance();
    final start = await c.getUrl();
    final base = Uri.parse((start ?? WebUri(mensaUrl)).toString());
    final queue = <(Uri, int)>[];
    final saved = prefs.getString(mensaQrPageKey);
    if (saved != null) queue.add((Uri.parse(saved), 1));
    queue.add((base, 0));
    final seen = <String>{};
    var visited = 0;
    var found = false;
    while (queue.isNotEmpty && visited < _maxPages && !found && mounted) {
      final (url, depth) = queue.removeAt(0);
      if (!seen.add(url.toString())) continue;
      visited++;
      setState(() => _status = 'Suche QR-Code… Seite $visited/$_maxPages');
      if (url.toString() != (await c.getUrl()).toString()) await _goTo(url);
      if (await _scanCurrentPage()) {
        found = true;
        break;
      }
      if (depth < _maxDepth) {
        final res = await c.evaluateJavascript(source: _linksScript);
        final hrefs = (res as List?)?.map((e) => e.toString()) ?? const [];
        for (final l in filterSearchLinks(hrefs, base)) {
          if (!seen.contains(l.toString())) queue.add((l, depth + 1));
        }
      }
    }
    if (!mounted) return;
    setState(() {
      _searching = false;
      _status = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          found
              ? 'QR-Code gefunden und gespeichert.'
              : 'Kein QR-Code gefunden. Bist du angemeldet? Öffne ggf. dein '
                    'Ticket und suche erneut.',
        ),
      ),
    );
  }

  Future<String?> _iservUser() async {
    if (widget.readIservUser != null) return widget.readIservUser!();
    return (await IservCredentialStore().read())?.username;
  }

  Future<void> _onLoadStop(InAppWebViewController c) async {
    if (mounted) setState(() => _loading = false);
    if (_loadDone?.isCompleted == false) _loadDone!.complete();
    if (_searching) return;
    await _scanCurrentPage();
    final url = await c.getUrl();
    if (!_manualSchool && url != null && url.path.endsWith('login.php')) {
      final html = await c.getHtml() ?? '';
      final target = findSchoolLoginUrl(
        html,
        Uri.parse(url.toString()),
        iservUser: await _iservUser(),
      );
      if (target != null) {
        await c.loadUrl(urlRequest: URLRequest(url: WebUri.uri(target)));
      }
    }
  }

  void _showQr() {
    final qr = _qr;
    if (qr == null) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: Container(
          color: Colors.white,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.memory(
                qr,
                key: const Key('mensaQrImage'),
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 8),
              const Text(
                'Zuletzt gespeicherter QR-Code',
                style: TextStyle(color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mensa'),
        actions: [
          IconButton(
            key: const Key('mensaQrButton'),
            icon: const Icon(Icons.qr_code_2),
            tooltip: _qr == null ? 'Noch kein QR-Code gespeichert' : 'QR-Code',
            onPressed: _qr == null ? null : _showQr,
          ),
          PopupMenuButton<String>(
            key: const Key('mensaMenu'),
            onSelected: (v) {
              if (v == 'search') {
                _searchQr();
                return;
              }
              _manualSchool = true;
              _controller?.loadUrl(
                urlRequest: URLRequest(
                  url: WebUri('https://smartmensa.bbs-papenburg.de/login.php'),
                ),
              );
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'search', child: Text('QR-Code suchen')),
              PopupMenuItem(
                value: 'school',
                child: Text('Andere Schule / Gastzugang'),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Neu laden',
            onPressed: () => _controller?.reload(),
          ),
        ],
      ),
      body: Stack(
        children: [
          widget.webViewBuilder?.call(context) ??
              InAppWebView(
                initialUrlRequest: URLRequest(url: WebUri(mensaUrl)),
                initialSettings: InAppWebViewSettings(javaScriptEnabled: true),
                onWebViewCreated: (c) => _controller = c,
                onLoadStart: (_, _) {
                  if (mounted) setState(() => _loading = true);
                },
                onLoadStop: (c, _) => _onLoadStop(c),
              ),
          if ((_loading || _searching) && widget.webViewBuilder == null)
            const LinearProgressIndicator(),
          if (_status != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Material(
                color: Theme.of(context).colorScheme.inverseSurface,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    _status!,
                    key: const Key('mensaStatus'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onInverseSurface,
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
