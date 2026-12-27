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
/// that use the same phone.
Future<(AuthProvider, SettingsProvider)> pumpApp(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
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
}
