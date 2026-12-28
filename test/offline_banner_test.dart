import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:before_go/providers/connectivity_provider.dart';
import 'package:before_go/utils/app_theme.dart';
import 'package:before_go/widgets/offline_banner.dart';

import 'helpers/fake_connectivity_service.dart';

Widget _wrap(FakeConnectivityService service) {
  return ChangeNotifierProvider(
    create: (_) => ConnectivityProvider(service),
    child: MaterialApp(
      theme: AppTheme.light,
      home: const Scaffold(body: Column(children: [OfflineBanner()])),
    ),
  );
}

void main() {
  testWidgets('is hidden while online', (tester) async {
    await tester.pumpWidget(_wrap(FakeConnectivityService()));
    await tester.pumpAndSettle();

    expect(find.text(OfflineBanner.message), findsNothing);
  });

  testWidgets('shows when the phone starts offline', (tester) async {
    await tester.pumpWidget(_wrap(FakeConnectivityService(offline: true)));
    await tester.pumpAndSettle();

    expect(find.text(OfflineBanner.message), findsOneWidget);
    expect(find.byIcon(Icons.wifi_off), findsOneWidget);
  });

  testWidgets('appears and goes away with the connection', (tester) async {
    final service = FakeConnectivityService();
    await tester.pumpWidget(_wrap(service));
    await tester.pumpAndSettle();

    service.setOffline(true);
    await tester.pumpAndSettle();
    expect(find.text(OfflineBanner.message), findsOneWidget);

    service.setOffline(false);
    await tester.pumpAndSettle();
    expect(find.text(OfflineBanner.message), findsNothing);
  });

  testWidgets('does not overflow on a small phone with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(_wrap(FakeConnectivityService(offline: true)));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(OfflineBanner.message), findsOneWidget);
  });
}
