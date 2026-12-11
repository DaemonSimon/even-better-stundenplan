import 'package:http/http.dart' as http;

/// Maximale Wartezeit pro HTTP-Request (Verbindung bzw. Antwort-Body),
/// damit schlechte Verbindungen schnell als Fehler enden statt endlos zu
/// hängen.
const Duration kHttpTimeout = Duration(seconds: 20);

/// User-Agent für Anfragen an die Schulseiten.
const String kUserAgent =
    'BetterStundenplan/1.5.11 (+https://github.com/LarvenStein/better-stundenplan)';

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
