import 'package:flutter/foundation.dart' show mergeSort;
import 'package:flutter/material.dart';

import 'checklist_colors.dart';
import 'checklist_icons.dart';
import 'checklist_item.dart';
import 'map_readers.dart';

/// A preparation checklist for one situation, e.g. "Library" or "Gym".
class Checklist {
  final String id;
  final String title;

  /// The city used for this checklist's weather tip.
  final String city;
  final String iconName;
  final String colorName;
  final List<ChecklistItem> items;
  final int sessionCount;
  final DateTime? lastPacked;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Checklist({
    required this.id,
    required this.title,
    required this.city,
    required this.iconName,
    required this.items,
    this.colorName = 'green',
    this.sessionCount = 0,
    this.lastPacked,
    this.createdAt,
    this.updatedAt,
  });

  IconData get icon => ChecklistIcons.iconFor(iconName);

  Color get color => ChecklistColors.colorFor(colorName);

  String get coverImageUrl => ChecklistIcons.coverFor(iconName);

  /// Items with the highest score first.
  List<ChecklistItem> get sortedItems {
    final sorted = [...items];
    mergeSort(sorted, compare: (a, b) => b.score.compareTo(a.score));
    return sorted;
  }

  int get oftenForgottenCount =>
      items.where((item) => item.isOftenForgotten).length;

  factory Checklist.fromMap(String id, Map<String, dynamic> map) {
    return Checklist(
      id: id,
      title: MapReaders.readString(map, 'title'),
      city: MapReaders.readString(map, 'city'),
      iconName: MapReaders.readString(map, 'iconName'),
      colorName: MapReaders.readString(map, 'colorName'),
      items: MapReaders.readList(map, 'items')
          .whereType<Map<String, dynamic>>()
          .map(ChecklistItem.fromMap)
          .toList(),
      sessionCount: MapReaders.readInt(map, 'sessionCount'),
      lastPacked: MapReaders.readDate(map, 'lastPacked'),
      createdAt: MapReaders.readDate(map, 'createdAt'),
      updatedAt: MapReaders.readDate(map, 'updatedAt'),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'city': city,
      'iconName': iconName,
      'colorName': colorName,
      'items': items.map((item) => item.toMap()).toList(),
      'sessionCount': sessionCount,
      'lastPacked': lastPacked,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  Checklist copyWith({
    String? title,
    String? city,
    String? iconName,
    String? colorName,
    List<ChecklistItem>? items,
    int? sessionCount,
    DateTime? lastPacked,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Checklist(
      id: id,
      title: title ?? this.title,
      city: city ?? this.city,
      iconName: iconName ?? this.iconName,
      colorName: colorName ?? this.colorName,
      items: items ?? this.items,
      sessionCount: sessionCount ?? this.sessionCount,
      lastPacked: lastPacked ?? this.lastPacked,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
