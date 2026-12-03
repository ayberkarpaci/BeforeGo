import 'map_readers.dart';

/// One item on a checklist, e.g. "Laptop charger".
class ChecklistItem {
  final String id;
  final String name;

  /// How many times the item was forgotten in total.
  final int totalForgets;

  /// How many times the item was forgotten in the checklist's last 5 sessions.
  final int recentForgets;

  const ChecklistItem({
    required this.id,
    required this.name,
    this.totalForgets = 0,
    this.recentForgets = 0,
  });

  /// Ranking rule: total forgets + forgets in the last 5 sessions,
  /// so a recent forget counts twice.
  int get score => totalForgets + recentForgets;

  bool get isOftenForgotten => recentForgets > 0;

  factory ChecklistItem.fromMap(Map<String, dynamic> map) {
    return ChecklistItem(
      id: MapReaders.readString(map, 'id'),
      name: MapReaders.readString(map, 'name'),
      totalForgets: MapReaders.readInt(map, 'totalForgets'),
      recentForgets: MapReaders.readInt(map, 'recentForgets'),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'totalForgets': totalForgets,
      'recentForgets': recentForgets,
    };
  }

  ChecklistItem copyWith({
    String? id,
    String? name,
    int? totalForgets,
    int? recentForgets,
  }) {
    return ChecklistItem(
      id: id ?? this.id,
      name: name ?? this.name,
      totalForgets: totalForgets ?? this.totalForgets,
      recentForgets: recentForgets ?? this.recentForgets,
    );
  }
}
