import 'dart:async';

import 'package:before_go/models/checklist_item.dart';
import 'package:before_go/models/packing_session.dart';
import 'package:before_go/services/session_service.dart';

/// Packing sessions kept in memory instead of Firestore, so widget tests can
/// use SessionProvider without Firebase. Every write sends the new list to
/// the stream, newest first, like the real service.
class FakeSessionService extends SessionService {
  FakeSessionService([List<PackingSession> sessions = const []])
      : _sessions = List.of(sessions);

  final List<PackingSession> _sessions;
  final _changes = StreamController<List<PackingSession>>.broadcast();
  int _nextId = 1;

  /// When set, loading fails with this error.
  Object? loadError;

  /// When set, every write fails with this error.
  Object? writeError;

  /// The items sent with the last write that updated a checklist's scores.
  List<ChecklistItem>? lastScoredItems;

  List<PackingSession> get saved => List.unmodifiable(_sessions);

  @override
  Stream<List<PackingSession>> watchSessions(String uid) async* {
    if (loadError != null) throw loadError!;
    yield _sorted();
    yield* _changes.stream;
  }

  @override
  Future<String> finishPacking(
    String uid,
    PackingSession session, {
    List<ChecklistItem>? updatedItems,
  }) async {
    _throwIfFailing();
    lastScoredItems = updatedItems;
    return _insert(session);
  }

  @override
  Future<String> reportForgotten(
    String uid,
    PackingSession session,
    List<ChecklistItem> updatedItems,
    bool isNewSession,
  ) async {
    _throwIfFailing();
    lastScoredItems = updatedItems;
    if (isNewSession) return _insert(session);
    _replace(session);
    return session.id;
  }

  @override
  Future<String> add(String uid, PackingSession session) async {
    _throwIfFailing();
    return _insert(session);
  }

  @override
  Future<void> update(String uid, PackingSession session) async {
    _throwIfFailing();
    _replace(session);
  }

  String _insert(PackingSession session) {
    final id = 'session-${_nextId++}';
    _sessions.add(PackingSession(
      id: id,
      checklistId: session.checklistId,
      checklistTitle: session.checklistTitle,
      packedAt: session.packedAt,
      forgottenItemIds: session.forgottenItemIds,
      forgottenItemNames: session.forgottenItemNames,
    ));
    _emit();
    return id;
  }

  void _replace(PackingSession session) {
    final index = _sessions.indexWhere((s) => s.id == session.id);
    if (index >= 0) _sessions[index] = session;
    _emit();
  }

  void _throwIfFailing() {
    if (writeError != null) throw writeError!;
  }

  List<PackingSession> _sorted() =>
      List.of(_sessions)..sort((a, b) => b.packedAt.compareTo(a.packedAt));

  void _emit() => _changes.add(_sorted());
}
