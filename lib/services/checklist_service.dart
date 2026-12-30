import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/checklist.dart';
import 'offline_write.dart';

/// Reads and writes the signed-in user's checklists in Firestore at
/// `users/{uid}/checklists/{id}`. Only this class talks to Firestore for
/// checklists; ChecklistProvider calls it and screens use the provider.
///
/// Methods throw [FirebaseException] on failure (e.g. permission denied).
/// ChecklistProvider catches it and shows a message instead. Writes made
/// without a connection are kept on the device, see [offlineWrite].
class ChecklistService {
  ChecklistService({FirebaseFirestore? firestore})
      : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;

  // Read lazily so a test can extend this class without starting Firebase.
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _checklists(String uid) =>
      _firestore.collection('users').doc(uid).collection('checklists');

  /// Emits the user's checklists every time one of them changes, newest
  /// first. Sorting happens here instead of with orderBy, so a checklist
  /// that is still being saved (createdAt not set by the server yet) is
  /// not left out.
  Stream<List<Checklist>> watchChecklists(String uid) {
    return _checklists(uid).snapshots().map((snapshot) {
      final checklists = snapshot.docs
          .map((doc) => Checklist.fromMap(doc.id, doc.data()))
          .toList();
      checklists.sort(_newestFirst);
      return checklists;
    });
  }

  /// Saves a new checklist with a Firestore generated id and returns that id.
  Future<String> add(String uid, Checklist checklist) async {
    final doc = _checklists(uid).doc();
    await offlineWrite(doc.set({
      ...checklist.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }));
    return doc.id;
  }

  /// Saves the edited fields of an existing checklist. createdAt is left as
  /// it is in Firestore.
  Future<void> update(String uid, Checklist checklist) {
    final data = checklist.toMap()
      ..remove('createdAt')
      ..['updatedAt'] = FieldValue.serverTimestamp();
    return offlineWrite(_checklists(uid).doc(checklist.id).update(data));
  }

  Future<void> delete(String uid, String id) {
    return offlineWrite(_checklists(uid).doc(id).delete());
  }

  /// Writes a deleted checklist back with its old id and dates, used by the
  /// Undo button after a delete. A checklist made without a connection has
  /// no dates yet, so the server sets them.
  Future<void> restore(String uid, Checklist checklist) {
    return offlineWrite(_checklists(uid).doc(checklist.id).set({
      ...checklist.toMap(),
      'createdAt': checklist.createdAt ?? FieldValue.serverTimestamp(),
      'updatedAt': checklist.updatedAt ?? FieldValue.serverTimestamp(),
    }));
  }

  static int _newestFirst(Checklist a, Checklist b) {
    final aDate = a.createdAt;
    final bDate = b.createdAt;
    if (aDate == null && bDate == null) return 0;
    // Not saved by the server yet, so it is the one just created.
    if (aDate == null) return -1;
    if (bDate == null) return 1;
    return bDate.compareTo(aDate);
  }
}
