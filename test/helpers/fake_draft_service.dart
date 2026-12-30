import 'package:before_go/models/checklist.dart';
import 'package:before_go/services/draft_service.dart';

class FakeDraftService extends DraftService {
  final Map<String, Checklist> drafts = {};

  @override
  Future<void> save(String uid, Checklist draft) async => drafts[uid] = draft;

  @override
  Future<Checklist?> load(String uid) async => drafts[uid];

  @override
  Future<void> delete(String uid) async => drafts.remove(uid);
}
