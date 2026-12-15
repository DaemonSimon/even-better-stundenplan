import 'package:better_stundenplan/components/app_bottom_nav.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const tabs = [
    AppNavDestination(
      label: 'Tagesansicht',
      icon: Icons.view_agenda,
      selectedIcon: Icons.view_agenda,
    ),
    AppNavDestination(
      label: 'Hausaufgaben',
      icon: Icons.task,
      selectedIcon: Icons.task,
    ),
  ];

  Future<int?> pump(WidgetTester tester, TargetPlatform platform) async {
    int? tapped;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: platform),
        home: Scaffold(
          extendBody: true,
          bottomNavigationBar: AppBottomNav(
            destinations: tabs,
            selectedIndex: 0,
            onSelected: (i) => tapped = i,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Hausaufgaben'));
    return tapped;
  }

  testWidgets('Android: Material NavigationBar', (tester) async {
    final tapped = await pump(tester, TargetPlatform.android);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tapped, 1);
  });

  testWidgets('iOS: schwebende Glasleiste', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final tapped = await pump(tester, TargetPlatform.iOS);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.byTooltip('Tagesansicht'), findsOneWidget);
    expect(tapped, 1);
    debugDefaultTargetPlatformOverride = null;
  });
}
