import 'package:better_stundenplan/services/iserv_session.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _base = 'https://schule.example.de/iserv';

void main() {
  test('removes the school domain', () {
    expect(
      iservAccountName(' max.mustermann@bbs-papenburg.eu '),
      'max.mustermann',
    );
    expect(
      iservAccountName('Max.Mustermann@BBS-Papenburg.eu'),
      'Max.Mustermann',
    );
  });

  test('keeps a plain name and other addresses', () {
    expect(iservAccountName(' max.mustermann '), 'max.mustermann');
    expect(iservAccountName('max@example.org'), 'max@example.org');
    expect(iservAccountName(''), '');
  });

  group('login', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
    });

    // IServ lehnt die ganze Adresse ab ("Anmeldung fehlgeschlagen!").
    for (final typed in ['max.mustermann', 'max.mustermann@bbs-papenburg.eu']) {
      test('sends only the account name for "$typed"', () async {
        String? sentUser;
        final session = IservSession(
          baseUrl: _base,
          client: MockClient((request) async {
            if (request.method == 'POST') {
              sentUser = request.bodyFields['_username'];
              return http.Response('<html>Dashboard</html>', 200);
            }
            return http.Response(
              '<form><input name="_username"></form>',
              200,
              request: request,
            );
          }),
        );

        expect(await session.login(typed, 'geheim'), isTrue);
        expect(sentUser, 'max.mustermann');
        final saved = await IservCredentialStore().read();
        expect(saved?.username, 'max.mustermann');
      });
    }
  });
}
