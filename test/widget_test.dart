import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/main.dart';
import 'package:before_go/models/app_user.dart';

import 'helpers/fake_auth_service.dart';
import 'helpers/fake_checklist_service.dart';
import 'helpers/fake_connectivity_service.dart';
import 'helpers/fake_session_service.dart';
import 'helpers/fake_settings_service.dart';
import 'helpers/fake_weather_cache_service.dart';
import 'helpers/fake_weather_service.dart';

BeforeGoApp _app([FakeAuthService? auth]) => BeforeGoApp(
  authService: auth ?? FakeAuthService(),
  checklistService: FakeChecklistService(),
  settingsService: FakeSettingsService(),
  weatherService: FakeWeatherService(),
  sessionService: FakeSessionService(),
  connectivityService: FakeConnectivityService(),
  weatherCacheService: FakeWeatherCacheService(),
);

void main() {
  testWidgets('App starts on the welcome screen', (WidgetTester tester) async {
    await tester.pumpWidget(_app());
    await tester.pump();

    expect(find.text('BeforeGo'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
  });

  testWidgets('Log in opens the tabs with the bottom bar', (
    WidgetTester tester,
  ) async {
    final auth = FakeAuthService()..addAccount('ayse@example.com', 'secret1');
    await tester.pumpWidget(_app(auth));
    await tester.pump();

    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'ayse@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'secret1');
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();

    expect(find.text('Checklists'), findsOneWidget);
    expect(find.text('Settings'), findsWidgets);
  });

  testWidgets('A saved session opens Home without logging in', (tester) async {
    final auth = FakeAuthService(
      signedIn: const AppUser(id: 'u1', email: 'ayse@example.com'),
    );
    await tester.pumpWidget(_app(auth));
    await tester.pumpAndSettle();

    expect(find.text('Checklists'), findsOneWidget);
    expect(find.text('Create an account'), findsNothing);
  });

  testWidgets('A spinner shows while the session is checked', (tester) async {
    final auth = FakeAuthService()..neverReportsSession = true;
    await tester.pumpWidget(_app(auth));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Create an account'), findsNothing);
  });
}
