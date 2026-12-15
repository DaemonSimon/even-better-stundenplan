import 'package:better_stundenplan/services/http_timeout.dart';
import 'package:better_stundenplan/services/microsoft_login.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:better_stundenplan/pages/microsoft_login_page.dart';
import 'package:better_stundenplan/services/session_manager.dart';
import 'session_manager_test.dart' show InMemoryCredentialStorage;

void main() {
  final site = Uri.parse('https://virtueller-stundenplan.org/index.php');
  const loginHtml =
      '<html><body><form><input name="schuelercode" formaction="x"></form>'
      '<a href="https://login.microsoftonline.com/common/oauth2/v2.0/authorize'
      '?client_id=abc&amp;redirect_uri=https://x/authorize.php">Microsoft</a>'
      '</body></html>';

  test('Authorize-URL wird von der Login-Seite gelesen', () {
    final u = extractMicrosoftAuthorizeUrl(loginHtml, site)!;
    expect(u.host, 'login.microsoftonline.com');
    expect(u.queryParameters['client_id'], 'abc');
    expect(extractMicrosoftAuthorizeUrl('<a href="/x">a</a>', site), isNull);
  });

  test('Abschluss-Erkennung', () {
    const ok = '<html><body><table><tr><td>Mo</td></tr></table></body></html>';
    expect(looksLoggedIn(site, ok), isTrue);
    expect(looksLoggedIn(site, loginHtml), isFalse);
    expect(
      looksLoggedIn(
        Uri.parse('https://virtueller-stundenplan.org/authorize.php?code=1'),
        ok,
      ),
      isFalse,
    );
    expect(
      looksLoggedIn(Uri.parse('https://bbs-papenburg.eu/iserv'), ok),
      isFalse,
    );
  });

  test('User-Agent ist browserartig mit App-Kennung', () {
    expect(kUserAgent, kBrowserUserAgent);
    expect(kBrowserUserAgent, startsWith('Mozilla/5.0'));
    expect(kBrowserUserAgent, contains(' BetterStundenplan/'));
  });

  test('Cookie-Header und alte PHPSESSID-Speicherung', () {
    expect(cookieHeaderFor('abc'), 'PHPSESSID=abc');
    expect(cookieHeaderFor('a=1; PHPSESSID=x'), 'a=1; PHPSESSID=x');
    final h = buildCookieHeader([
      (name: 'lang', value: 'de'),
      (name: 'PHPSESSID', value: 'x'),
      (name: 'lang', value: 'en'),
    ]);
    expect(h, 'PHPSESSID=x; lang=de');
    expect(cookieNames(h), ['PHPSESSID', 'lang']);
  });

  test('Login-Hinweise an der Authorize-URL', () {
    final u = Uri.parse('https://login.microsoftonline.com/x/authorize?a=1');
    final h = withLoginHints(u, 'max.muster');
    expect(h.queryParameters['a'], '1');
    expect(h.queryParameters['login_hint'], 'max.muster@bbs-papenburg.eu');
    expect(h.queryParameters['domain_hint'], 'bbs-papenburg.eu');
    final h2 = withLoginHints(u, 'a@schule.de');
    expect(h2.queryParameters['login_hint'], 'a@schule.de');
    expect(h2.queryParameters['domain_hint'], 'schule.de');
  });

  group('Schritt-Erkennung', () {
    Uri ms() => Uri.parse('https://login.microsoftonline.com/x/authorize');
    final iserv = Uri.parse('https://iserv.bbs-papenburg.eu/iserv/auth/login');

    test('Stundenplan-Seiten', () {
      expect(detectLoginStep(site, loginHtml), LoginStep.timetableLogin);
      expect(
        detectLoginStep(
          Uri.parse('https://virtueller-stundenplan.org/authorize.php?c=1'),
          '<button class="btn btn-success">Weiter</button>',
        ),
        LoginStep.timetableAuthorize,
      );
      expect(
        detectLoginStep(site, '<table><tr><td>Mo</td></tr></table>'),
        LoginStep.done,
      );
    });

    test('Microsoft-Seiten', () {
      expect(
        detectLoginStep(ms(), '<input name="loginfmt">'),
        LoginStep.microsoftEmail,
      );
      expect(
        detectLoginStep(ms(), '<input name="loginfmt"><input name="passwd">'),
        LoginStep.microsoftOther,
      );
      expect(
        detectLoginStep(ms(), '<div>Angemeldet bleiben?</div>'),
        LoginStep.microsoftStaySignedIn,
      );
      expect(detectLoginStep(ms(), '<p>Code</p>'), LoginStep.microsoftOther);
    });

    test('IServ-Seiten', () {
      expect(
        detectLoginStep(
          iserv,
          '<form><input name="_username"><input name="_password"></form>',
        ),
        LoginStep.iservLogin,
      );
      expect(
        detectLoginStep(iserv, '<form><button>Autorisieren</button></form>'),
        LoginStep.iservConsent,
      );
      // "Anmeldung erforderlich": Login-Formular im iframe.
      expect(
        detectLoginStep(
          Uri.parse('https://bbs-papenburg.eu/iserv/samlprovider/plogon'),
          '<title>Anmeldung erforderlich</title><iframe '
          'class="iserv-locked-iframe-fullscreen" '
          'src="/iserv/app/locked/login"></iframe>'
          '<form id="last-request-form" method="post"></form>',
        ),
        LoginStep.iservLogin,
      );
      // IServ-Freigabe für AzureAD (SAML): Knopf "Legitimieren".
      expect(
        detectLoginStep(
          Uri.parse('https://bbs-papenburg.eu/iserv/samlprovider/plogon'),
          '<form><input type="checkbox" name="remember">'
          '<button type="submit">Legitimieren</button></form>',
        ),
        LoginStep.iservConsent,
      );
      expect(detectLoginStep(iserv, '<p>x</p>'), LoginStep.unknown);
    });

    test('Seitenbeschreibung fürs Protokoll enthält keine Feldwerte', () {
      final text = describePage(
        '<title>Login</title><form action="/x/y?a=1">'
        '<input type="password" value="geheim"><button>Weiter</button></form>',
      );
      expect(text, contains('Login'));
      expect(text, contains('/x/y'));
      expect(text, contains('Weiter'));
      expect(text, isNot(contains('geheim')));
    });
  });

  test('Skripte pro Schritt', () {
    final login = loginStepScript(
      LoginStep.iservLogin,
      iservUser: "o'neil",
      iservPassword: 'pw',
    )!;
    expect(login, contains(r"o\'neil"));
    expect(login, contains('_password'));
    expect(login, contains('contentDocument'));
    expect(loginStepScript(LoginStep.iservLogin), isNull);
    expect(
      loginStepScript(LoginStep.microsoftEmail, microsoftUser: 'a@b.de'),
      contains('idSIButton9'),
    );
    expect(
      loginStepScript(LoginStep.timetableAuthorize),
      contains('btn-success'),
    );
    expect(
      loginStepScript(LoginStep.timetableAuthorize),
      contains('angemeldet bleiben'),
    );
    expect(loginStepScript(LoginStep.iservConsent), contains('legitim'));
    expect(loginStepScript(LoginStep.iservConsent), contains('checkbox'));
    expect(loginStepScript(LoginStep.unknown), isNull);
  });

  testWidgets('Seite übernimmt Sitzung nach erkannter Anmeldung', (t) async {
    final storage = InMemoryCredentialStorage();
    final manager = SessionManager(
      storage: storage,
      client: MockClient((_) async => http.Response('ok', 200)),
    );
    late void Function(Uri, String) report;
    var popped = false;
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () async {
              popped =
                  await Navigator.of(c).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => MicrosoftLoginPage(
                        sessionManager: manager,
                        readSessionId: () async => 'abc123',
                        webViewBuilder: (_, cb) {
                          report = cb;
                          return const Text('web');
                        },
                      ),
                    ),
                  ) ??
                  false;
            },
            child: const Text('go'),
          ),
        ),
      ),
    );
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    report(
      Uri.parse('https://virtueller-stundenplan.org/authorize.php'),
      '<p>x</p>',
    );
    await t.pumpAndSettle();
    expect(popped, isFalse);
    report(site, '<table></table>');
    await t.pumpAndSettle();
    expect(popped, isTrue);
    expect(manager.sessionId, 'abc123');
  });

  test('IServ-SAML-Anmeldeseite mit anderen Feldnamen wird erkannt', () {
    final saml = Uri.parse(
      'https://bbs-papenburg.eu/iserv/samlprovider/plogon?x=1',
    );
    const html =
        '<form method="post"><input type="text" name="login">'
        '<input type="password" name="pw"><button type="submit">Anmelden'
        '</button></form>';
    expect(detectLoginStep(saml, html), LoginStep.iservLogin);
  });
}
