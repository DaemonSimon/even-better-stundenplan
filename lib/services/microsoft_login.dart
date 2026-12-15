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
  iservTwoFactor,
  iservConsent,
  timetableAuthorize,
  done,
  unknown,
}

/// Eingabefeld für einen Zwei-Faktor-Code (IServ), ohne versteckte Felder.
const otpInputSelector =
    'input[autocomplete=one-time-code],'
    'input[name*=code]:not([type=hidden]):not([type=password]),'
    'input[name*=Code]:not([type=hidden]):not([type=password]),'
    'input[name*=otp]:not([type=hidden]),'
    'input[name*=totp]:not([type=hidden]),'
    'input[id*=otp]:not([type=hidden])';

/// Name des JavaScript-Handlers, über den das Login-Skript aus dem iframe
/// meldet: "twoFactor" oder "failed:" plus Meldung.
const iservLoginHandler = 'iservLogin';

const _lockedFrameSelector =
    'iframe.iserv-locked-iframe-fullscreen, iframe[src*="/iserv/app/locked"]';

final RegExp consentButtonPattern = RegExp(
  r'autoris|legitim|zulassen|erlauben|allow|akzeptieren|bestätigen|authorize',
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
    // Zwei-Faktor-Abfrage nach dem Passwort.
    if (doc.querySelector(otpInputSelector) != null &&
        doc.querySelector('input[type=password]') == null) {
      return LoginStep.iservTwoFactor;
    }
    // Login-Formular: auch auf der SAML-Seite (/iserv/samlprovider/...),
    // deren Felder anders heißen können.
    if (doc.querySelector('input[type=password], input[name=_password]') !=
        null) {
      return LoginStep.iservLogin;
    }
    // "Anmeldung erforderlich" (SAML für Microsoft): das Login-Formular
    // steckt in einem iframe (/iserv/app/locked/login).
    if (doc.querySelector(_lockedFrameSelector) != null) {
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
      // "Continue" bzw. "Angemeldet bleiben? Ja" (mit "Nicht mehr anzeigen").
      return "(function(){var c=document.querySelector("
          "'input[name=DontShowAgain],#KmsiCheckboxField');if(c)c.checked=true;"
          "var b=document.querySelector('#idSIButton9');"
          "if(b)b.click();})();";
    case LoginStep.iservLogin:
      if (iservUser == null || iservPassword == null) return null;
      // Formular auf der Seite selbst oder im iframe der Seite "Anmeldung
      // erforderlich". Der iframe lädt evtl. noch: bis zu 20 s nachsehen.
      return "(function(){var n=0;function go(){var d=document;"
          "var fr=document.querySelector('$_lockedFrameSelector');"
          "if(fr){try{d=fr.contentDocument;}catch(e){d=null;}}"
          "var p=d&&d.querySelector('input[type=password],input[name=_password]');"
          "if(!p){if(++n<40)setTimeout(go,500);return;}"
          "var u=(p.form||d).querySelector("
          "'input[name=_username],input[type=text],input[type=email],"
          "input:not([type])');if(!u)return;"
          "u.value='${_js(iservUser)}';p.value='${_js(iservPassword)}';"
          "var f=u.form;var b=f&&f.querySelector('button[type=submit],"
          "input[type=submit]');if(b)b.click();else if(f)f.submit();"
          // Im iframe lädt die Seite oben nicht neu: selbst nachsehen, ob
          // IServ einen Code will oder das Passwort ablehnt.
          "if(fr)setTimeout(watch,1500);}"
          "var w=0;function h(m){try{window.flutter_inappwebview.callHandler("
          "'$iservLoginHandler',m);}catch(e){}}"
          "function watch(){var fr2=document.querySelector('$_lockedFrameSelector');"
          "var d2=null;try{d2=fr2&&fr2.contentDocument;}catch(e){}"
          "if(!d2){return;}"
          "var o=d2.querySelector('$otpInputSelector');if(o&&!o.value&&"
          "!d2.querySelector('input[type=password]')){h('twoFactor');return;}"
          "var e=d2.querySelector('.alert-danger,.alert-error,.invalid-feedback');"
          "if(d2.querySelector('input[type=password]')&&e&&(e.innerText||'').trim())"
          "{h('failed:'+e.innerText.trim().slice(0,200));return;}"
          "if(++w<60)setTimeout(watch,500);}"
          "go();})();";
    case LoginStep.iservTwoFactor:
      return null;
    case LoginStep.iservConsent:
      // "Nicht erneut fragen" ankreuzen, damit die Freigabe nur einmal kommt.
      return "(function(){var re=/${consentButtonPattern.pattern}/i;"
          "var bs=document.querySelectorAll('button,input[type=submit]');"
          "for(var i=0;i<bs.length;i++){var t=bs[i].innerText||bs[i].value||'';"
          "if(re.test(t)){var f=bs[i].form;if(f){var cs=f.querySelectorAll("
          "'input[type=checkbox]');for(var j=0;j<cs.length;j++)"
          "cs[j].checked=true;}bs[i].click();return t;}}})();";
    case LoginStep.timetableAuthorize:
      // Zwei Knöpfe "bei Office365 abmelden/angemeldet bleiben und weiter":
      // angemeldet bleiben, damit die stille Neuanmeldung klappt. Sonst der
      // einzige grüne Knopf.
      return "(function(){var all=document.querySelectorAll("
          "'a,button,input[type=submit]');"
          "for(var i=0;i<all.length;i++){var t=(all[i].innerText||all[i].value||'');"
          "if(/angemeldet bleiben/i.test(t)){all[i].click();return t;}}"
          "var bs=document.querySelectorAll("
          "'.btn-success,button.btn-success,input.btn-success');"
          "if(bs.length!==1)return 'count:'+bs.length;"
          "var t=bs[0].innerText||bs[0].value||'';bs[0].click();return t;})();";
    default:
      return null;
  }
}

