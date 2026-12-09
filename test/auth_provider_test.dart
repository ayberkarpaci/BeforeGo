import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/models/app_user.dart';
import 'package:before_go/providers/auth_provider.dart';

import 'helpers/fake_auth_service.dart';

void main() {
  test('starts by checking the saved session', () async {
    final provider = AuthProvider(FakeAuthService());

    expect(provider.isCheckingSession, isTrue);
    await pumpEventQueue();
    expect(provider.isCheckingSession, isFalse);
    expect(provider.user, isNull);
  });

  test('a saved session signs the user in when the app opens', () async {
    const saved = AppUser(id: 'u1', email: 'ayse@example.com');
    final provider = AuthProvider(FakeAuthService(signedIn: saved));

    await pumpEventQueue();

    expect(provider.user?.id, 'u1');
  });

  test('log in with the right password sets the user', () async {
    final service = FakeAuthService()
      ..addAccount('ayse@example.com', 'secret1');
    final provider = AuthProvider(service);

    final error = await provider.logIn('ayse@example.com', 'secret1');

    expect(error, isNull);
    expect(provider.user?.email, 'ayse@example.com');
    expect(provider.isLoading, isFalse);
  });

  test('wrong password returns a clear message', () async {
    final service = FakeAuthService()
      ..addAccount('ayse@example.com', 'secret1');
    final provider = AuthProvider(service);

    final error = await provider.logIn('ayse@example.com', 'wrong');

    expect(error, 'Email or password is incorrect');
    expect(provider.user, isNull);
  });

  test('sign up keeps the name and rejects a used email', () async {
    final provider = AuthProvider(FakeAuthService());

    expect(
      await provider.signUp('Ayse', 'ayse@example.com', 'secret1'),
      isNull,
    );
    await pumpEventQueue();
    expect(provider.user?.displayName, 'Ayse');

    await provider.logOut();
    expect(
      await provider.signUp('Ayse', 'ayse@example.com', 'secret1'),
      'An account with this email already exists',
    );
  });

  test('log out clears the user', () async {
    final service = FakeAuthService()
      ..addAccount('ayse@example.com', 'secret1');
    final provider = AuthProvider(service);
    await provider.logIn('ayse@example.com', 'secret1');

    await provider.logOut();

    expect(provider.user, isNull);
  });

  test('password reset returns null or a message', () async {
    final service = FakeAuthService();
    final provider = AuthProvider(service);

    expect(await provider.sendPasswordReset('ayse@example.com'), isNull);
    expect(service.resetEmails, ['ayse@example.com']);
    expect(
      await provider.sendPasswordReset('ayse'),
      'Enter a valid email address',
    );
  });
}
