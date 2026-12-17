import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/models/checklist.dart';
import 'package:before_go/routes.dart';
import 'package:before_go/utils/app_theme.dart';

import 'helpers/fake_checklist_service.dart';

final Checklist gym = sampleChecklists.firstWhere((c) => c.id == 'gym');

/// Opens [route] for the gym checklist while the checklists come from
/// [service], the same way the detail screen opens it.
Future<void> openFor(
  WidgetTester tester,
  String route,
  FakeChecklistService service, {
  bool settle = true,
}) async {
  final navigatorKey = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    withChecklists(
      MaterialApp(
        navigatorKey: navigatorKey,
        theme: AppTheme.light,
        routes: AppRoutes.routes,
      ),
      service: service,
    ),
  );
  navigatorKey.currentState!.pushNamed(route, arguments: gym);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }
}

void main() {
  for (final route in [AppRoutes.packing, AppRoutes.forgotReport]) {
    group(route, () {
      testWidgets('shows a spinner while checklists load', (tester) async {
        await openFor(
          tester,
          route,
          FakeChecklistService()..neverLoads = true,
          settle: false,
        );

        expect(find.byType(CircularProgressIndicator), findsWidgets);
        expect(find.text('This checklist no longer exists'), findsNothing);
      });

      testWidgets('shows the error and loads again after Try again',
          (tester) async {
        final service = FakeChecklistService(sampleChecklists)
          ..loadError = offlineError();
        await openFor(tester, route, service);

        expect(find.textContaining('Check your internet connection'),
            findsOneWidget);

        service.loadError = null;
        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();

        expect(find.text('Towel'), findsOneWidget);
      });

      testWidgets('says so when the checklist was deleted', (tester) async {
        await openFor(tester, route, FakeChecklistService());

        expect(find.text('This checklist no longer exists'), findsOneWidget);
      });
    });
  }
}
