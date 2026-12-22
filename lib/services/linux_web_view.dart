import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Unsichtbarer Browser für die Anmeldung unter Linux (WebKitGTK).
///
/// flutter_inappwebview gibt es für Linux nicht; die Anmeldung (Stundenplan
/// -> Microsoft -> IServ) braucht aber eine echte Browser-Engine. Das
/// Gegenstück steckt in linux/runner/web_browser.cc.
class LinuxWebView {
  LinuxWebView._(this.id);

  static const MethodChannel _channel = MethodChannel(
    'better_stundenplan/browser',
  );
  static final Map<int, LinuxWebView> _views = {};
  static bool _listening = false;

  /// Läuft die App unter Linux? Dann nimmt die Anmeldung diesen Browser.
  /// Über [defaultTargetPlatform]: in Tests (Android) nie aktiv.
  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;

  final int id;

  /// Seite fertig geladen (entspricht onLoadStop).
  void Function(Uri url)? onLoadStop;

  /// Neue Seite beginnt zu laden (entspricht onLoadStart).
  void Function()? onLoadStart;

  /// Aufruf von `window.flutter_inappwebview.callHandler(name, ...args)`
  /// aus der Seite oder einem ihrer Frames.
  void Function(String handler, List<dynamic> args)? onMessage;

  bool _disposed = false;

  static Future<LinuxWebView> create({required String userAgent}) async {
    _listen();
    final id = await _channel.invokeMethod<int>('create', {
      'userAgent': userAgent,
    });
    final view = LinuxWebView._(id!);
    _views[view.id] = view;
    return view;
  }

  static void _listen() {
    if (_listening) return;
    _listening = true;
    _channel.setMethodCallHandler((call) async {
      final args = Map<String, dynamic>.from(call.arguments as Map);
      final view = _views[args['id']];
      if (view == null || view._disposed) return;
      switch (call.method) {
        case 'onLoadStart':
          view.onLoadStart?.call();
        case 'onLoadStop':
          final url = Uri.tryParse('${args['url']}');
          if (url != null) view.onLoadStop?.call(url);
        case 'onLoadError':
          debugPrint('LinuxWebView: Ladefehler ${args['message']}');
        case 'onMessage':
          final payload = args['payload'];
          if (payload is! String) return;
          try {
            final message = jsonDecode(payload) as Map<String, dynamic>;
            view.onMessage?.call(
              '${message['name']}',
              (message['args'] as List?) ?? const [],
            );
          } catch (_) {}
      }
    });
  }

  Future<void> loadUrl(Uri url) async {
    if (_disposed) return;
    await _channel.invokeMethod('loadUrl', {'id': id, 'url': url.toString()});
  }

  /// Führt [script] aus. Ergebnis als Text (wie `'$result'` bei
  /// flutter_inappwebview), null bei undefined/null oder Skriptfehler.
  Future<String?> evaluate(String script) async {
    if (_disposed) return null;
    return _channel.invokeMethod<String>('evaluate', {
      'id': id,
      'script': script,
    });
  }

  Future<String> getHtml() async =>
      await evaluate('document.documentElement.outerHTML') ?? '';

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _views.remove(id);
    await _channel.invokeMethod('dispose', {'id': id});
  }

  /// Alle Cookies für [url] aus dem gemeinsamen Cookie-Speicher, auch
  /// HttpOnly-Cookies wie PHPSESSID.
  static Future<List<({String name, String value})>> getCookies(
    String url,
  ) async {
    final list = await _channel.invokeListMethod<dynamic>('getCookies', {
      'url': url,
    });
    return [
      for (final entry in list ?? const [])
        (name: '${entry['name']}', value: '${entry['value']}'),
    ];
  }
}
