import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/services/auth_error_messages.dart';

void main() {
  test('wrong sign-in details give the same message', () {
    for (final code in ['wrong-password', 'user-not-found', 'invalid-credential']) {
      expect(authErrorMessage(code), 'Email or password is incorrect', reason: code);
    }
  });

  test('sign-up failures are explained', () {
    expect(authErrorMessage('email-already-in-use'), 'An account with this email already exists');
    expect(authErrorMessage('weak-password'), contains('too weak'));
  });

  test('network failure mentions the connection', () {
    expect(authErrorMessage('network-request-failed'), contains('internet'));
  });

  test('unknown codes fall back to a general message', () {
    expect(authErrorMessage('something-new'), 'Something went wrong. Please try again');
  });
}
