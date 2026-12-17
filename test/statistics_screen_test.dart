import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/models/packing_session.dart';
import 'package:before_go/screens/statistics_screen.dart';
import 'package:before_go/utils/app_theme.dart';
import 'package:before_go/widgets/stat_tile.dart';

import 'helpers/fake_checklist_service.dart';
import 'helpers/fake_session_service.dart';

/// Two packing sessions in the last week with three forgotten items.
List<PackingSession> recentSessions() {
  final now = DateTime.now();
  return [
    PackingSession(
      id: 's1',
      checklistId: 'library',
      checklistTitle: 'Library',
      packedAt: now.subtract(const Duration(days: 1)),
      forgottenItemIds: const ['l1', 'l2'],
      forgottenItemNames: const ['Laptop charger', 'Headphones'],
    ),
    PackingSession(
      id: 's2',
      checklistId: 'gym',
      checklistTitle: 'Gym',
      packedAt: now.subtract(const Duration(days: 3)),
      forgottenItemIds: const ['g1'],
      forgottenItemNames: const ['Towel'],
    ),
  ];
}

Future<void> pumpStatistics(
  WidgetTester tester,
  FakeSessionService sessions,
) async {
  await tester.pumpWidget(
    withChecklists(
      MaterialApp(theme: AppTheme.light, home: const StatisticsScreen()),
      sessions: sessions,
    ),
  );
  await tester.pumpAndSettle();
}

String tileValue(WidgetTester tester, String label) => tester
    .widget<StatTile>(
        find.byWidgetPredicate((w) => w is StatTile && w.label == label))
    .value;

void main() {
  testWidgets('Statistics counts the saved sessions and forgets',
      (tester) async {
    await pumpStatistics(tester, FakeSessionService(recentSessions()));

    expect(tileValue(tester, 'total sessions'), '2');
    expect(tileValue(tester, 'total forgets'), '3');
    expect(find.text('MOST FORGOTTEN'), findsOneWidget);
    expect(find.text('Laptop charger'), findsOneWidget);
  });

  testWidgets('Statistics shows the empty state before the first session',
      (tester) async {
    await pumpStatistics(tester, FakeSessionService());

    expect(find.text('Pack a checklist to see your statistics'), findsOneWidget);
  });

  testWidgets('Statistics shows an error when sessions cannot load',
      (tester) async {
    await pumpStatistics(
      tester,
      FakeSessionService()..loadError = offlineError(),
    );

    expect(find.textContaining('Could not load your packing sessions.'),
        findsOneWidget);
  });

  for (final size in const [Size(360, 640), Size(412, 915)]) {
    testWidgets(
        'Statistics with data has no overflow at '
        '${size.width.toInt()}x${size.height.toInt()}', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpStatistics(tester, FakeSessionService(recentSessions()));

      expect(tester.takeException(), isNull);
    });
  }
}
