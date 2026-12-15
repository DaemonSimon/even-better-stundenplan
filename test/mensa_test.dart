import 'dart:convert';
import 'dart:io';

import 'package:better_stundenplan/pages/mensa_page.dart';
import 'package:better_stundenplan/services/mensa_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

String fixture() => File('test/fixtures/mensa_index.html').readAsStringSync();

class _FakeService implements MensaService {
  _FakeService(this.data);
  MensaData data;
  Object? error;
  final submitted = <MensaForm>[];

  @override
  Future<MensaData> fetch() async {
    if (error != null) throw error!;
    return data;
  }

  @override
  Future<MensaData> submit(MensaForm form) async {
    submitted.add(form);
    return data;
  }
}

void main() {
  const loginHtml =
      '<a href="https://bbs-papenburg.eu/iserv/oauth/v2/auth?client_id=a&amp;state=t">T</a>'
      '<a href="https://bbshus.de/iserv/oauth/v2/auth?client_id=b&amp;state=g">G</a>';
  final loginBase = Uri.parse('https://smartmensa.bbs-papenburg.de/login.php');

  test('findSchoolLoginUrl wählt die Schule nach Account', () {
    expect(findSchoolLoginUrl(loginHtml, loginBase), isNull);
    expect(
      findSchoolLoginUrl(loginHtml, loginBase, iservUser: 'max.m')!.host,
      'bbs-papenburg.eu',
    );
    expect(
      findSchoolLoginUrl(
        loginHtml,
        loginBase,
        iservUser: 'a@bbs-papenburg.eu',
      )!.host,
      'bbs-papenburg.eu',
    );
    expect(
      findSchoolLoginUrl(loginHtml, loginBase, iservUser: 'a@bbshus.de')!.host,
      'bbshus.de',
    );
  });

  group('Parser', () {
    final data = parseMensaPage(fixture());

    test('Tage, Gerichte, Preis, Allergene', () {
      expect(data.meals.map((m) => m.name), [
        'Testeintopf',
        'Testpasta',
        'Testsuppe',
      ]);
      expect(data.meals.map((m) => m.day), [
        'Montag, 14.12.',
        'Dienstag, 15.12.',
        'Dienstag, 15.12.',
      ]);
      final m = data.meals.first;
      expect(m.price, '4,00 €');
      expect(m.description, 'mit Testwurst und Brötchen');
      expect(m.additives.map((a) => '${a.code}=${a.name}'), [
        'E=Sellerie',
        '3=Antioxidationsmittel',
      ]);
      expect(
        m.imageUrl,
        'https://smartmensa.bbs-papenburg.de/img/meals/meal_test1.png',
      );
      expect(m.status, 'Zu spät');
      expect(m.orderForm, isNull);
      expect(data.meals[1].vegetarian, isTrue);
    });

    test('Bestellformular', () {
      final f = data.meals[1].orderForm!;
      expect(f.action, 'https://smartmensa.bbs-papenburg.de/index.php');
      expect(f.fields, {'csrf': 'testcsrf0000', 'order_meal_plan_id': '901'});
      expect(data.meals[1].ordered, isFalse);
    });

    test('bestellt: QR-Code und Stornoformular', () {
      final m = data.meals[2];
      expect(m.ordered, isTrue);
      expect(m.qrCode, 'TEST-CODE-4711');
      expect(m.cancelForm!.fields['cancel_order_id'], '55');
      expect(data.orders, hasLength(1));
    });

    test('Legende und Zwischenspeicher-Roundtrip', () {
      expect(data.allergens.map((a) => a.code), ['A', 'E']);
      expect(data.additives.single.name, 'Antioxidationsmittel');
      final again = MensaData.fromJson(
        jsonDecode(jsonEncode(data.toJson())) as Map<String, dynamic>,
      );
      expect(again.meals[2].qrCode, 'TEST-CODE-4711');
      expect(again.meals[1].orderForm!.fields['order_meal_plan_id'], '901');
    });
  });

  group('Anmeldung', () {
    const iservLogin =
        '<form method="post" action="/iserv/auth/auth?client_id=a">'
        '<input name="_username"><input type="password" name="_password">'
        '<input type="hidden" name="_csrf_token" value="tok"></form>';

    MockClient mock(
      List<String> log, {
      bool wrongPassword = false,
      bool metaRefresh = false,
    }) {
      var loggedIn = false;
      return MockClient((req) async {
        log.add('${req.method} ${req.url.host}${req.url.path}');
        final u = req.url;
        if (u.host == 'smartmensa.bbs-papenburg.de') {
          if (u.path == '/index.php') {
            return loggedIn || req.headers['cookie']?.contains('AUTH=1') == true
                ? http.Response(
                    fixture(),
                    200,
                    headers: {'content-type': 'text/html; charset=utf-8'},
                  )
                : http.Response('', 302, headers: {'location': 'login.php'});
          }
          if (u.path == '/login.php') {
            return http.Response(
              loginHtml,
              200,
              headers: {'set-cookie': 'PHPSESSID=abc; path=/; HttpOnly'},
            );
          }
          if (u.path == '/callback.php') {
            expect(req.headers['cookie'], contains('PHPSESSID=abc'));
            loggedIn = true;
            return http.Response(
              '',
              302,
              headers: {
                'location': 'index.php',
                'set-cookie': 'AUTH=1; path=/',
              },
            );
          }
        }
        if (u.host == 'bbs-papenburg.eu') {
          if (u.path == '/iserv/oauth/v2/auth') {
            return http.Response(
              '',
              302,
              headers: {'location': '/iserv/auth/login?_target_path=x'},
            );
          }
          if (u.path == '/iserv/auth/login') {
            return http.Response(iservLogin, 200);
          }
          if (u.path == '/iserv/auth/auth' && req.method == 'POST') {
            expect(req.bodyFields['_username'], 'max.m');
            expect(req.bodyFields['_password'], 'geheim');
            expect(req.bodyFields['_csrf_token'], 'tok');
            if (wrongPassword) return http.Response(iservLogin, 200);
            // So macht es das echte IServ: 200 mit Meta-Refresh.
            if (metaRefresh) {
              return http.Response(
                '<html><head><meta http-equiv="refresh" content="0;url='
                'https://smartmensa.bbs-papenburg.de/callback.php?state=s'
                '&amp;code=1"></head></html>',
                200,
              );
            }
            return http.Response(
              '',
              302,
              headers: {
                'location':
                    'https://smartmensa.bbs-papenburg.de/callback.php?code=1',
              },
            );
          }
        }
        return http.Response('nicht gefunden', 404);
      });
    }

    test('Login per HTTP bis zur Speiseplan-Seite', () async {
      SharedPreferences.setMockInitialValues({});
      final log = <String>[];
      final c = MensaClient(
        client: mock(log),
        readCredentials: () async =>
            (username: 'max.m@bbs-papenburg.eu', password: 'geheim'),
      );
      final data = await c.fetch();
      expect(data.meals, hasLength(3));
      expect(log, contains('POST bbs-papenburg.eu/iserv/auth/auth'));
      expect(log.last, 'GET smartmensa.bbs-papenburg.de/index.php');
      expect((await MensaData.readCache())!.meals, hasLength(3));
    });

    test('folgt der Meta-Refresh-Weiterleitung von IServ', () async {
      SharedPreferences.setMockInitialValues({});
      final log = <String>[];
      final c = MensaClient(
        client: mock(log, metaRefresh: true),
        readCredentials: () async => (username: 'max.m', password: 'geheim'),
      );
      final data = await c.fetch();
      expect(data.meals, hasLength(3));
      expect(log, contains('GET smartmensa.bbs-papenburg.de/callback.php'));
    });

    test('falsches Passwort und fehlende Zugangsdaten', () async {
      final bad = MensaClient(
        client: mock([], wrongPassword: true),
        readCredentials: () async => (username: 'max.m', password: 'geheim'),
      );
      expect(bad.fetch(), throwsA(isA<MensaException>()));
      final none = MensaClient(
        client: mock([]),
        readCredentials: () async => null,
      );
      expect(none.fetch(), throwsA(isA<MensaNoCredentialsException>()));
    });
  });

  group('Seite', () {
    void tall(WidgetTester t) {
      t.view.physicalSize = const Size(800, 4000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
    }

    Widget app(MensaService s) => MaterialApp(home: MensaPage(service: s));

    testWidgets('QR-Bereich erscheint nur mit Bestellung', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tall(tester);
      await tester.pumpWidget(app(_FakeService(parseMensaPage(fixture()))));
      await tester.pumpAndSettle();
      expect(find.text('Deine Bestellung'), findsOneWidget);
      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.text('Dienstag, 15.12.'), findsNWidgets(2));
      expect(find.text('Buchen'), findsOneWidget);
    });

    testWidgets('ohne Bestellung kein QR-Bereich', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final d = parseMensaPage(fixture());
      final none = MensaData(meals: d.meals.take(2).toList());
      await tester.pumpWidget(app(_FakeService(none)));
      await tester.pumpAndSettle();
      expect(find.byType(QrImageView), findsNothing);
      expect(find.text('Deine Bestellung'), findsNothing);
    });

    testWidgets('Buchen fragt nach und sendet das Formular', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final s = _FakeService(parseMensaPage(fixture()));
      tall(tester);
      await tester.pumpWidget(app(s));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buchen'));
      await tester.pumpAndSettle();
      expect(find.text('Jetzt verbindlich buchen?'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Buchen'),
        ),
      );
      await tester.pumpAndSettle();
      expect(s.submitted.single.fields['order_meal_plan_id'], '901');
    });

    testWidgets('offline: QR kommt aus dem Zwischenspeicher', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await parseMensaPage(fixture()).writeCache();
      final s = _FakeService(const MensaData(meals: []))
        ..error = const SocketException('weg');
      await tester.pumpWidget(app(s));
      await tester.pumpAndSettle();
      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.byKey(const Key('mensaOffline')), findsOneWidget);
    });

    testWidgets('ohne Zugangsdaten: Hinweis zur IServ-Anmeldung', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final s = _FakeService(const MensaData(meals: []))
        ..error = const MensaNoCredentialsException();
      await tester.pumpWidget(app(s));
      await tester.pumpAndSettle();
      expect(find.text('Mit IServ anmelden'), findsOneWidget);
    });
  });
}
