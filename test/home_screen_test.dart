import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/screens/home_screen.dart';
import 'package:before_go/screens/main_shell.dart';
import 'package:before_go/utils/app_theme.dart';
import 'package:before_go/widgets/checklist_card.dart';
import 'package:before_go/widgets/weather_banner.dart';

import 'helpers/fake_checklist_service.dart';
import 'helpers/fake_weather_service.dart';

Future<void> pumpHome(WidgetTester tester) async {
  await tester.pumpWidget(
    withChecklists(
      MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Home shows every checklist as a card', (tester) async {
    await pumpHome(tester);

    expect(find.byType(ChecklistCard), findsNWidgets(sampleChecklists.length));
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Istanbul · 5 items'), findsOneWidget);
    expect(find.text('2 often forgotten'), findsOneWidget);
    expect(
      find.textContaining('Last packed'),
      findsNWidgets(sampleChecklists.length),
    );
  });

  testWidgets('Home shows the weather tip for the default city', (tester) async {
    await pumpHome(tester);

    expect(find.byType(WeatherBanner), findsOneWidget);
    expect(find.text('Istanbul today: rain 70%'), findsOneWidget);
    expect(find.text('Take: Umbrella'), findsOneWidget);
  });

  testWidgets('A failed weather request still shows the checklists',
      (tester) async {
    final weather = FakeWeatherService()..failWith = 'Weather is unavailable';
    await tester.pumpWidget(
      withChecklists(
        MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
        weather: weather,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Istanbul: Weather is unavailable'), findsOneWidget);
    expect(find.byType(ChecklistCard), findsNWidgets(sampleChecklists.length));

    weather.failWith = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Istanbul today: rain 70%'), findsOneWidget);
  });

  testWidgets('A new account sees the weather tip above the empty state',
      (tester) async {
    await tester.pumpWidget(
      withChecklists(
        MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
        service: FakeChecklistService(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(WeatherBanner), findsOneWidget);
    expect(find.text('No checklists yet'), findsOneWidget);
  });

  testWidgets('Choosing a new default city in Settings updates the Home tip',
      (tester) async {
    await tester.pumpWidget(
      withChecklists(
        MaterialApp(theme: AppTheme.light, home: const MainShell()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ankara'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Checklists'));
    await tester.pumpAndSettle();

    expect(find.text('Ankara today: rain 10%'), findsOneWidget);
    expect(find.text('Take: Gloves and scarf'), findsOneWidget);
  });

  testWidgets('Removing a checklist deletes it through the provider',
      (tester) async {
    final service = FakeChecklistService(sampleChecklists);
    await tester.pumpWidget(withChecklists(
      MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      service: service,
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Remove checklist').first);
    await tester.pumpAndSettle();

    expect(find.text('Library'), findsNothing);
    expect(find.text('“Library” deleted'), findsOneWidget);
    expect(service.saved.map((c) => c.id), isNot(contains('library')));
  });

  testWidgets('Undo brings a deleted checklist back with its items',
      (tester) async {
    final service = FakeChecklistService(sampleChecklists);
    await tester.pumpWidget(withChecklists(
      MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      service: service,
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Remove checklist').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(find.text('Library'), findsOneWidget);
    expect(find.text('“Library” is back'), findsOneWidget);
    expect(find.byType(ChecklistCard), findsNWidgets(sampleChecklists.length));
    final restored = service.saved.firstWhere((c) => c.id == 'library');
    expect(restored.items.length, sampleChecklists.first.items.length);
  });

  testWidgets('The Undo message goes away by itself', (tester) async {
    await pumpHome(tester);

    await tester.tap(find.byTooltip('Remove checklist').first);
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('A failed delete keeps the checklist and shows the error',
      (tester) async {
    final service = FakeChecklistService(sampleChecklists)
      ..writeError = offlineError();
    await tester.pumpWidget(withChecklists(
      MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      service: service,
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Remove checklist').first);
    await tester.pumpAndSettle();

    expect(find.text('Library'), findsOneWidget);
    expect(
      find.text('Could not delete the checklist. Check your internet connection.'),
      findsOneWidget,
    );
  });

  testWidgets('The delete SnackBar does not cover the + button, which only shows on Home',
      (tester) async {
    await tester.pumpWidget(
      withChecklists(
        MaterialApp(theme: AppTheme.light, home: const MainShell()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Remove checklist').first);
    await tester.pumpAndSettle();

    final button = tester.getRect(find.byType(FloatingActionButton));
    final undoBar = tester.getRect(find.byType(SnackBar));
    expect(button.overlaps(undoBar), isFalse);

    await tester.tap(find.text('Stats'));
    await tester.pumpAndSettle();
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('Home shows a message when every checklist is removed', (tester) async {
    await pumpHome(tester);

    for (var i = 0; i < sampleChecklists.length; i++) {
      await tester.tap(find.byTooltip('Remove checklist').first);
      await tester.pumpAndSettle();
    }

    expect(find.byType(ChecklistCard), findsNothing);
    expect(find.text('No checklists yet'), findsOneWidget);
  });

  Future<void> pumpHomeWith(WidgetTester tester, FakeChecklistService service) {
    return tester.pumpWidget(withChecklists(
      MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      service: service,
    ));
  }

  testWidgets('Home shows a spinner while checklists load', (tester) async {
    await pumpHomeWith(tester, FakeChecklistService()..neverLoads = true);
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(ChecklistCard), findsNothing);
  });

  testWidgets('A new account sees the empty state', (tester) async {
    await pumpHomeWith(tester, FakeChecklistService());
    await tester.pumpAndSettle();

    expect(find.text('No checklists yet'), findsOneWidget);
    expect(find.text('Tap + to create your first checklist.'), findsOneWidget);
  });

  testWidgets('A failed load shows the error and can be retried',
      (tester) async {
    final service = FakeChecklistService(sampleChecklists)
      ..loadError = offlineError();
    await pumpHomeWith(tester, service);
    await tester.pumpAndSettle();

    expect(
      find.text('Could not load your checklists. Check your internet connection.'),
      findsOneWidget,
    );
    expect(find.byType(ChecklistCard), findsNothing);

    service.loadError = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.byType(ChecklistCard), findsNWidgets(sampleChecklists.length));
  });

  for (final size in const [Size(360, 640), Size(412, 915)]) {
    testWidgets('Home error state has no overflow at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpHomeWith(
          tester, FakeChecklistService()..loadError = offlineError());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  }

  for (final size in const [Size(360, 640), Size(412, 915)]) {
    testWidgets('Home has no overflow at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpHome(tester);

      expect(tester.takeException(), isNull);
    });
  }
}
