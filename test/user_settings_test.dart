import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:before_go/main.dart';
import 'package:before_go/providers/auth_provider.dart';
import 'package:before_go/providers/settings_provider.dart';
import 'package:before_go/services/settings_service.dart';

import 'helpers/fake_auth_service.dart';
import 'helpers/fake_checklist_service.dart';
import 'helpers/fake_connectivity_service.dart';
import 'helpers/fake_session_service.dart';
import 'helpers/fake_weather_service.dart';

/// Starts the whole app with real Shared Preferences code and two accounts
/// that use the same phone. [saved] is what is already on the phone.
Future<(AuthProvider, SettingsProvider)> pumpApp(
  WidgetTester tester, {
  Map<String, Object> saved = const {},
}) async {
  SharedPreferences.setMockInitialValues(saved);
  await tester.pumpWidget(
    BeforeGoApp(
      authService: FakeAuthService()
        ..addAccount('ayse@example.com', 'secret1')
        ..addAccount('mert@example.com', 'secret2'),
      checklistService: FakeChecklistService(),
      settingsService: SettingsService(),
      weatherService: FakeWeatherService(),
      sessionService: FakeSessionService(),
      connectivityService: FakeConnectivityService(),
    ),
  );
  await tester.pumpAndSettle();
  final context = tester.element(find.byType(MaterialApp));
  return (context.read<AuthProvider>(), context.read<SettingsProvider>());
}

/// Logs in on the Login screen, so the tabs open like in the real app.
Future<void> logInFromScreen(WidgetTester tester) async {
  await tester.tap(find.text('Log in'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextFormField).at(0), 'ayse@example.com');
  await tester.enterText(find.byType(TextFormField).at(1), 'secret1');
  await tester.tap(find.text('Log in'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a second user on the phone gets their own cities', (
    tester,
  ) async {
    final (auth, settings) = await pumpApp(tester);

    await auth.logIn('ayse@example.com', 'secret1');
    await tester.pumpAndSettle();
    await settings.addCity('Ankara');
    await settings.setDefaultCity('Ankara');
    await auth.logOut();
    await auth.logIn('mert@example.com', 'secret2');
    await tester.pumpAndSettle();

    expect(settings.cities, ['Istanbul']);
    expect(settings.defaultCity, 'Istanbul');
  });

  testWidgets('the first user gets their cities back after logging in again', (
    tester,
  ) async {
    final (auth, settings) = await pumpApp(tester);

    await auth.logIn('ayse@example.com', 'secret1');
    await tester.pumpAndSettle();
    await settings.addCity('Ankara');
    await settings.setDefaultCity('Ankara');
    await auth.logOut();
    await auth.logIn('mert@example.com', 'secret2');
    await tester.pumpAndSettle();
    await settings.addCity('Izmir');
    await auth.logOut();
    await auth.logIn('ayse@example.com', 'secret1');
    await tester.pumpAndSettle();

    expect(settings.cities, ['Istanbul', 'Ankara']);
    expect(settings.defaultCity, 'Ankara');
  });

  group('last open tab', () {
    int openTab(WidgetTester tester) => tester
        .widget<NavigationBar>(find.byType(NavigationBar))
        .selectedIndex;

    // FakeAuthService gives the first account the id u1.
    const key = 'last_tab_u1';

    testWidgets('is saved when it changes', (tester) async {
      await pumpApp(tester);
      await logInFromScreen(tester);

      await tester.tap(find.text('Stats'));
      await tester.pumpAndSettle();

      expect(openTab(tester), 1);
      expect((await SharedPreferences.getInstance()).getInt(key), 1);
    });

    testWidgets('opens again after a restart', (tester) async {
      await pumpApp(tester, saved: {key: 1});
      await logInFromScreen(tester);

      expect(openTab(tester), 1);
    });

    for (final bad in <Object>[7, -1, 'stats']) {
      testWidgets('is Home when "$bad" was saved', (tester) async {
        await pumpApp(tester, saved: {key: bad});
        await logInFromScreen(tester);

        expect(openTab(tester), 0);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('is Home again after logging out', (tester) async {
      await pumpApp(tester);
      await logInFromScreen(tester);
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Log out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Log out'));
      await tester.pumpAndSettle();
      expect((await SharedPreferences.getInstance()).getInt(key), 0);

      await logInFromScreen(tester);
      expect(openTab(tester), 0);
    });
  });
}
