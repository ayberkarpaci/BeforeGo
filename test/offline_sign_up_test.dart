// Firebase's classes are sealed, but small fakes are enough here and keep
// the test away from a real Firebase project.
// ignore_for_file: subtype_of_sealed_class

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/models/app_user.dart';
import 'package:before_go/services/auth_service.dart';
import 'package:before_go/services/offline_write.dart';

class _FakeUser extends Fake implements User {
  @override
  String get uid => 'u1';

  @override
  String? get email => 'ayse@example.com';

  @override
  Future<void> updateDisplayName(String? displayName) async {}
}

class _FakeCredential extends Fake implements UserCredential {
  @override
  User? get user => _FakeUser();
}

class _FakeAuth extends Fake implements FirebaseAuth {
  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async => _FakeCredential();
}

/// A Firestore whose profile write finishes with [answer]. Offline, the real
/// one keeps the write on the phone and never completes it.
class _FakeFirestore extends Fake implements FirebaseFirestore {
  _FakeFirestore(this.answer);

  final Future<void> Function() answer;
  Map<String, dynamic>? saved;
  String? savedPath;

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      _FakeCollection(this, path);
}

class _FakeCollection extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _FakeCollection(this.fake, this.path);

  final _FakeFirestore fake;

  @override
  final String path;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? id]) =>
      _FakeDocument(fake, '$path/$id');
}

class _FakeDocument extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _FakeDocument(this.fake, this.path);

  final _FakeFirestore fake;

  @override
  final String path;

  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) {
    fake.saved = data;
    fake.savedPath = path;
    return fake.answer();
  }
}

AuthService _service(_FakeFirestore firestore) =>
    AuthService(auth: _FakeAuth(), firestore: firestore);

Future<AppUser> _signUp(AuthService service) => service.signUp(
  name: 'Ayşe',
  email: 'ayse@example.com',
  password: 'secret1',
);

void main() {
  test('saves the profile under users/{uid}', () async {
    final firestore = _FakeFirestore(() async {});

    final user = await _signUp(_service(firestore));

    expect(user.id, 'u1');
    expect(firestore.savedPath, 'users/u1');
    expect(firestore.saved?['email'], 'ayse@example.com');
    expect(firestore.saved?['displayName'], 'Ayşe');
    expect(firestore.saved?.containsKey('id'), isFalse);
  });

  // testWidgets runs on a fake clock, so the wait passes instantly.
  testWidgets('finishes offline after a short wait instead of hanging', (
    tester,
  ) async {
    // Offline, the write never gets an answer from the server.
    final firestore = _FakeFirestore(() => Completer<void>().future);
    AppUser? user;

    _signUp(_service(firestore)).then((u) => user = u);
    await tester.pump();
    expect(user, isNull);

    await tester.pump(offlineWriteWait);

    expect(user?.id, 'u1');
    expect(firestore.saved, isNotNull);
  });

  test('an error from Firestore is still reported', () async {
    final firestore = _FakeFirestore(
      () => Future.error(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      ),
    );

    await expectLater(
      _signUp(_service(firestore)),
      throwsA(isA<FirebaseException>()),
    );
  });
}
