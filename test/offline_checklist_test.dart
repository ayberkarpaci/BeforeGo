// The Firestore reference classes are sealed, but a small fake is enough
// here and keeps the test away from a real Firebase project.
// ignore_for_file: subtype_of_sealed_class

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/models/checklist.dart';
import 'package:before_go/providers/checklist_provider.dart';
import 'package:before_go/services/checklist_service.dart';

import 'helpers/fake_checklist_service.dart';

/// A Firestore whose writes finish with [answer]. Without a connection the
/// real one keeps the change on the device and never completes the write.
class FakeFirestore extends Fake implements FirebaseFirestore {
  FakeFirestore(this.answer);

  final Future<void> Function() answer;

  /// The writes that were handed to Firestore, e.g. `delete gym`.
  final List<String> writes = [];

  /// The fields of the last document that was set.
  Map<String, dynamic>? lastSet;

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      FakeCollection(this);
}

class FakeCollection extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  FakeCollection(this.fake);

  final FakeFirestore fake;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) =>
      FakeDocument(fake, path ?? 'new-id');
}

class FakeDocument extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  FakeDocument(this.fake, this.id);

  final FakeFirestore fake;

  @override
  final String id;

  Future<void> _write(String name) {
    fake.writes.add('$name $id');
    return fake.answer();
  }

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      FakeCollection(fake);

  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) {
    fake.lastSet = data;
    return _write('set');
  }

  @override
  Future<void> update(Map<Object, Object?> data) => _write('update');

  @override
  Future<void> delete() => _write('delete');
}

/// Leaves out the list, only the writes are tested here.
class WriteOnlyChecklistService extends ChecklistService {
  WriteOnlyChecklistService(FirebaseFirestore firestore)
    : super(firestore: firestore);

  @override
  Stream<List<Checklist>> watchChecklists(String uid) => const Stream.empty();
}

ChecklistProvider providerFor(FakeFirestore firestore) {
  final provider = ChecklistProvider(WriteOnlyChecklistService(firestore))
    ..setUser('test-user');
  addTearDown(provider.dispose);
  return provider;
}

void main() {
  final gym = sampleChecklists.firstWhere((c) => c.id == 'gym');

  final writes = <String, Future<String?> Function(ChecklistProvider)>{
    'set new-id': (provider) => provider.add(gym),
    'update gym': (provider) => provider.update(gym),
    'delete gym': (provider) => provider.delete('gym'),
    'set gym': (provider) => provider.restore(gym),
  };

  group('without a connection', () {
    writes.forEach((name, write) {
      testWidgets('"$name" is handed over and does not wait forever', (
        tester,
      ) async {
        final firestore = FakeFirestore(() => Completer<void>().future);
        var finished = false;
        String? error;

        write(providerFor(firestore)).then((result) {
          finished = true;
          error = result;
        });
        await tester.pump(const Duration(seconds: 4));

        expect(firestore.writes, [name]);
        expect(finished, isTrue);
        expect(error, isNull);
      });
    });
  });

  group('Undo after a delete', () {
    test('gives dates to a checklist that never got them', () async {
      final firestore = FakeFirestore(() async {});

      // Made without a connection, so the server has not set its dates yet.
      expect(gym.createdAt, isNull);
      await providerFor(firestore).restore(gym);

      expect(firestore.lastSet!['createdAt'], isA<FieldValue>());
      expect(firestore.lastSet!['updatedAt'], isA<FieldValue>());
    });

    test('keeps the dates of a checklist that has them', () async {
      final firestore = FakeFirestore(() async {});
      final created = DateTime(2026, 12, 19);

      await providerFor(
        firestore,
      ).restore(gym.copyWith(createdAt: created, updatedAt: created));

      expect(firestore.lastSet!['createdAt'], created);
      expect(firestore.lastSet!['updatedAt'], created);
    });
  });

  testWidgets('an error from the server is still shown', (tester) async {
    final firestore = FakeFirestore(
      () => Future.error(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      ),
    );

    final error = await providerFor(firestore).delete('gym');

    expect(error, contains('You do not have access to this data'));
  });
}
