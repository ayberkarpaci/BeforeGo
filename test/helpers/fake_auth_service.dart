import 'dart:async';

import 'package:before_go/models/app_user.dart';
import 'package:before_go/services/auth_service.dart';
import 'package:firebase_core/firebase_core.dart';

/// Accounts kept in memory instead of Firebase Authentication, so tests can
/// use AuthProvider and the auth screens without Firebase.
class FakeAuthService extends AuthService {
  FakeAuthService({AppUser? signedIn}) : _current = signedIn;

  final _changes = StreamController<AppUser?>.broadcast();
  final Map<String, String> _passwords = {};
  final Map<String, AppUser> _accounts = {};
  AppUser? _current;
  int _nextId = 1;

  /// Emails that got a reset link.
  final List<String> resetEmails = [];

  /// When true, the saved session is never reported (stays on the spinner).
  bool neverReportsSession = false;

  /// When true, sign up and log in fail like Firebase does without a
  /// connection.
  bool offline = false;

  void addAccount(String email, String password, {String name = ''}) {
    final user = AppUser(id: 'u${_nextId++}', email: email, displayName: name);
    _accounts[email] = user;
    _passwords[email] = password;
  }

  @override
  Stream<AppUser?> authStateChanges() async* {
    if (neverReportsSession) {
      yield* StreamController<AppUser?>().stream;
      return;
    }
    yield _current;
    yield* _changes.stream;
  }

  @override
  AppUser? get currentUser => _current;

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    if (offline) throw _error('network-request-failed');
    if (_accounts.containsKey(email)) throw _error('email-already-in-use');
    if (password.length < 6) throw _error('weak-password');
    addAccount(email, password, name: name);
    return _signIn(_accounts[email]!);
  }

  @override
  Future<AppUser> logIn({
    required String email,
    required String password,
  }) async {
    if (offline) throw _error('network-request-failed');
    if (_passwords[email] != password) throw _error('invalid-credential');
    return _signIn(_accounts[email]!);
  }

  @override
  Future<void> logOut() async {
    _current = null;
    _changes.add(null);
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    if (!email.contains('@')) throw _error('invalid-email');
    resetEmails.add(email);
  }

  AppUser _signIn(AppUser user) {
    _current = user;
    _changes.add(user);
    return user;
  }

  FirebaseException _error(String code) {
    return FirebaseException(plugin: 'firebase_auth', code: code);
  }
}