/// Kurzbeschreibung einer Seite fürs Protokoll: Titel, Formularziele und
/// Knopftexte. Keine Feldwerte, also nie Passwörter.
String describePage(String html) {
  final doc = html_parser.parse(html);
  final title = doc.querySelector('title')?.text.trim() ?? '';
  final forms = [
    for (final f in doc.querySelectorAll('form'))
      Uri.tryParse(f.attributes['action'] ?? '')?.path ?? '?',
  ];
  final buttons = [
    for (final b in doc.querySelectorAll('button, input[type=submit], a.btn'))
      '${b.text.trim()}${b.attributes['value'] ?? ''}'.replaceAll(
        RegExp(r'\s+'),
        ' ',
      ),
  ];
  return 'titel="$title" formulare=$forms knoepfe=$buttons';
}

/// JavaScript, das den Zwei-Faktor-[code] einträgt und absendet, auf der
/// Seite selbst oder im iframe von "Anmeldung erforderlich".
String twoFactorCodeScript(String code) =>
    "(function(){var d=document;"
    "var fr=document.querySelector('$_lockedFrameSelector');"
    "if(fr){try{d=fr.contentDocument||d;}catch(e){}}"
    "var c=d.querySelector('$otpInputSelector');if(!c)return 'kein Feld';"
    "c.value='${_js(code)}';c.dispatchEvent(new Event('input',{bubbles:true}));"
    "var f=c.form;var b=f&&f.querySelector('button[type=submit],"
    "input[type=submit]');if(b)b.click();else if(f)f.submit();"
    // Im iframe: Kommt das Code-Feld leer wieder, war der Code falsch.
    "if(fr){var w=0;(function watch(){var d2=null;try{d2=fr.contentDocument;}"
    "catch(e){}var c2=d2&&d2.querySelector('$otpInputSelector');"
    "if(c2&&!c2.value){try{window.flutter_inappwebview.callHandler("
    "'$iservLoginHandler','twoFactor');}catch(e){}return;}"
    "if(++w<60)setTimeout(watch,500);})();}"
    "return 'ok';})();";
