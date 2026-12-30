import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/checklist.dart';

class DraftService {
  static String key(String uid) => 'draft_$uid';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<void> save(String uid, Checklist draft) async {
    await (await _prefs).setString(key(uid), jsonEncode(draft.toMap()));
  }

  Future<Checklist?> load(String uid) async {
    final saved = (await _prefs).get(key(uid));
    if (saved is! String) return null;
    try {
      final data = jsonDecode(saved);
      if (data is Map<String, dynamic>) return Checklist.fromMap('', data);
    } on FormatException {
      return null;
    }
    return null;
  }

  Future<void> delete(String uid) async {
    await (await _prefs).remove(key(uid));
  }
}
