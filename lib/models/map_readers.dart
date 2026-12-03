import 'package:cloud_firestore/cloud_firestore.dart';

class MapReaders {
  MapReaders._();

  static String readString(Map<String, dynamic> map, String key) {
    final value = map[key];
    return value is String ? value : '';
  }

  static int readInt(Map<String, dynamic> map, String key) {
    final value = map[key];
    return value is num ? value.toInt() : 0;
  }

  static DateTime? readDate(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  static List<dynamic> readList(Map<String, dynamic> map, String key) {
    final value = map[key];
    return value is List ? value : const [];
  }
}
