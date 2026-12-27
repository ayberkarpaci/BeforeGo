import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/screens/main_shell.dart';
import 'package:before_go/utils/app_theme.dart';
import 'package:before_go/widgets/offline_banner.dart';

import 'helpers/fake_checklist_service.dart';
import 'helpers/fake_connectivity_service.dart';

void main() {
  testWidgets('the offline banner is on every tab and goes away when online', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final connectivity = FakeConnectivityService(offline: true);
    await tester.pumpWidget(
      withChecklists(
        MaterialApp(theme: AppTheme.light, home: const MainShell()),
        connectivity: connectivity,
      ),
    );
    await tester.pumpAndSettle();

    for (final tab in ['Checklists', 'Stats', 'Settings']) {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(tab),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(OfflineBanner.message), findsOneWidget, reason: tab);
    }

    connectivity.setOffline(false);
    await tester.pumpAndSettle();

    expect(find.text(OfflineBanner.message), findsNothing);
  });
}
