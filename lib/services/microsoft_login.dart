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

const schoolDomain = 'bbs-papenburg.eu';

/// Hängt login_hint/domain_hint an die Microsoft-Authorize-URL, damit
/// Microsoft die E-Mail-Seite überspringt und zu IServ weiterleitet.
Uri withLoginHints(Uri authorize, String? iservUser) {
  final user = iservUser?.trim() ?? '';
  final params = Map<String, String>.from(authorize.queryParameters);
  var domain = schoolDomain;
  if (user.isNotEmpty) {
    if (user.contains('@')) {
      domain = user.split('@').last.toLowerCase();
      params['login_hint'] = user;
    } else {
      params['login_hint'] = '$user@$schoolDomain';
    }
  }
  params['domain_hint'] = domain;
  return authorize.replace(queryParameters: params);
}

/// Baut aus (Name, Wert)-Paaren einen Cookie-Header; PHPSESSID zuerst,
/// doppelte Namen nur einmal.
String buildCookieHeader(Iterable<({String name, String value})> cookies) {
  final seen = <String, String>{};
  for (final c in cookies) {
    if (c.name.isEmpty) continue;
    seen.putIfAbsent(c.name, () => c.value);
  }
  final names = seen.keys.toList()
    ..sort((a, b) {
      if (a == 'PHPSESSID') return b == 'PHPSESSID' ? 0 : -1;
      if (b == 'PHPSESSID') return 1;
      return 0;
    });
  return names.map((n) => '$n=${seen[n]}').join('; ');
}

enum LoginStep {
  timetableLogin,
  microsoftEmail,
  microsoftStaySignedIn,
  microsoftOther,
  iservLogin,
  iservConsent,
  timetableAuthorize,
  done,
  unknown,
}

final RegExp consentButtonPattern = RegExp(
  r'autoris|zulassen|erlauben|allow|akzeptieren|bestätigen|authorize',
  caseSensitive: false,
);

/// Erkennt anhand von URL und HTML, in welchem Schritt der Anmeldung die
/// Seite ist.
LoginStep detectLoginStep(Uri url, String html) {
  final host = url.host.toLowerCase();
  final doc = html_parser.parse(html);
  if (host == timetableHost || host == 'www.$timetableHost') {
    if (url.path.toLowerCase().contains('authorize.php')) {
      return LoginStep.timetableAuthorize;
    }
    if (extractMicrosoftAuthorizeUrl(html, url) != null) {
      return LoginStep.timetableLogin;
    }
    return looksLoggedIn(url, html) ? LoginStep.done : LoginStep.unknown;
  }
  if (host.endsWith('microsoftonline.com') || host.endsWith('live.com')) {
    if (doc.querySelector('#idBtn_Back') != null ||
        RegExp(
          r'angemeldet bleiben|stay signed in',
          caseSensitive: false,
        ).hasMatch(html)) {
      return LoginStep.microsoftStaySignedIn;
    }
    if (doc.querySelector('input[name=passwd]') == null &&
        doc.querySelector('input[name=loginfmt]') != null) {
      return LoginStep.microsoftEmail;
    }
    return LoginStep.microsoftOther;
  }
  if (host.contains('bbs-papenburg')) {
    // Login-Formular: auch auf der SAML-Seite (/iserv/samlprovider/...),
    // deren Felder anders heißen können.
    if (doc.querySelector('input[type=password], input[name=_password]') !=
        null) {
      return LoginStep.iservLogin;
    }
    for (final b in doc.querySelectorAll('button, input[type=submit]')) {
      final text = '${b.text} ${b.attributes['value'] ?? ''}';
      if (consentButtonPattern.hasMatch(text)) return LoginStep.iservConsent;
    }
  }
  return LoginStep.unknown;
}

String _js(String v) => v
    .replaceAll(r'\', r'\\')
    .replaceAll("'", r"\'")
    .replaceAll('\n', r'\n')
    .replaceAll('\r', '');

/// JavaScript für den automatischen Schritt, oder null (nicht automatisierbar).
/// Das Passwort steckt nur im Skript für die Web-Ansicht und wird nie geloggt.
String? loginStepScript(
  LoginStep step, {
  String? microsoftUser,
  String? iservUser,
  String? iservPassword,
}) {
  switch (step) {
    case LoginStep.microsoftEmail:
      if (microsoftUser == null || microsoftUser.isEmpty) return null;
      return "(function(){var f=document.querySelector('input[name=loginfmt]');"
          "if(!f)return;f.value='${_js(microsoftUser)}';"
          "f.dispatchEvent(new Event('input',{bubbles:true}));"
          "var b=document.querySelector('#idSIButton9');if(b)b.click();})();";
    case LoginStep.microsoftStaySignedIn:
      return "(function(){var b=document.querySelector('#idSIButton9');"
          "if(b)b.click();})();";
    case LoginStep.iservLogin:
      if (iservUser == null || iservPassword == null) return null;
      return "(function(){var p=document.querySelector('input[type=password],input[name=_password]');"
          "if(!p)return;var u=(p.form||document).querySelector("
          "'input[name=_username],input[type=text],input[type=email],"
          "input:not([type])');if(!u)return;"
          "u.value='${_js(iservUser)}';p.value='${_js(iservPassword)}';"
          "var f=u.form;var b=f&&f.querySelector('button[type=submit],"
          "input[type=submit]');if(b)b.click();else if(f)f.submit();})();";
    case LoginStep.iservConsent:
      return "(function(){var re=/${consentButtonPattern.pattern}/i;"
          "var bs=document.querySelectorAll('button,input[type=submit]');"
          "for(var i=0;i<bs.length;i++){var t=bs[i].innerText||bs[i].value||'';"
          "if(re.test(t)){bs[i].click();return t;}}})();";
    case LoginStep.timetableAuthorize:
      return "(function(){var bs=document.querySelectorAll("
          "'.btn-success,button.btn-success,input.btn-success');"
          "if(bs.length!==1)return 'count:'+bs.length;"
          "var t=bs[0].innerText||bs[0].value||'';bs[0].click();return t;})();";
    default:
      return null;
  }
}
