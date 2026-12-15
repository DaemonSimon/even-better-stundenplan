import 'dart:convert';
import 'dart:typed_data';

import 'package:better_stundenplan/services/mensa_qr.dart';
import 'package:image/image.dart' as img;
import 'package:zxing2/qrcode.dart';

import 'package:better_stundenplan/pages/mensa_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const png =
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNgYGD4DwABBAEAwS2OUAAAAABJRU5ErkJggg==';

  Widget app() =>
      MaterialApp(home: MensaPage(webViewBuilder: (_) => const Text('web')));

  testWidgets('ohne gespeicherten QR-Code ist der Knopf deaktiviert', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final b = tester.widget<IconButton>(find.byKey(const Key('mensaQrButton')));
    expect(b.onPressed, isNull);
  });

  testWidgets('gespeicherter QR-Code wird angezeigt', (tester) async {
    SharedPreferences.setMockInitialValues({
      mensaQrPrefsKey: 'data:image/png;base64,$png',
    });
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mensaQrButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mensaQrImage')), findsOneWidget);
  });

  test('decodeDataUrl', () {
    expect(decodeDataUrl('data:image/png;base64,${base64Encode([1, 2])}'), [
      1,
      2,
    ]);
    expect(decodeDataUrl('müll'), isNull);
  });

  const loginHtml =
      '<a href="https://iserv.bbshus.de/iserv/oauth/v2/auth?state=a">GuS</a>'
      '<a href="https://bbs-papenburg.eu/iserv/oauth/v2/auth?state=z&amp;x=1">T</a>';
  final loginBase = Uri.parse('https://smartmensa.bbs-papenburg.de/login.php');

  test('findSchoolLoginUrl wählt die Schule nach Account', () {
    expect(findSchoolLoginUrl(loginHtml, loginBase), isNull);
    final t = findSchoolLoginUrl(loginHtml, loginBase, iservUser: 'max.m')!;
    expect(t.host, 'bbs-papenburg.eu');
    expect(t.queryParameters['state'], 'z');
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
      'iserv.bbshus.de',
    );
  });

  test('filterSearchLinks filtert Herkunft und gefährliche Links', () {
    final base = Uri.parse('https://smartmensa.bbs-papenburg.de/index.php');
    final r = filterSearchLinks([
      '/ticket.php',
      '/ticket.php#x',
      'https://smartmensa.bbs-papenburg.de/bestellungen.php',
      'https://evil.example/a.php',
      '/logout.php',
      '/bestellung.php?action=storno&id=1',
      '/Abmelden.php',
      '/x.php?delete=1',
      '/menu.pdf',
      'mailto:a@b.de',
    ], base).map((u) => u.path).toList();
    expect(r, ['/ticket.php', '/bestellungen.php']);
  });

  test('decodeQrText liest einen synthetischen QR-Code', () {
    final m = Encoder.encode('MENSA-123', ErrorCorrectionLevel.l).matrix!;
    const scale = 6;
    final image = img.Image(width: m.width * scale, height: m.height * scale);
    img.fill(image, color: img.ColorRgb8(255, 255, 255));
    for (var y = 0; y < m.height * scale; y++) {
      for (var x = 0; x < m.width * scale; x++) {
        if (m.get(x ~/ scale, y ~/ scale) == 1) {
          image.setPixelRgb(x, y, 0, 0, 0);
        }
      }
    }
    final png = Uint8List.fromList(img.encodePng(image));
    expect(decodeQrText(png), 'MENSA-123');
    final blank = img.Image(width: 50, height: 50);
    expect(decodeQrText(Uint8List.fromList(img.encodePng(blank))), isNull);
    expect(decodeQrText(Uint8List.fromList([1, 2, 3])), isNull);
  });
}
