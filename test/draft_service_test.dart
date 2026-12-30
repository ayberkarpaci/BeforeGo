import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:before_go/models/checklist.dart';
import 'package:before_go/models/checklist_item.dart';
import 'package:before_go/routes.dart';
import 'package:before_go/services/draft_service.dart';

import 'helpers/fake_checklist_service.dart';
import 'helpers/fake_draft_service.dart';

const Checklist beach = Checklist(
  id: '',
  title: 'Beach',
  city: 'Ankara',
  iconName: 'trip',
  colorName: 'blue',
  items: [ChecklistItem(id: 'b1', name: 'Hat')],
);

void main() {
  final service = DraftService();

  test('a saved draft is read back, only for the same user', () async {
    SharedPreferences.setMockInitialValues({});
    await service.save('u1', beach);

    final draft = await service.load('u1');
    expect(draft?.toMap(), beach.toMap());
    expect(await service.load('u2'), isNull);

    await service.delete('u1');
    expect(await service.load('u1'), isNull);
  });

  test('a missing or broken draft is ignored', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await service.load('u1'), isNull);

    for (final Object broken in ['', '{"title":', '[1, 2]', 'null', 5]) {
      SharedPreferences.setMockInitialValues({DraftService.key('u1'): broken});
      expect(await service.load('u1'), isNull, reason: 'saved: $broken');
    }
  });

  test('a draft with wrong fields keeps the usable ones', () async {
    SharedPreferences.setMockInitialValues({
      DraftService.key('u1'): '{"title": 3, "items": ["x", {"name": "Hat"}]}',
    });

    final draft = await service.load('u1');
    expect(draft?.title, '');
    expect(draft?.items.single.name, 'Hat');
  });

  testWidgets('The new checklist form opens with the draft', (tester) async {
    final drafts = FakeDraftService()..drafts['test-user'] = beach;
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      withChecklists(
        MaterialApp(navigatorKey: navigatorKey, routes: AppRoutes.routes),
        drafts: drafts,
      ),
    );
    navigatorKey.currentState!.pushNamed(AppRoutes.checklistForm);
    await tester.pumpAndSettle();

    expect(find.text('Beach'), findsOneWidget);
    expect(find.text('Hat'), findsOneWidget);

    await tester.ensureVisible(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Checklist saved'), findsOneWidget);
    expect(drafts.drafts, isEmpty);
  });
}
