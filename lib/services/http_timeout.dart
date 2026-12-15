import 'package:http/http.dart' as http;

/// Maximale Wartezeit pro HTTP-Request (Verbindung bzw. Antwort-Body),
/// damit schlechte Verbindungen schnell als Fehler enden statt endlos zu
/// hängen.
const Duration kHttpTimeout = Duration(seconds: 20);

/// Browser-ähnlicher User-Agent (mobiles Chrome + App-Kennung). Wird für die
/// Web-Anmeldung UND alle Anfragen an virtueller-stundenplan.org verwendet,
/// damit eine an den User-Agent gebundene Sitzung gültig bleibt.
const String kBrowserUserAgent =
    'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 '
    '(KHTML, like Gecko) Chrome/143.0.0.0 Mobile Safari/537.36 '
    'BetterStundenplan/1.5.13';

/// User-Agent für Anfragen an die Schulseiten.
const String kUserAgent = kBrowserUserAgent;

/// Cookie-Header aus dem gespeicherten Sitzungswert: alte Installationen
/// speichern nur die PHPSESSID, die Web-Anmeldung einen ganzen Header
/// ("name=wert; name2=wert2").
String cookieHeaderFor(String stored) =>
    stored.contains('=') ? stored : 'PHPSESSID=$stored';

/// Schickt [request] und liest die Antwort vollständig – beides mit
/// [timeout]. Wirft bei Überschreitung eine `TimeoutException`.
Future<http.Response> sendWithTimeout(
  http.Client client,
  http.BaseRequest request, {
  Duration timeout = kHttpTimeout,
}) async {
  final streamed = await client.send(request).timeout(timeout);
  return http.Response.fromStream(streamed).timeout(timeout);
}

/// Nur die Cookie-Namen (nie die Werte) eines Sitzungswerts, für Diagnose.
List<String> cookieNames(String stored) => cookieHeaderFor(stored)
    .split(';')
    .map((c) => c.split('=').first.trim())
    .where((n) => n.isNotEmpty)
    .toList();
