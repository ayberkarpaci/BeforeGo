import 'dart:async';

import 'package:before_go/models/checklist_item.dart';
import 'package:before_go/models/packing_session.dart';
import 'package:before_go/providers/session_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_session_service.dart';

class _NeverLoadingSessionService extends FakeSessionService {
  final controller = StreamController<List<PackingSession>>();

  @override
  Stream<List<PackingSession>> watchSessions(String uid) => controller.stream;
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  test('drops recent forgets and label after 5 clean sessions', () async {
    final seedSession = PackingSession(
      id: 'session-0',
      checklistId: 'gym',
      checklistTitle: 'Gym',
      packedAt: DateTime(2026, 12, 1),
      forgottenItemIds: const <String>['charger'],
      forgottenItemNames: const <String>['Charger'],
    );
    final service = FakeSessionService(<PackingSession>[seedSession]);
    final provider = SessionProvider(service);
    addTearDown(provider.dispose);

    provider.setUser('u1');
    await _flush();

    List<ChecklistItem> items = const <ChecklistItem>[
      ChecklistItem(
        id: 'charger',
        name: 'Charger',
        totalForgets: 1,
        recentForgets: 1,
      ),
    ];

    for (int i = 0; i < 4; i++) {
      final error = await provider.finishPacking('gym', 'Gym', items: items);
      expect(error, isNull);
      await _flush();
      items = service.lastScoredItems!;
      expect(items.single.totalForgets, 1);
      expect(items.single.recentForgets, 1);
      expect(items.single.isOftenForgotten, isTrue);
    }


    final error = await provider.finishPacking('gym', 'Gym', items: items);
    expect(error, isNull);
    await _flush();
    items = service.lastScoredItems!;

    expect(items.single.totalForgets, 1);
    expect(items.single.recentForgets, 0);
    expect(items.single.isOftenForgotten, isFalse);
    expect(items.single.score, 1);
  });

  test('does not recalculate scores while sessions are loading', () async {
    final service = _NeverLoadingSessionService();
    addTearDown(service.controller.close);
    final provider = SessionProvider(service);
    addTearDown(provider.dispose);

    provider.setUser('u1');
    expect(provider.isLoading, isTrue);

    const items = <ChecklistItem>[
      ChecklistItem(
        id: 'charger',
        name: 'Charger',
        totalForgets: 2,
        recentForgets: 1,
      ),
    ];

    final error = await provider.finishPacking('gym', 'Gym', items: items);
    expect(error, isNull);
    expect(service.lastScoredItems, isNull);
  });

  test('does not recalculate scores when sessions failed to load', () async {
    final service = FakeSessionService()..loadError = Exception('offline');
    final provider = SessionProvider(service);
    addTearDown(provider.dispose);

    provider.setUser('u1');
    await _flush();
    expect(provider.error, isNotNull);

    const items = <ChecklistItem>[
      ChecklistItem(
        id: 'charger',
        name: 'Charger',
        totalForgets: 2,
        recentForgets: 1,
      ),
    ];

    final error = await provider.finishPacking('gym', 'Gym', items: items);
    expect(error, isNull);
    expect(service.lastScoredItems, isNull);
  });
}