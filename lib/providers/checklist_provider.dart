import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../models/checklist.dart';
import '../services/checklist_service.dart';

/// The signed-in user's checklists, shared by Home, Detail, the form and
/// Packing. It listens to Firestore, so a change saved on one screen shows
/// up on every other screen right away.
///
/// main.dart calls [setUser] whenever the signed-in user changes. Write
/// methods return null on success, or a message to show in a SnackBar.
class ChecklistProvider extends ChangeNotifier {
  ChecklistProvider(this._service);

  final ChecklistService _service;

  String? _uid;
  StreamSubscription<List<Checklist>>? _subscription;
  List<Checklist> _checklists = const [];
  bool _isLoading = false;
  String? _error;

  List<Checklist> get checklists => _checklists;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// The checklist with [id], or null if it was deleted.
  Checklist? byId(String id) {
    for (final checklist in _checklists) {
      if (checklist.id == id) return checklist;
    }
    return null;
  }

  /// Starts listening to [uid]'s checklists, or clears them after logout.
  void setUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _listen();
  }

  /// Listens again after a failed load, for the "Try again" button.
  void retry() => _listen();

  void _listen() {
    _subscription?.cancel();
    _subscription = null;
    _checklists = const [];
    _error = null;

    final uid = _uid;
    if (uid == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();
    _subscription = _service.watchChecklists(uid).listen(
      (checklists) {
        _checklists = checklists;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object e) {
        _isLoading = false;
        _error = _messageFor(e, 'Could not load your checklists.');
        notifyListeners();
      },
    );
  }

  Future<String?> add(Checklist checklist) {
    return _write((uid) => _service.add(uid, checklist),
        'Could not save the checklist.');
  }

  Future<String?> update(Checklist checklist) {
    return _write((uid) => _service.update(uid, checklist),
        'Could not save your changes.');
  }

  Future<String?> delete(String id) {
    return _write(
        (uid) => _service.delete(uid, id), 'Could not delete the checklist.');
  }

  Future<String?> restore(Checklist checklist) {
    return _write((uid) => _service.restore(uid, checklist),
        'Could not bring the checklist back.');
  }

  /// Runs a write for the signed-in user. The list itself is updated by the
  /// Firestore stream, so nothing is changed here on success.
  Future<String?> _write(
    Future<Object?> Function(String uid) action,
    String fallback,
  ) async {
    final uid = _uid;
    if (uid == null) return 'Please log in again.';
    try {
      await action(uid);
      return null;
    } catch (e) {
      return _messageFor(e, fallback);
    }
  }

  static String _messageFor(Object error, String fallback) {
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return '$fallback You do not have access to this data.';
        case 'unavailable':
        case 'deadline-exceeded':
          return '$fallback Check your internet connection.';
        case 'not-found':
          return '$fallback It was already deleted.';
      }
    }
    return '$fallback Please try again.';
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
