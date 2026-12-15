import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';

const mensaUrl = 'https://smartmensa.bbs-papenburg.de/index.php';
const mensaQrPrefsKey = 'mensa_last_qr';

/// Sucht im Abhol-Ticket ein QR-Bild (img/canvas mit "qr" in Quelle, Klasse
/// oder ID) und meldet es als data-URL an den Kanal "MensaQr".
const _qrScript = r'''
(function(){
  try {
    var els = document.querySelectorAll('img,canvas');
    for (var i=0;i<els.length;i++){
      var e = els[i];
      var hint = ((e.src||'')+' '+(e.className||'')+' '+(e.id||'')+' '+(e.alt||'')).toLowerCase();
      if (hint.indexOf('qr') < 0) continue;
      var url = null;
      if (e.tagName === 'CANVAS') { url = e.toDataURL('image/png'); }
      else if ((e.src||'').indexOf('data:image') === 0) { url = e.src; }
      else if (e.naturalWidth > 0) {
        var c = document.createElement('canvas');
        c.width = e.naturalWidth; c.height = e.naturalHeight;
        c.getContext('2d').drawImage(e,0,0);
        url = c.toDataURL('image/png');
      }
      if (url) { MensaQr.postMessage(url); return; }
    }
  } catch (err) {}
})();
''';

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

  const MensaPage({super.key, this.webViewBuilder});

  @override
  State<MensaPage> createState() => _MensaPageState();
}

class _MensaPageState extends State<MensaPage> {
  WebViewController? _controller;
  Uint8List? _qr;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadQr();
    if (widget.webViewBuilder == null) {
      _controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..addJavaScriptChannel(
          'MensaQr',
          onMessageReceived: (m) => _saveQr(m.message),
        )
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (_) => setState(() => _loading = true),
            onPageFinished: (_) {
              if (mounted) setState(() => _loading = false);
              _controller?.runJavaScript(_qrScript);
            },
          ),
        )
        ..loadRequest(Uri.parse(mensaUrl));
    }
  }

  Future<void> _loadQr() async {
    final prefs = await SharedPreferences.getInstance();
    final bytes = decodeDataUrl(prefs.getString(mensaQrPrefsKey));
    if (mounted && bytes != null) setState(() => _qr = bytes);
  }

  Future<void> _saveQr(String dataUrl) async {
    final bytes = decodeDataUrl(dataUrl);
    if (bytes == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(mensaQrPrefsKey, dataUrl);
    if (mounted) setState(() => _qr = bytes);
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
              WebViewWidget(controller: _controller!),
          if (_loading && widget.webViewBuilder == null)
            const LinearProgressIndicator(),
        ],
      ),
    );
  }
}
