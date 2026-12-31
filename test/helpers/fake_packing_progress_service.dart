import 'package:before_go/services/packing_progress_service.dart';

class FakePackingProgressService extends PackingProgressService {
  final Map<String, PackingProgress> entries = <String, PackingProgress>{};

  @override
  Future<void> save(
    String uid,
    String checklistId,
    PackingProgress progress,
  ) async {
    entries[PackingProgressService.key(uid, checklistId)] = progress;
  }

  @override
  Future<PackingProgress?> load(String uid, String checklistId) async {
    return entries[PackingProgressService.key(uid, checklistId)];
  }

  @override
  Future<void> delete(String uid, String checklistId) async {
    entries.remove(PackingProgressService.key(uid, checklistId));
  }
}