import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/checklist_item.dart';

class PackingProgress {
  const PackingProgress({
    this.checkedIds = const <String>{},
    this.extraItems = const <ChecklistItem>[],
  });

  final Set<String> checkedIds;
  final List<ChecklistItem> extraItems;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'checkedIds': checkedIds.toList(),
      'extraItems':
          extraItems.map((ChecklistItem item) => item.toMap()).toList(),
    };
  }

  factory PackingProgress.fromMap(Map<String, dynamic> map) {
    final Set<String> checked = <String>{};
    final Object? rawChecked = map['checkedIds'];
    if (rawChecked is List) {
      for (final Object? entry in rawChecked) {
        if (entry is String && entry.isNotEmpty) {
          checked.add(entry);
        }
      }
    }

    final List<ChecklistItem> extras = <ChecklistItem>[];
    final Object? rawExtras = map['extraItems'];
    if (rawExtras is List) {
      for (final Object? entry in rawExtras) {
        if (entry is Map<String, dynamic>) {
          final ChecklistItem item = ChecklistItem.fromMap(entry);
          if (item.id.isNotEmpty && item.name.isNotEmpty) {
            extras.add(item);
          }
        }
      }
    }

    return PackingProgress(checkedIds: checked, extraItems: extras);
  }
}

class PackingProgressService {
  static String key(String uid, String checklistId) =>
      'packing_${uid}_$checklistId';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<void> save(
    String uid,
    String checklistId,
    PackingProgress progress,
  ) async {
    await (await _prefs).setString(
      key(uid, checklistId),
      jsonEncode(progress.toMap()),
    );
  }

  Future<PackingProgress?> load(String uid, String checklistId) async {
    final Object? saved = (await _prefs).get(key(uid, checklistId));
    if (saved is! String) return null;
    try {
      final Object? data = jsonDecode(saved);
      if (data is Map<String, dynamic>) {
        return PackingProgress.fromMap(data);
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  Future<void> delete(String uid, String checklistId) async {
    await (await _prefs).remove(key(uid, checklistId));
  }
}