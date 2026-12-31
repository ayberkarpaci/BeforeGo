// The Firestore reference classes are sealed, but a small fake is enough
// here and keeps the test away from a real Firebase project.
// ignore_for_file: subtype_of_sealed_class
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/models/packing_session.dart';
import 'package:before_go/providers/session_provider.dart';
import 'package:before_go/services/session_service.dart';

import 'helpers/fake_checklist_service.dart';

class _FakeFirestore extends Fake implements FirebaseFirestore {
  _FakeFirestore(this.answer);

  final Future<void> Function() answer;

  final List<String> writes = <String>[];

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      _FakeCollection(this);

  @override
  WriteBatch batch() => _FakeWriteBatch(this);
}

class _FakeCollection extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _FakeCollection(this.fake);

  final _FakeFirestore fake;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) =>
      _FakeDocument(fake, path ?? 'new-id');
}

class _FakeDocument extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _FakeDocument(this.fake, this.id);

  final _FakeFirestore fake;

  @override
  final String id;

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      _FakeCollection(fake);
}

class _FakeWriteBatch extends Fake implements WriteBatch {
  _FakeWriteBatch(this.fake);

  final _FakeFirestore fake;

  @override
  void set<T>(
    DocumentReference<T> document,
    T data, [
    SetOptions? options,
  ]) {
    fake.writes.add('batch.set ${document.id}');
  }

  @override
  void update<T>(
    DocumentReference<T> document,
    T data,
  ) {
    fake.writes.add('batch.update ${document.id}');
  }

  @override
  Future<void> commit() {
    fake.writes.add('commit');
    return fake.answer();
  }
}

class _WriteOnlySessionService extends SessionService {
  _WriteOnlySessionService(
    FirebaseFirestore firestore, {
    this.initialSessions = const <PackingSession>[],
  }) : super(firestore: firestore);

  final List<PackingSession> initialSessions;

  @override
  Stream<List<PackingSession>> watchSessions(String uid) =>
      Stream<List<PackingSession>>.value(initialSessions);
}

SessionProvider _providerFor(
  _FakeFirestore firestore, [
  List<PackingSession> sessions = const <PackingSession>[],
]) {
  final provider = SessionProvider(
    _WriteOnlySessionService(firestore, initialSessions: sessions),
  )..setUser('test-user');
  addTearDown(provider.dispose);
  return provider;
}

void main() {
  final gym = sampleChecklists.firstWhere((c) => c.id == 'gym');
  final firstItem = gym.items.first;
  final existingSession = PackingSession(
    id: 'session-1',
    checklistId: gym.id,
    checklistTitle: gym.title,
    packedAt: DateTime(2026, 12, 20),
    forgottenItemIds: const <String>[],
    forgottenItemNames: const <String>[],
  );

  group('without a connection', () {
    testWidgets('finishPacking is handed over and does not wait forever', (
      tester,
    ) async {
      final firestore = _FakeFirestore(() => Completer<void>().future);
      final provider = _providerFor(firestore);
      await tester.pump();
      expect(provider.isLoading, isFalse);

      var finished = false;
      String? error;

      provider.finishPacking(gym.id, gym.title, items: gym.items).then((
        result,
      ) {
        finished = true;
        error = result;
      });
      await tester.pump(const Duration(seconds: 4));

      expect(firestore.writes, <String>[
        'batch.set new-id',
        'batch.update gym',
        'commit',
      ]);
      expect(finished, isTrue);
      expect(error, isNull);
    });

    testWidgets(
      'reportForgotten for a new session does not wait forever',
      (tester) async {
        final firestore = _FakeFirestore(() => Completer<void>().future);
        final provider = _providerFor(firestore);
        await tester.pump();
        expect(provider.isLoading, isFalse);

        var finished = false;
        String? error;

        provider
            .reportForgotten(
              checklist: gym,
              forgottenItemIds: <String>[firstItem.id],
              forgottenItemNames: <String>[firstItem.name],
            )
            .then((result) {
          finished = true;
          error = result;
        });
        await tester.pump(const Duration(seconds: 4));

        expect(firestore.writes, <String>[
          'batch.set new-id',
          'batch.update gym',
          'commit',
        ]);
        expect(finished, isTrue);
        expect(error, isNull);
      },
    );

    testWidgets(
      'reportForgotten for an existing session does not wait forever',
      (tester) async {
        final firestore = _FakeFirestore(() => Completer<void>().future);
        final provider = _providerFor(
          firestore,
          <PackingSession>[existingSession],
        );
        await tester.pump();
        expect(provider.isLoading, isFalse);

        var finished = false;
        String? error;

        provider
            .reportForgotten(
              checklist: gym,
              forgottenItemIds: <String>[firstItem.id],
              forgottenItemNames: <String>[firstItem.name],
            )
            .then((result) {
          finished = true;
          error = result;
        });
        await tester.pump(const Duration(seconds: 4));

        expect(firestore.writes, <String>[
          'batch.update session-1',
          'batch.update gym',
          'commit',
        ]);
        expect(finished, isTrue);
        expect(error, isNull);
      },
    );
  });

  testWidgets('an error from the server is still shown', (tester) async {
    final firestore = _FakeFirestore(
      () => Future<void>.error(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      ),
    );
    final provider = _providerFor(firestore);
    await tester.pump();

    final error = await provider.finishPacking(gym.id, gym.title);

    expect(error, contains('You do not have access to this data'));
  });
}
