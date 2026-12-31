
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/checklist_item.dart';
import '../models/packing_session.dart';
import 'offline_write.dart';

class SessionService {
  SessionService({FirebaseFirestore? firestore})
      : firestoreOverride = firestore;

  final FirebaseFirestore? firestoreOverride;

  FirebaseFirestore get firestore {
    if (firestoreOverride != null) {
      return firestoreOverride!;
    }
    return FirebaseFirestore.instance;
  }

  Stream<List<PackingSession>> watchSessions(String uid) {
    return firestore.collection('users').doc(uid).collection('sessions').snapshots().map((snapshot) {
      final List<PackingSession> sessions = <PackingSession>[];
      for (final doc in snapshot.docs) {
        sessions.add(PackingSession.fromMap(doc.id, doc.data()));
      }

      for (int i = 0; i < sessions.length; i++) {
        for (int j = i + 1; j < sessions.length; j++) {
          final DateTime firstDate = sessions[i].packedAt;
          final DateTime secondDate = sessions[j].packedAt;
          bool isSecondNewer = false;

          if (secondDate.year != firstDate.year) {
            isSecondNewer = secondDate.year > firstDate.year;
          } else if (secondDate.month != firstDate.month) {
            isSecondNewer = secondDate.month > firstDate.month;
          } else if (secondDate.day != firstDate.day) {
            isSecondNewer = secondDate.day > firstDate.day;
          } else if (secondDate.hour != firstDate.hour) {
            isSecondNewer = secondDate.hour > firstDate.hour;
          } else if (secondDate.minute != firstDate.minute) {
            isSecondNewer = secondDate.minute > firstDate.minute;
          } else if (secondDate.second != firstDate.second) {
            isSecondNewer = secondDate.second > firstDate.second;
          } else {
            isSecondNewer = secondDate.millisecond > firstDate.millisecond;
          }

          if (isSecondNewer) {
            final PackingSession temp = sessions[i];
            sessions[i] = sessions[j];
            sessions[j] = temp;
          }
        }
      }

      return sessions;
    });
  }

  Future<String> finishPacking(
    String uid,
    PackingSession session, {
    List<ChecklistItem>? updatedItems,
  }) async {
    final WriteBatch batch = firestore.batch();
    final DocumentReference<Map<String, dynamic>> sessionDoc = firestore.collection('users').doc(uid).collection('sessions').doc();
    final DocumentReference<Map<String, dynamic>> checklistDoc = firestore.collection('users').doc(uid).collection('checklists').doc(session.checklistId);

    batch.set(sessionDoc, session.toMap());

    final Map<String, dynamic> checklistUpdates = <String, dynamic>{
      'sessionCount': FieldValue.increment(1),
      'lastPacked': session.packedAt,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (updatedItems != null) {
      final List<Map<String, dynamic>> itemMaps =
          <Map<String, dynamic>>[];
      for (final ChecklistItem item in updatedItems) {
        itemMaps.add(item.toMap());
      }
      checklistUpdates['items'] = itemMaps;
    }

    batch.update(checklistDoc, checklistUpdates);
    await offlineWrite(batch.commit());
    return sessionDoc.id;
  }

  Future<String> reportForgotten(
    String uid,
    PackingSession session,
    List<ChecklistItem> updatedItems,
    bool isNewSession,
  ) async {
    final WriteBatch batch = firestore.batch();
    final CollectionReference<Map<String, dynamic>> sessionsCollection =
        firestore.collection('users').doc(uid).collection('sessions');
    final DocumentReference<Map<String, dynamic>> checklistDoc = firestore.collection('users').doc(uid).collection('checklists').doc(session.checklistId);

    final DocumentReference<Map<String, dynamic>> sessionDoc;
    if (isNewSession) {
      sessionDoc = sessionsCollection.doc();
      batch.set(sessionDoc, session.toMap());
    } else {
      sessionDoc = sessionsCollection.doc(session.id);
      batch.update(sessionDoc, session.toMap());
    }

    final List<Map<String, dynamic>> itemMaps =
        <Map<String, dynamic>>[];
    for (final ChecklistItem item in updatedItems) {
      itemMaps.add(item.toMap());
    }

    final Map<String, dynamic> checklistUpdates = <String, dynamic>{
      'items': itemMaps,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (isNewSession) {
      checklistUpdates['sessionCount'] = FieldValue.increment(1);
      checklistUpdates['lastPacked'] = session.packedAt;
    }

    batch.update(checklistDoc, checklistUpdates);
    await offlineWrite(batch.commit());
    return sessionDoc.id;
  }

  Future<String> add(String uid, PackingSession session) async {
    final doc =
        firestore.collection('users').doc(uid).collection('sessions').doc();
    await offlineWrite(doc.set(session.toMap()));
    return doc.id;
  }

  Future<void> update(String uid, PackingSession session) {
    return offlineWrite(
  firestore.collection('users').doc(uid).collection('sessions').doc(session.id).update(session.toMap()),
);
  }
}
