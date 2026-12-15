import 'dart:convert';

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
}
