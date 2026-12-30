import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/models/checklist.dart';
import 'package:before_go/models/checklist_item.dart';
import 'package:before_go/utils/app_theme.dart';
import 'package:before_go/widgets/checklist_card.dart';

void main() {
  /// Shows the card of a checklist with [count] items.
  Future<void> pumpCard(WidgetTester tester, int count) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: ChecklistCard(
            checklist: Checklist(
              id: 'exam',
              title: 'Exam',
              city: 'Istanbul',
              iconName: 'library',
              items: [
                for (var i = 0; i < count; i++)
                  ChecklistItem(id: '$i', name: 'Item $i'),
              ],
            ),
            onTap: () {},
            onRemove: () {},
          ),
        ),
      ),
    );
  }

  testWidgets('The card counts one item as "1 item"', (tester) async {
    await pumpCard(tester, 1);
    expect(find.text('Istanbul · 1 item'), findsOneWidget);

    await pumpCard(tester, 2);
    expect(find.text('Istanbul · 2 items'), findsOneWidget);
  });
}
