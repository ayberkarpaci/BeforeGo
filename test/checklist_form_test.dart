import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/models/checklist.dart';
import 'package:before_go/routes.dart';
import 'package:before_go/utils/app_theme.dart';

import 'helpers/fake_checklist_service.dart';
import 'helpers/fake_settings_service.dart';

final Checklist gym = sampleChecklists.firstWhere((c) => c.id == 'gym');

Future<void> openForm(
  WidgetTester tester,
  FakeChecklistService service, [
  Checklist? checklist,
  FakeSettingsService? settings,
]) async {
  final navigatorKey = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    withChecklists(
      MaterialApp(
        navigatorKey: navigatorKey,
        theme: AppTheme.light,
        routes: AppRoutes.routes,
      ),
      service: service,
      settings: settings,
    ),
  );
  navigatorKey.currentState!
      .pushNamed(AppRoutes.checklistForm, arguments: checklist);
  await tester.pumpAndSettle();
}

Future<void> addItem(WidgetTester tester, String name) async {
  await tester.enterText(find.widgetWithText(TextFormField, 'Add item'), name);
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byTooltip('Add item'));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Add item'));
  await tester.pump();
}

Future<void> tapSave(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.text('Save'),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Save'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Editing keeps item ids and forget counts', (tester) async {
    final service = FakeChecklistService(sampleChecklists);
    await openForm(tester, service, gym);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Checklist name'), 'Gym bag');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Remove Gym shoes'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove Gym shoes'));
    await tester.pump();
    await addItem(tester, 'Lock');
    await tapSave(tester);

    final saved = service.saved.firstWhere((c) => c.id == 'gym');
    expect(saved.title, 'Gym bag');
    expect(saved.sessionCount, gym.sessionCount);
    expect(saved.items.map((item) => item.name),
        ['Towel', 'Water bottle', 'Lock']);

    final towel = saved.items[0];
    expect(towel.id, 'g1');
    expect(towel.totalForgets, 2);
    expect(towel.recentForgets, 1);

    final bottle = saved.items[1];
    expect(bottle.id, 'g2');
    expect(bottle.totalForgets, 1);

    final lock = saved.items[2];
    expect(lock.id, isNotEmpty);
    expect(['g1', 'g2', 'g3'], isNot(contains(lock.id)));
    expect(lock.totalForgets, 0);
    expect(lock.recentForgets, 0);
  });

  testWidgets('New checklist items get different ids', (tester) async {
    final service = FakeChecklistService();
    await openForm(tester, service);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Checklist name'), 'Library');
    await addItem(tester, 'Laptop');
    await addItem(tester, 'Charger');
    await tapSave(tester);

    final saved = service.saved.single;
    expect(saved.items.map((item) => item.name), ['Laptop', 'Charger']);
    expect(saved.items[0].id, isNot(saved.items[1].id));
  });

  testWidgets('Dragging an item keeps the new order and the scores',
      (tester) async {
    final service = FakeChecklistService(sampleChecklists);
    await openForm(tester, service, gym);

    final handle = find.byIcon(Icons.drag_handle).first;
    await tester.ensureVisible(handle);
    await tester.pumpAndSettle();
    await tester.timedDrag(
        handle, const Offset(0, 200), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tapSave(tester);

    final saved = service.saved.firstWhere((c) => c.id == 'gym');
    expect(saved.items.map((item) => item.id), ['g2', 'g3', 'g1']);

    for (final item in saved.items) {
      final before = gym.items.firstWhere((old) => old.id == item.id);
      expect(item.totalForgets, before.totalForgets);
      expect(item.recentForgets, before.recentForgets);
    }
  });

  testWidgets('Editing keeps a city that is not saved on this phone',
      (tester) async {
    final trip = gym.copyWith(city: 'Tekirdağ');
    final service = FakeChecklistService([trip]);
    await openForm(
        tester, service, trip, FakeSettingsService(cities: ['Istanbul']));

    expect(find.text('Tekirdağ'), findsOneWidget);
    await tapSave(tester);
    expect(service.saved.single.city, 'Tekirdağ');
  });

  testWidgets('The checklist city can be chosen again after another city',
      (tester) async {
    final trip = gym.copyWith(city: 'Tekirdağ');
    final service = FakeChecklistService([trip]);
    await openForm(
        tester, service, trip, FakeSettingsService(cities: ['Istanbul']));

    for (final city in ['Istanbul', 'Tekirdağ']) {
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(city).last);
      await tester.pumpAndSettle();
    }
    await tapSave(tester);
    expect(service.saved.single.city, 'Tekirdağ');
  });
}
