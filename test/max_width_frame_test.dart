import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:better_stundenplan/components/max_width_frame.dart';

void main() {
  Future<Size> pumpAt(WidgetTester tester, Size screen) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late Size seen;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MaxWidthFrame(child: child!),
        home: Builder(
          builder: (context) {
            seen = MediaQuery.sizeOf(context);
            return const Scaffold(body: SizedBox.expand(key: Key('page')));
          },
        ),
      ),
    );
    return seen;
  }

  testWidgets('phone: full width', (tester) async {
    final seen = await pumpAt(tester, const Size(412, 915));
    expect(seen.width, 412);
    expect(tester.getSize(find.byKey(const Key('page'))).width, 412);
  });

  testWidgets('phone in landscape (image viewer): full width', (tester) async {
    final seen = await pumpAt(tester, const Size(915, 412));
    expect(seen.width, 915);
  });

  testWidgets('tablet landscape: content capped and centered', (tester) async {
    final seen = await pumpAt(tester, const Size(1280, 800));
    // Seiten, die mit MediaQuery-Breite rechnen, sehen die schmale Breite.
    expect(seen.width, 640);
    final page = find.byKey(const Key('page'));
    expect(tester.getSize(page).width, 640);
    expect(tester.getTopLeft(page).dx, 320);
  });
}
