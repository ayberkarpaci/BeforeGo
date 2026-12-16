import 'map_readers.dart';

class PackingSession {
  final String id;
  final String checklistId;
  final String checklistTitle;
  final DateTime packedAt;
  final List<String> forgottenItemIds;
  final List<String> forgottenItemNames;

  const PackingSession({
    required this.id,
    required this.checklistId,
    required this.checklistTitle,
    required this.packedAt,
    required this.forgottenItemIds,
    required this.forgottenItemNames,
  });

  factory PackingSession.fromMap(String id, Map<String, dynamic> map) {
    final List<dynamic> rawIds = MapReaders.readList(map, 'forgottenItemIds');
    final List<String> itemIds = <String>[];
    for (final dynamic value in rawIds) {
      if (value is String) {
        itemIds.add(value);
      }
    }

    final List<dynamic> rawNames =
        MapReaders.readList(map, 'forgottenItemNames');
    final List<String> itemNames = <String>[];
    for (final dynamic value in rawNames) {
      if (value is String) {
        itemNames.add(value);
      }
    }

    return PackingSession(
      id: id,
      checklistId: MapReaders.readString(map, 'checklistId'),
      checklistTitle: MapReaders.readString(map, 'checklistTitle'),
      packedAt: MapReaders.readDate(map, 'packedAt') ?? DateTime(1970),
      forgottenItemIds: itemIds,
      forgottenItemNames: itemNames,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'checklistId': checklistId,
      'checklistTitle': checklistTitle,
      'packedAt': packedAt,
      'forgottenItemIds': List<String>.from(forgottenItemIds),
      'forgottenItemNames': List<String>.from(forgottenItemNames),
    };
  }
}