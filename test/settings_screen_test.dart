import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/screens/settings_screen.dart';
import 'package:before_go/utils/app_theme.dart';

import 'helpers/fake_checklist_service.dart';
import 'helpers/fake_settings_service.dart';

/// Opens Settings with [settings] as the saved cities on the device.
Future<FakeSettingsService> pumpSettings(
  WidgetTester tester, {
  FakeSettingsService? settings,
}) async {
  final service = settings ?? FakeSettingsService();
  await tester.pumpWidget(
    withChecklists(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: SettingsScreen()),
      ),
      settings: service,
    ),
  );
  await tester.pumpAndSettle();
  return service;
}

Future<void> openAddCityDialog(WidgetTester tester) async {
  await tester.tap(find.text('Add city'));
  await tester.pumpAndSettle();
}

Future<void> submitCity(WidgetTester tester, String name) async {
  await tester.enterText(find.byType(TextFormField), name);
  await tester.tap(find.widgetWithText(TextButton, 'Add'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Settings shows the cities saved on the device', (tester) async {
    await pumpSettings(
      tester,
      settings: FakeSettingsService(
        cities: ['Izmir', 'Bursa'],
        defaultCity: 'Bursa',
      ),
    );

    expect(find.text('Izmir'), findsOneWidget);
    expect(find.text('Bursa'), findsOneWidget);
    expect(find.text('Default'), findsOneWidget);
    expect(find.byIcon(Icons.star), findsOneWidget);
    expect(find.text('Signed in as test@example.com'), findsOneWidget);
  });

  testWidgets('Adding a city with an empty name shows an error', (tester) async {
    await pumpSettings(tester);
    await openAddCityDialog(tester);

    await submitCity(tester, '   ');

    expect(find.text('Please enter a city name'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('Adding a city that is already saved shows an error', (tester) async {
    await pumpSettings(tester);
    await openAddCityDialog(tester);

    await submitCity(tester, 'istanbul');

    expect(find.text('This city is already saved'), findsOneWidget);
  });

  testWidgets('A valid city is saved and confirmed with a SnackBar',
      (tester) async {
    final service = await pumpSettings(tester);
    await openAddCityDialog(tester);

    await submitCity(tester, 'Izmir');

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Izmir'), findsOneWidget);
    expect(find.text('“Izmir” added'), findsOneWidget);
    expect(service.cities, contains('Izmir'));
  });

  testWidgets('Tapping a city saves it as the default', (tester) async {
    final service = await pumpSettings(tester);

    await tester.tap(find.text('Ankara'));
    await tester.pumpAndSettle();

    expect(service.defaultCity, 'Ankara');
    expect(find.text('Ankara is now the default city'), findsOneWidget);
  });

  testWidgets('Removing the default city moves the default to the next city',
      (tester) async {
    final service = await pumpSettings(tester);

    await tester.tap(find.byTooltip('Remove Istanbul'));
    await tester.pumpAndSettle();

    expect(find.text('Istanbul'), findsNothing);
    expect(find.text('“Istanbul” removed'), findsOneWidget);
    expect(service.cities, ['Tekirdağ', 'Ankara']);
    expect(service.defaultCity, 'Tekirdağ');
  });

  testWidgets('The last city cannot be removed', (tester) async {
    await pumpSettings(
      tester,
      settings: FakeSettingsService(cities: ['Istanbul']),
    );

    final button = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.close),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('A failed save keeps the old cities and shows the error',
      (tester) async {
    final service = FakeSettingsService()
      ..saveError = PlatformException(code: 'write-failed');
    await pumpSettings(tester, settings: service);

    await tester.tap(find.byTooltip('Remove Istanbul'));
    await tester.pumpAndSettle();

    expect(find.text('Istanbul'), findsOneWidget);
    expect(
      find.text('Could not save your cities. Please try again.'),
      findsOneWidget,
    );
    expect(service.cities, contains('Istanbul'));
  });

  testWidgets('A failed load shows the error and can be retried',
      (tester) async {
    final service = FakeSettingsService(cities: ['Izmir'])
      ..loadError = PlatformException(code: 'read-failed');
    await pumpSettings(tester, settings: service);

    expect(find.text('Could not load your saved cities.'), findsOneWidget);

    service.loadError = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Could not load your saved cities.'), findsNothing);
    expect(find.text('Izmir'), findsOneWidget);
  });

  testWidgets('Log out asks for confirmation first', (tester) async {
    await pumpSettings(tester);

    // The button is below the fold, so scroll until the list builds it.
    await tester.scrollUntilVisible(
      find.text('Log out'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();

    expect(find.text('Log out?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Log out?'), findsNothing);
  });

  for (final size in const [Size(360, 640), Size(412, 915)]) {
    testWidgets('Settings has no overflow at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpSettings(tester);

      expect(tester.takeException(), isNull);
    });
  }
}
