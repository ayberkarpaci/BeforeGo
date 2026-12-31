import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../models/checklist.dart';
import '../models/checklist_item.dart';
import '../models/packing_session.dart';
import '../services/score_calculator.dart';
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

  
  List<int> get forgetsPerLastSixWeeks {
    final DateTime now = DateTime.now();
    final List<int> counts = <int>[0, 0, 0, 0, 0, 0];

    for (final PackingSession session in sessions) {
      final DateTime packedDate = session.packedAt;
      for (int w = 0; w < 6; w++) {
        final int weeksAgo = 5 - w;
        final DateTime start = DateTime(
          now.year,
          now.month,
          now.day - 6 - (weeksAgo * 7),
        );
        final DateTime end = DateTime(
          now.year,
          now.month,
          now.day + 1 - (weeksAgo * 7),
        );

        bool isOnOrAfterStart = false;
        if (packedDate.year != start.year) {
          isOnOrAfterStart = packedDate.year > start.year;
        } else if (packedDate.month != start.month) {
          isOnOrAfterStart = packedDate.month > start.month;
        } else {
          isOnOrAfterStart = packedDate.day >= start.day;
        }

        bool isBeforeEnd = false;
        if (packedDate.year != end.year) {
          isBeforeEnd = packedDate.year < end.year;
        } else if (packedDate.month != end.month) {
          isBeforeEnd = packedDate.month < end.month;
        } else {
          isBeforeEnd = packedDate.day < end.day;
        }

        if (isOnOrAfterStart && isBeforeEnd) {
          counts[w] = counts[w] + session.forgottenItemIds.length;
          break;
        }
      }
    }

    return counts;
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
    String checklistTitle, {
    List<ChecklistItem>? items,
  }) async {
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

    List<ChecklistItem>? scoredItems;
    if (items != null && !isLoading && error == null) {
      final List<PackingSession> updatedSessions = <PackingSession>[session];
      for (final PackingSession existing in sessionsForChecklist(checklistId)) {
        updatedSessions.add(existing);
      }
      scoredItems = ScoreCalculator.recalculate(items, updatedSessions);
    }

    try {
      final String newId = await service.finishPacking(
        currentUid,
        session,
        updatedItems: scoredItems,
      );
      lastCreatedSessionId = newId;
      notifyListeners();
      return null;
    } catch (e) {
      return messageFor(e, 'Could not save the packing session.');
    }
  }

  Future<String?> reportForgotten({
    required Checklist checklist,
    required List<String> forgottenItemIds,
    required List<String> forgottenItemNames,
    String extraItemName = '',
  }) async {
    final String? currentUid = uid;
    if (currentUid == null) return 'Please log in again.';
    if (isLoading) return 'Please wait, sessions are still loading.';
    if (error != null) return error;

    int start = 0;
    while (start < extraItemName.length && (extraItemName[start] == ' ' || extraItemName[start] == '\t' || extraItemName[start] == '\n' || extraItemName[start] == '\r')) {
      start++;
    }
    int end = extraItemName.length;
    while (end > start && (extraItemName[end - 1] == ' ' || extraItemName[end - 1] == '\t' || extraItemName[end - 1] == '\n' || extraItemName[end - 1] == '\r')) {
      end--;
    }
    String cleanedExtraName = '';
    for (int i = start; i < end; i++) {
      cleanedExtraName = cleanedExtraName + extraItemName[i];}

    if (forgottenItemIds.isEmpty && cleanedExtraName.isEmpty) {
      return 'Select an item or type one';
    }

    final List<PackingSession> checklistSessions =
        sessionsForChecklist(checklist.id);
    final PackingSession? latestSession;
    if (checklistSessions.isEmpty) {
      latestSession = null;
    } else {
      latestSession = checklistSessions[0];
    }

    final List<ChecklistItem> updatedItems = <ChecklistItem>[];
    for (final ChecklistItem item in checklist.items) {
      updatedItems.add(item);
    }

    final List<String> finalForgottenIds = <String>[];
    final List<String> finalForgottenNames = <String>[];

    if (latestSession != null) {
      for (int i = 0; i < latestSession.forgottenItemIds.length; i++) {
        final String oldId = latestSession.forgottenItemIds[i];
        if (!finalForgottenIds.contains(oldId)) {
          finalForgottenIds.add(oldId);
          String oldName = '';
          if (i < latestSession.forgottenItemNames.length) {
            oldName = latestSession.forgottenItemNames[i];
          } else {
            for (final ChecklistItem item in checklist.items) {
              if (item.id == oldId) {
                oldName = item.name;
                break;
              }
            }
          }
          finalForgottenNames.add(oldName);
        }
      }
    }

    for (int i = 0; i < forgottenItemIds.length; i++) {
      final String id = forgottenItemIds[i];
      if (!finalForgottenIds.contains(id)) {
        finalForgottenIds.add(id);
        if (i < forgottenItemNames.length) {
          finalForgottenNames.add(forgottenItemNames[i]);
        } else {
          finalForgottenNames.add('');
        }
      }
    }

    if (cleanedExtraName.isNotEmpty) {
      String? existingItemId;
      String? existingItemName;
      for (final ChecklistItem item in updatedItems) {
        if (item.name.toLowerCase() == cleanedExtraName.toLowerCase()) {
          existingItemId = item.id;
          existingItemName = item.name;
          break;
        }
      }

      if (existingItemId != null && existingItemName != null) {
        if (!finalForgottenIds.contains(existingItemId)) {
          finalForgottenIds.add(existingItemId);
          finalForgottenNames.add(existingItemName);
        }
      } else {
        final DateTime now = DateTime.now();
        final String newItemId =
            'item_${now.year}${now.month}${now.day}_${now.hour}${now.minute}${now.second}_${now.millisecond}_${now.microsecond}';
        updatedItems.add(
          ChecklistItem(
            id: newItemId,
            name: cleanedExtraName,
          ),
        );
        finalForgottenIds.add(newItemId);
        finalForgottenNames.add(cleanedExtraName);
      }
    }

    final bool isNewSession;
    final PackingSession targetSession;
    if (latestSession == null) {
      isNewSession = true;
      targetSession = PackingSession(
        id: '',
        checklistId: checklist.id,
        checklistTitle: checklist.title,
        packedAt: DateTime.now(),
        forgottenItemIds: finalForgottenIds,
        forgottenItemNames: finalForgottenNames,
      );
    } else {
      isNewSession = false;
      targetSession = PackingSession(
        id: latestSession.id,
        checklistId: latestSession.checklistId,
        checklistTitle: latestSession.checklistTitle,
        packedAt: latestSession.packedAt,
        forgottenItemIds: finalForgottenIds,
        forgottenItemNames: finalForgottenNames,
      );
    }

    final List<PackingSession> updatedSessions = <PackingSession>[];
    if (latestSession == null) {
      updatedSessions.add(targetSession);
    } else {
      for (final PackingSession session in checklistSessions) {
        if (session.id == targetSession.id) {
          updatedSessions.add(targetSession);
        } else {
          updatedSessions.add(session);
        }
      }
    }

    
    final List<ChecklistItem> scoredItems = <ChecklistItem>[];
    for (final ChecklistItem item in updatedItems) {
      int total = 0;
      int recent = 0;
      for (int i = 0; i < updatedSessions.length; i++) {
        if (updatedSessions[i].forgottenItemIds.contains(item.id)) {
          total++;
          if (i<5){
            recent++;
          }
        }
      }
      scoredItems.add(
        ChecklistItem(id: item.id, name: item.name, totalForgets: total, recentForgets: recent)
      );
    }

    try {
      final String savedId = await service.reportForgotten(
        currentUid,
        targetSession,
        scoredItems,
        isNewSession,
      );
      if (isNewSession) {
        lastCreatedSessionId = savedId;
        notifyListeners();
      }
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