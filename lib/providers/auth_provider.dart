import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/auth_error_messages.dart';
import '../services/auth_service.dart';

/// The signed-in user, shared by every screen. It follows Firebase's auth
/// state, so logging in, logging out and reopening the app all update it.
///
/// Write methods return null on success, or a message to show the user.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service) {
    _subscription = _service.authStateChanges().listen(
      (user) {
        // Sign up sets the display name after the account exists, so keep
        // the name we already have for the same user.
        final keepName =
            user != null && user.id == _user?.id && user.displayName.isEmpty;
        _user = keepName ? _user : user;
        _isCheckingSession = false;
        notifyListeners();
      },
      onError: (Object _) {
        _user = null;
        _isCheckingSession = false;
        notifyListeners();
      },
    );
  }

  final AuthService _service;
  StreamSubscription<AppUser?>? _subscription;

  AppUser? _user;
  bool _isCheckingSession = true;
  bool _isLoading = false;

  AppUser? get user => _user;

  /// True until Firebase says whether a session was saved on this device.
  bool get isCheckingSession => _isCheckingSession;

  /// True while a log in or sign up request is running.
  bool get isLoading => _isLoading;

  Future<String?> signUp(String name, String email, String password) {
    return _run(() async {
      _user = await _service.signUp(
        name: name,
        email: email,
        password: password,
      );
    });
  }

  Future<String?> logIn(String email, String password) {
    return _run(() async {
      _user = await _service.logIn(email: email, password: password);
    });
  }

  Future<void> logOut() async {
    await _service.logOut();
    _user = null;
    notifyListeners();
  }

  Future<String?> sendPasswordReset(String email) async {
    try {
      await _service.sendPasswordReset(email);
      return null;
    } catch (e) {
      return _messageFor(e);
    }
  }

  Future<String?> _run(Future<void> Function() action) async {
    _isLoading = true;
    notifyListeners();
    try {
      await action();
      return null;
    } catch (e) {
      return _messageFor(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// FirebaseAuthException is a FirebaseException, so its code can be read
  /// here without importing firebase_auth outside the services folder.
  static String _messageFor(Object error) {
    if (error is FirebaseException) return authErrorMessage(error.code);
    return authErrorMessage('');
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
