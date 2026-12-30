import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/models/checklist.dart';
import 'package:before_go/models/checklist_item.dart';
import 'package:before_go/utils/app_colors.dart';

void main() {
  test('toMap and fromMap keep every field', () {
    final checklist = Checklist(
      id: 'c1',
      title: 'Gym',
      city: 'Ankara',
      iconName: 'gym',
      items: const [
        ChecklistItem(id: 'i1', name: 'Towel', totalForgets: 3, recentForgets: 1),
      ],
      sessionCount: 4,
      lastPacked: DateTime(2026, 12, 1),
    );

    final copy = Checklist.fromMap('c1', checklist.toMap());

    expect(copy.id, 'c1');
    expect(copy.title, 'Gym');
    expect(copy.city, 'Ankara');
    expect(copy.iconName, 'gym');
    expect(copy.items.single.name, 'Towel');
    expect(copy.items.single.totalForgets, 3);
    expect(copy.items.single.recentForgets, 1);
    expect(copy.sessionCount, 4);
    expect(copy.lastPacked, DateTime(2026, 12, 1));
  });

  test('an empty map does not crash', () {
    final checklist = Checklist.fromMap('c1', {});

    expect(checklist.id, 'c1');
    expect(checklist.title, '');
    expect(checklist.city, '');
    expect(checklist.items, isEmpty);
    expect(checklist.sessionCount, 0);
    expect(checklist.lastPacked, isNull);
    expect(checklist.icon, Icons.local_library_outlined);
  });

  test('wrongly typed fields become default values', () {
    final checklist = Checklist.fromMap('c1', {
      'title': 42,
      'items': 'not a list',
      'sessionCount': '3',
      'lastPacked': 'yesterday',
    });

    expect(checklist.title, '');
    expect(checklist.items, isEmpty);
    expect(checklist.sessionCount, 0);
    expect(checklist.lastPacked, isNull);
  });

  test('broken items in the list are skipped', () {
    final checklist = Checklist.fromMap('c1', {
      'items': [
        {'id': 'i1', 'name': 'Laptop'},
        7,
        null,
        {'id': 'i2', 'name': 'Charger'},
      ],
    });

    expect(checklist.items.map((item) => item.name), ['Laptop', 'Charger']);
  });

  test('a Firestore Timestamp is read as a DateTime', () {
    final date = DateTime(2026, 12, 5, 18, 30);
    final checklist = Checklist.fromMap('c1', {
      'lastPacked': Timestamp.fromDate(date),
    });

    expect(checklist.lastPacked, date);
  });

  test('copyWith changes only the given fields', () {
    const checklist = Checklist(
      id: 'c1',
      title: 'Library',
      city: 'Istanbul',
      iconName: 'library',
      items: [],
    );

    final copy = checklist.copyWith(title: 'Lab Day', iconName: 'lab');

    expect(copy.id, 'c1');
    expect(copy.title, 'Lab Day');
    expect(copy.iconName, 'lab');
    expect(copy.city, 'Istanbul');
  });

  test('items with the same score keep the order the user chose', () {
    final checklist = Checklist(
      id: 'c1',
      title: 'Trip',
      city: 'Istanbul',
      iconName: 'trip',
      items: [
        for (var i = 0; i < 40; i++) ChecklistItem(id: 'i$i', name: 'Item $i'),
        const ChecklistItem(id: 'top', name: 'Charger', totalForgets: 2),
      ],
    );

    expect(checklist.sortedItems.map((item) => item.id),
        ['top', for (var i = 0; i < 40; i++) 'i$i']);
  });

  test('the color is saved, and old checklists are green', () {
    const checklist = Checklist(
      id: 'c1',
      title: 'Gym',
      city: 'Istanbul',
      iconName: 'gym',
      colorName: 'blue',
      items: [],
    );

    final copy = Checklist.fromMap('c1', checklist.toMap());
    expect(copy.colorName, 'blue');
    expect(copy.copyWith(title: 'Pool').color, checklist.color);

    final old = Checklist.fromMap('c2', {'title': 'Library'});
    expect(old.color, AppColors.primary);
  });
}
