import 'package:html/parser.dart' as html_parser;

const timetableHost = 'virtueller-stundenplan.org';
const timetableLoginUrl = 'https://virtueller-stundenplan.org/index.php';

/// Sucht auf der Login-Seite den Link des "Microsoft"-Knopfs
/// (login.microsoftonline.com/.../authorize) und löst ihn gegen [base] auf.
Uri? extractMicrosoftAuthorizeUrl(String html, Uri base) {
  final document = html_parser.parse(html);
  for (final a in document.querySelectorAll('a[href]')) {
    final href = a.attributes['href']!.replaceAll('&amp;', '&').trim();
    final uri = base.resolve(href);
    if (uri.host == 'login.microsoftonline.com' &&
        uri.path.contains('authorize')) {
      return uri;
    }
  }
  return null;
}

/// Gibt zurück, ob die Seite nach der Microsoft/IServ-Anmeldung eine
/// angemeldete Seite des Stundenplans ist: richtiger Host, nicht mehr die
/// Zwischenseite authorize.php und keine Login-Seite (Schülercode-Formular
/// bzw. Microsoft-Knopf). Der "grüne Knopf" auf authorize.php zählt damit
/// bewusst noch nicht als fertig; der Nutzer drückt ihn selbst.
bool looksLoggedIn(Uri url, String html) {
  if (url.host.toLowerCase() != timetableHost) return false;
  if (url.path.toLowerCase().contains('authorize.php')) return false;
  final lowered = html.toLowerCase();
  if (lowered.contains('schuelercode') && lowered.contains('formaction')) {
    return false;
  }
  if (lowered.contains('login.microsoftonline.com')) return false;
  return lowered.trim().isNotEmpty;
}
