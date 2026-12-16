import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../models/packing_session.dart';
import '../services/session_service.dart';

class SessionProvider extends ChangeNotifier {
  SessionProvider(this.service);

  final SessionService service;

  String? uid;
  StreamSubscription<List<PackingSession>>? subscription;
  List<PackingSession> sessions = const <PackingSession>[];
  bool isLoading = false;
  String? error;
  String? lastCreatedSessionId;

  int get totalSessions {
    return sessions.length;
  } 

  int get totalForgets {
    int count = 0;
    for (final PackingSession session in sessions) {
      count = count + session.forgottenItemIds.length;
    }
    return count;
  }

  int get weeklyForgets {
    final DateTime now = DateTime.now();
    final DateTime weekAgo = DateTime(
      now.year,
      now.month,
      now.day - 7,
      now.hour,
      now.minute,
      now.second,
      now.millisecond,
    );
    int count = 0;

    for (final PackingSession session in sessions) {
      final DateTime packedDate = session.packedAt;
      bool isWithinLastWeek = false;

      if (packedDate.year != weekAgo.year) {
        isWithinLastWeek = packedDate.year > weekAgo.year;
      } else if (packedDate.month != weekAgo.month) {
        isWithinLastWeek = packedDate.month > weekAgo.month;
      } else if (packedDate.day != weekAgo.day) {
        isWithinLastWeek = packedDate.day > weekAgo.day;
      } else if (packedDate.hour != weekAgo.hour) {
        isWithinLastWeek = packedDate.hour > weekAgo.hour;
      } else if (packedDate.minute != weekAgo.minute) {
        isWithinLastWeek = packedDate.minute > weekAgo.minute;
      } else if (packedDate.second != weekAgo.second) {
        isWithinLastWeek = packedDate.second > weekAgo.second;
      } else {
        isWithinLastWeek = packedDate.millisecond >= weekAgo.millisecond;
      }

      if (isWithinLastWeek) {
        count = count + session.forgottenItemIds.length;
      }
    }

    return count;
  }

  PackingSession? byId(String id) {
    for (final PackingSession session in sessions) {
      if (session.id == id) return session;
    }
    return null;
  }

  List<PackingSession> sessionsForChecklist(String checklistId) {
    final List<PackingSession> result = <PackingSession>[];
    for (final PackingSession session in sessions) {
      if (session.checklistId == checklistId) {
        result.add(session);
      }
    }
    return result;
  }

  void setUser(String? newUid) {
    if (newUid == uid) return;
    uid = newUid;
    listen();
  }

  void retry() {
    listen();
  }

  void listen() {
    subscription?.cancel();
    subscription = null;
    sessions = const <PackingSession>[];
    error = null;
    lastCreatedSessionId = null;

    final String? currentUid = uid;
    if (currentUid == null) {
      isLoading = false;
      notifyListeners();
      return;
    }

    isLoading = true;
    notifyListeners();
    subscription = service.watchSessions(currentUid).listen(
      (List<PackingSession> newSessions) {
        sessions = newSessions;
        isLoading = false;
        error = null;
        notifyListeners();
      },
      onError: (Object e) {
        isLoading = false;
        error = messageFor(e, 'Could not load your packing sessions.');
        notifyListeners();
      },
    );
  }

  Future<String?> finishPacking(
    String checklistId,
    String checklistTitle,
  ) async {
    final String? currentUid = uid;
    if (currentUid == null) return 'Please log in again.';

    final PackingSession session = PackingSession(
      id: '',
      checklistId: checklistId,
      checklistTitle: checklistTitle,
      packedAt: DateTime.now(),
      forgottenItemIds: const <String>[],
      forgottenItemNames: const <String>[],
    );

    try {
      final String newId = await service.add(currentUid, session);
      lastCreatedSessionId = newId;
      notifyListeners();
      return null;
    } catch (e) {
      return messageFor(e, 'Could not save the packing session.');
    }
  }

  Future<String?> reportForgotten(
    PackingSession session,
    List<String> forgottenItemIds,
    List<String> forgottenItemNames,
  ) async {
    final String? currentUid = uid;
    if (currentUid == null) return 'Please log in again.';

    final PackingSession updated = PackingSession(
      id: session.id,
      checklistId: session.checklistId,
      checklistTitle: session.checklistTitle,
      packedAt: session.packedAt,
      forgottenItemIds: forgottenItemIds,
      forgottenItemNames: forgottenItemNames,
    );

    try {
      await service.update(currentUid, updated);
      return null;
    } catch (e) {
      return messageFor(e, 'Could not save forgotten items.');
    }
  }

  String messageFor(Object e, String fallback) {
    if (e is FirebaseException) {
      if (e.code == 'permission-denied') {
        return '$fallback You do not have access to this data.';
      }
      if (e.code == 'unavailable' || e.code == 'deadline-exceeded') {
        return '$fallback Check your internet connection.';
      }
      if (e.code == 'not-found') {
        return '$fallback It was already deleted.';
      }
    }
    return '$fallback Please try again.';
  }

  @override
  void dispose() {
    subscription?.cancel();
    super.dispose();
  }
}