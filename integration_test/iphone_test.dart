import 'package:better_stundenplan/components/class_card.dart';
import 'package:better_stundenplan/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Rundgang durch die App im iPhone-Simulator (GitHub Actions): meldet sich
/// mit dem Demo-Zugang an und macht unterwegs Bildschirmfotos.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> wait(WidgetTester tester, int seconds) async {
    for (var i = 0; i < seconds * 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await wait(tester, 1);
    await binding.takeScreenshot(name);
  }

  Future<bool> tapIfThere(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) return false;
    await tester.tap(finder.first);
    await wait(tester, 2);
    return true;
  }

  testWidgets('Rundgang mit Demo-Zugang', (tester) async {
    app.main();
    await wait(tester, 5);
    await shot(tester, '1-start');

    await tapIfThere(tester, find.text("Los geht's"));
    await shot(tester, '2-anmeldung');

    final fields = find.byType(TextFormField);
    expect(fields, findsAtLeastNWidgets(2));
    await tester.enterText(fields.at(0), 'demo');
    await tester.enterText(fields.at(1), 'demo');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await wait(tester, 5);

    // Restliche Schritte des Rundgangs überspringen.
    for (var i = 0; i < 8; i++) {
      if (await tapIfThere(tester, find.text('Zum Stundenplan'))) break;
      if (!await tapIfThere(tester, find.text('Überspringen'))) {
        await tapIfThere(tester, find.text('Weiter'));
      }
    }
    await wait(tester, 3);
    await shot(tester, '3-stundenplan');

    if (await tapIfThere(tester, find.byType(ClassCard))) {
      await shot(tester, '4-stunde');
    }
  });
}
