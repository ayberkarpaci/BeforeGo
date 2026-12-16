import 'package:flutter_test/flutter_test.dart';
import 'package:before_go/models/packing_session.dart';

void main() {
  test('PackingSession converts toMap and fromMap properly', () {
    final DateTime packedTime = DateTime(2026, 12, 10, 14, 30);
    final PackingSession original = PackingSession(
      id: 'id1',
      checklistId: 'checklistid1',
      checklistTitle: 'Gym',
      packedAt: packedTime,
      forgottenItemIds: <String>['item1', 'item2'],
      forgottenItemNames: <String>['Water Bottle', 'Earphones'],
    );

    final PackingSession restored =
        PackingSession.fromMap('id1', original.toMap());

    expect(restored.id, 'id1');
    expect(restored.checklistId, 'checklistid1');
    expect(restored.checklistTitle, 'Gym');
    expect(restored.packedAt, packedTime);
    expect(restored.forgottenItemIds, <String>['item1', 'item2']);
    expect(restored.forgottenItemNames, <String>['Water Bottle', 'Earphones']);
  });

  test('PackingSession.fromMap does not crash with empty map', () {
    final PackingSession session =
        PackingSession.fromMap('empty_id', <String, dynamic>{});

    expect(session.id, 'empty_id');
    expect(session.checklistId, '');
    expect(session.checklistTitle, '');
    expect(session.packedAt, DateTime(1970));
    expect(session.forgottenItemIds, isEmpty);
    expect(session.forgottenItemNames, isEmpty);
  });

  test('PackingSession.fromMap handles wrong field types safely', () {
    final PackingSession session = PackingSession.fromMap(
      'bad_id',
      <String, dynamic>{
        'checklistId': 222,
        'checklistTitle': true,
        'packedAt': 'string',
        'forgottenItemIds': <dynamic>['item1', 22, null],
        'forgottenItemNames': 'string',
      },
    );

    expect(session.checklistId, '');
    expect(session.checklistTitle, '');
    expect(session.packedAt, DateTime(1970));
    expect(session.forgottenItemIds, <String>['item1']);
    expect(session.forgottenItemNames, isEmpty);
  });
}