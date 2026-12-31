import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:before_go/models/checklist.dart';
import 'package:before_go/models/checklist_item.dart';
import 'package:before_go/routes.dart';
import 'package:before_go/services/packing_progress_service.dart';
import 'package:before_go/widgets/item_tile.dart';

import 'helpers/fake_checklist_service.dart';
import 'helpers/fake_packing_progress_service.dart';

const PackingProgress sampleProgress = PackingProgress(
  checkedIds: <String>{'i1', 'weather_Umbrella'},
  extraItems: <ChecklistItem>[
    ChecklistItem(id: 'weather_Umbrella', name: 'Umbrella'),
  ],
);

void main() {
  final service = PackingProgressService();

  test('saved progress is read back only for the same user and checklist',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await service.save('u1', 'gym', sampleProgress);

    final loaded = await service.load('u1', 'gym');
    expect(loaded?.checkedIds, sampleProgress.checkedIds);
    expect(
      loaded?.extraItems.single.toMap(),
      sampleProgress.extraItems.single.toMap(),
    );
    expect(await service.load('u2', 'gym'), isNull);
    expect(await service.load('u1', 'work'), isNull);

    await service.delete('u1', 'gym');
    expect(await service.load('u1', 'gym'), isNull);
  });

  test('missing or broken saved progress is ignored', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    expect(await service.load('u1', 'gym'), isNull);

    for (final Object broken in <Object>['', '{"checkedIds":', '[1, 2]', 'null', 5]) {
      SharedPreferences.setMockInitialValues(<String, Object>{
        PackingProgressService.key('u1', 'gym'): broken,
      });
      expect(
        await service.load('u1', 'gym'),
        isNull,
        reason: 'saved: $broken',
      );
    }
  });

  test('progress with wrong fields keeps the usable ones', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      PackingProgressService.key('u1', 'gym'):
          '{"checkedIds": [1, "", "i1"], "extraItems": ["x", {"id": "", "name": "Bad"}, {"id": "weather_Hat", "name": "Hat"}]}',
    });

    final loaded = await service.load('u1', 'gym');
    expect(loaded?.checkedIds, <String>{'i1'});
    expect(loaded?.extraItems.single.id, 'weather_Hat');
    expect(loaded?.extraItems.single.name, 'Hat');
  });

  testWidgets('PackingScreen restores, saves, and clears progress on finish',
      (tester) async {
    final Checklist gym = sampleChecklists.firstWhere((c) => c.id == 'gym');
    final ChecklistItem firstItem = gym.items.first;
    final String key = PackingProgressService.key('test-user', gym.id);
    final progress = FakePackingProgressService()
      ..entries[key] = PackingProgress(
        checkedIds: <String>{firstItem.id},
        extraItems: const <ChecklistItem>[
          ChecklistItem(id: 'weather_Umbrella', name: 'Umbrella'),
        ],
      );

    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      withChecklists(
        MaterialApp(navigatorKey: navigatorKey, routes: AppRoutes.routes),
        packingProgress: progress,
      ),
    );
    navigatorKey.currentState!.pushNamed(AppRoutes.packing, arguments: gym);
    await tester.pumpAndSettle();

    final int total = gym.items.length + 1;
    expect(find.text('Umbrella'), findsOneWidget);
    expect(find.text('1 of $total ready'), findsOneWidget);

    final Finder umbrellaTile = find.widgetWithText(ItemTile, 'Umbrella');
    await tester.ensureVisible(umbrellaTile);
    await tester.tap(
      find.descendant(of: umbrellaTile, matching: find.byType(Checkbox)),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('2 of $total ready', skipOffstage: false),
      findsOneWidget,
    );
    expect(progress.entries[key]?.checkedIds, contains('weather_Umbrella'));

    await tester.ensureVisible(find.text("I'm ready"));
    await tester.tap(find.text("I'm ready"));
    await tester.pumpAndSettle();

    expect(progress.entries, isEmpty);
  });
}