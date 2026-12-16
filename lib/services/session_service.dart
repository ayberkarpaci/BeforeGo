import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/packing_session.dart';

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

  Future<String> add(String uid, PackingSession session) async {
    final doc =
        firestore.collection('users').doc(uid).collection('sessions').doc();
    await doc.set(session.toMap());
    return doc.id;
  }

  Future<void> update(String uid, PackingSession session) {
    return firestore.collection('users').doc(uid).collection('sessions').doc(session.id).update(session.toMap());
  }
}