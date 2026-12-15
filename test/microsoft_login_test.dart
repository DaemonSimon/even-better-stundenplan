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
}
