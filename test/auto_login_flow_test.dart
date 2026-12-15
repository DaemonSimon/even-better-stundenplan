import 'package:better_stundenplan/services/timetable_web_login.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final page = Uri.parse('https://login.microsoftonline.com/login.srf');
  const html =
      '<form action="/appverify"><input type="submit" id="idSIButton9" '
      'value="Continue"><input type="button" id="idBtn_Back"></form>';

  AutoLoginFlow flow(List<String> scripts) => AutoLoginFlow(
    user: 'max.muster',
    password: 'pw',
    loadUrl: (_) {},
    evaluate: (script) async {
      scripts.add(script);
      return null;
    },
  );

  test(
    'mehrere Lade-Meldungen derselben Seite zählen als ein Versuch',
    () async {
      final scripts = <String>[];
      final f = flow(scripts);
      var t = DateTime(2026, 12, 15, 13);
      f.now = () => t;

      // Fünf Meldungen innerhalb einer Sekunde: ein Klick, kein Handbetrieb.
      for (var i = 0; i < 5; i++) {
        expect(await f.onPage(page, html), LoginFlowAction.wait);
        t = t.add(const Duration(milliseconds: 200));
      }
      expect(scripts, hasLength(1));
    },
  );

  test('hängt eine Seite wirklich, geht es nach einigen Versuchen in den '
      'Handbetrieb', () async {
    final scripts = <String>[];
    final f = flow(scripts);
    var t = DateTime(2026, 12, 15, 13);
    f.now = () => t;

    final results = <LoginFlowAction>[];
    for (var i = 0; i < 5; i++) {
      results.add(await f.onPage(page, html));
      t = t.add(const Duration(seconds: 3));
    }
    expect(results.last, LoginFlowAction.manual);
    expect(scripts, hasLength(4));
  });

  test('Zwei-Faktor-Seite: die App fragt nach dem Code', () async {
    final f = flow([]);
    final action = await f.onPage(
      Uri.parse('https://bbs-papenburg.eu/iserv/auth/2fa'),
      '<form><input name="_auth_code" autocomplete="one-time-code">'
      '<button type="submit">Weiter</button></form>',
    );
    expect(action, LoginFlowAction.needsCode);
  });

  test(
    'Login-Formular kommt wieder: Passwort abgelehnt, kein 2. Versuch',
    () async {
      final scripts = <String>[];
      final f = flow(scripts);
      var t = DateTime(2026, 12, 15, 13);
      f.now = () => t;
      final login = Uri.parse('https://bbs-papenburg.eu/iserv/auth/login');
      const form =
          '<form><input name="_username"><input type="password" '
          'name="_password"><button type="submit">Anmelden</button></form>';
      expect(await f.onPage(login, form), LoginFlowAction.wait);
      t = t.add(const Duration(seconds: 3));
      expect(await f.onPage(login, form), LoginFlowAction.rejected);
      expect(scripts, hasLength(1));
    },
  );
}
