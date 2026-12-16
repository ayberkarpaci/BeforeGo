import 'package:before_go/models/checklist_item.dart';
import 'package:before_go/models/packing_session.dart';
import 'package:before_go/services/score_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('resets counts to zero when there are no sessions', () {
    final List<ChecklistItem> items = <ChecklistItem>[
      const ChecklistItem(
        id: 'item1',
        name: 'Charger',
        totalForgets: 3,
        recentForgets: 2,
      ),
    ];

    final List<ChecklistItem> result =
        ScoreCalculator.recalculate(items, <PackingSession>[]);

    expect(result.length, 1);
    expect(result[0].totalForgets, 0);
    expect(result[0].recentForgets, 0);
    expect(result[0].score, 0);
  });

  test('counts only last 5 sessions for recentForgets when more than 5 exist',
      () {
    final List<ChecklistItem> items = <ChecklistItem>[
      const ChecklistItem(id: 'item1', name: 'Water Bottle'),
    ];

    final List<PackingSession> sessions = <PackingSession>[];
    for (int day = 1; day <= 6; day++) {
      sessions.add(
        PackingSession(
          id: 'id$day',
          checklistId: 'checklistId1',
          checklistTitle: 'Gym',
          packedAt: DateTime(2026, 12, day),
          forgottenItemIds: day == 1 ? <String>['item1'] : <String>[],
          forgottenItemNames:
              day == 1 ? <String>['Water Bottle'] : <String>[],
        ),
      );
    }

    final List<ChecklistItem> result =
        ScoreCalculator.recalculate(items, sessions);

    expect(result[0].totalForgets, 1);
    expect(result[0].recentForgets, 0);
    expect(result[0].score, 1);
  });

  test('accumulates total and recent forgets across multiple sessions', () {
    final List<ChecklistItem> items = <ChecklistItem>[
      const ChecklistItem(id: 'item1', name: 'Water Bottle'),
      const ChecklistItem(id: 'item2', name: 'Earphones'),
    ];

    final List<PackingSession> sessions = <PackingSession>[
      PackingSession(
        id: 'id1',
        checklistId: 'checklistId1',
        checklistTitle: 'Gym',
        packedAt: DateTime(2026, 12, 1),
        forgottenItemIds: <String>['item1'],
        forgottenItemNames: <String>['Water Bottle'],
      ),
      PackingSession(
        id: 'id2',
        checklistId: 'checklistId2',
        checklistTitle: 'Gym',
        packedAt: DateTime(2026, 12, 2),
        forgottenItemIds: <String>['item1', 'item2'],
        forgottenItemNames: <String>['Water Bottle', 'Earphones'],
      ),
    ];

    final List<ChecklistItem> result =
        ScoreCalculator.recalculate(items, sessions);

    expect(result[0].totalForgets, 2);
    expect(result[0].recentForgets, 2);
    expect(result[0].score, 4);
    expect(result[1].totalForgets, 1);
    expect(result[1].recentForgets, 1);
  });

  test('ignores forgotten item ids that do not exist in checklist items', () {
    final List<ChecklistItem> items = <ChecklistItem>[
      const ChecklistItem(id: 'item1', name: 'Water Bottle'),
    ];

    final List<PackingSession> sessions = <PackingSession>[
      PackingSession(
        id: 'id1',
        checklistId: 'checklistId1',
        checklistTitle: 'Gym',
        packedAt: DateTime(2026, 12, 5),
        forgottenItemIds: <String>['deleted_item', 'item1'],
        forgottenItemNames: <String>['Water Bottle', 'Earphones'],
      ),
    ];

    final List<ChecklistItem> result =
        ScoreCalculator.recalculate(items, sessions);

    expect(result.length, 1);
    expect(result[0].id, 'item1');
    expect(result[0].totalForgets, 1);
    expect(result[0].recentForgets, 1);
  });
}