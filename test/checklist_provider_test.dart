import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/models/checklist.dart';
import 'package:before_go/models/checklist_item.dart';
import 'package:before_go/providers/checklist_provider.dart';

import 'helpers/fake_checklist_service.dart';

/// Lets the fake service's stream deliver its next list.
Future<void> settle() => Future<void>.delayed(Duration.zero);

FirebaseException firestoreError(String code) =>
    FirebaseException(plugin: 'cloud_firestore', code: code);

final Checklist labDay = Checklist(
  id: 'lab',
  title: 'Lab Day',
  city: 'Ankara',
  iconName: 'lab',
  items: const [ChecklistItem(id: 'b1', name: 'Lab coat')],
);

void main() {
  late FakeChecklistService service;
  late ChecklistProvider provider;

  setUp(() {
    service = FakeChecklistService(sampleChecklists);
    provider = ChecklistProvider(service);
  });

  tearDown(() => provider.dispose());

  group('loading', () {
    test('has no checklists and is not loading before login', () {
      expect(provider.checklists, isEmpty);
      expect(provider.isLoading, isFalse);
      expect(provider.error, isNull);
    });

    test('loads the signed-in user\'s checklists', () async {
      provider.setUser('test-user');
      expect(provider.isLoading, isTrue);

      await settle();

      expect(provider.isLoading, isFalse);
      expect(provider.checklists.map((c) => c.title),
          ['Library', 'Gym', 'Weekend Trip']);
    });

    test('byId finds a checklist and gives null after it is deleted', () async {
      provider.setUser('test-user');
      await settle();

      expect(provider.byId('gym')?.title, 'Gym');

      await provider.delete('gym');
      await settle();

      expect(provider.byId('gym'), isNull);
    });

    test('a new account has an empty list, not an error', () async {
      provider.dispose();
      provider = ChecklistProvider(FakeChecklistService())..setUser('new-user');
      await settle();

      expect(provider.checklists, isEmpty);
      expect(provider.isLoading, isFalse);
      expect(provider.error, isNull);
    });

    test('logout clears the list', () async {
      provider.setUser('test-user');
      await settle();

      provider.setUser(null);

      expect(provider.checklists, isEmpty);
      expect(provider.isLoading, isFalse);
    });

    test('setting the same user again does not reload', () async {
      provider.setUser('test-user');
      await settle();

      provider.setUser('test-user');

      expect(provider.isLoading, isFalse);
      expect(provider.checklists, hasLength(3));
    });

    test('a failed load shows a message and retry loads again', () async {
      service.loadError = offlineError();
      provider.setUser('test-user');
      await settle();

      expect(provider.isLoading, isFalse);
      expect(provider.error,
          'Could not load your checklists. Check your internet connection.');

      service.loadError = null;
      provider.retry();
      await settle();

      expect(provider.error, isNull);
      expect(provider.checklists, hasLength(3));
    });
  });

  group('writing', () {
    setUp(() async {
      provider.setUser('test-user');
      await settle();
    });

    test('add puts the new checklist in the list', () async {
      expect(await provider.add(labDay), isNull);
      await settle();

      expect(provider.checklists.first.title, 'Lab Day');
      expect(service.saved, hasLength(4));
    });

    test('update changes the checklist on every screen', () async {
      final gym = provider.byId('gym')!;
      final renamed = Checklist(
        id: gym.id,
        title: 'Morning Gym',
        city: gym.city,
        iconName: gym.iconName,
        items: gym.items,
      );

      expect(await provider.update(renamed), isNull);
      await settle();

      expect(provider.byId('gym')?.title, 'Morning Gym');
    });

    test('restore brings a deleted checklist back with its items', () async {
      final trip = provider.byId('weekend-trip')!;
      await provider.delete(trip.id);
      await settle();

      expect(await provider.restore(trip), isNull);
      await settle();

      expect(provider.byId('weekend-trip')?.items, hasLength(4));
    });

    test('writes after logout ask the user to log in again', () async {
      provider.setUser(null);

      expect(await provider.add(labDay), 'Please log in again.');
      expect(await provider.delete('gym'), 'Please log in again.');
      expect(service.saved, hasLength(3));
    });

    test('Firestore errors become clear messages', () async {
      final cases = {
        'permission-denied':
            'Could not delete the checklist. You do not have access to this data.',
        'unavailable':
            'Could not delete the checklist. Check your internet connection.',
        'deadline-exceeded':
            'Could not delete the checklist. Check your internet connection.',
        'not-found': 'Could not delete the checklist. It was already deleted.',
        'internal': 'Could not delete the checklist. Please try again.',
      };

      for (final entry in cases.entries) {
        service.writeError = firestoreError(entry.key);
        expect(await provider.delete('gym'), entry.value, reason: entry.key);
      }
    });

    test('a failed write leaves the list as it was', () async {
      service.writeError = StateError('disk full');

      expect(await provider.add(labDay),
          'Could not save the checklist. Please try again.');
      expect(await provider.update(labDay),
          'Could not save your changes. Please try again.');
      await settle();

      expect(provider.checklists, hasLength(3));
      expect(provider.byId('lab'), isNull);
    });
  });
}
