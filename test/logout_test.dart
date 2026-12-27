import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:before_go/models/app_user.dart';
import 'package:before_go/providers/auth_provider.dart';
import 'package:before_go/providers/settings_provider.dart';
import 'package:before_go/routes.dart';
import 'package:before_go/screens/settings_screen.dart';
import 'package:before_go/utils/app_theme.dart';

import 'helpers/fake_auth_service.dart';
import 'helpers/fake_settings_service.dart';

void main() {
  testWidgets('Log out signs out and opens Login with no way back', (
    tester,
  ) async {
    final auth = AuthProvider(
      FakeAuthService(
        signedIn: const AppUser(id: 'u1', email: 'ayse@example.com'),
      ),
    );
    final navigatorKey = GlobalKey<NavigatorState>();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider(
            create: (_) => SettingsProvider(FakeSettingsService())..setUser('u1'),
          ),
        ],
        child: MaterialApp(
          navigatorKey: navigatorKey,
          theme: AppTheme.light,
          home: const Scaffold(body: Text('Home screen')),
          routes: {
            AppRoutes.login: (_) => const Scaffold(body: Text('Login screen')),
          },
        ),
      ),
    );
    navigatorKey.currentState!.push(
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Signed in as ayse@example.com'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Log out'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Log out'));
    await tester.pumpAndSettle();

    expect(auth.user, isNull);
    expect(find.text('Login screen'), findsOneWidget);
    expect(navigatorKey.currentState!.canPop(), isFalse);
  });

  testWidgets('Cancel keeps the user signed in', (tester) async {
    final auth = AuthProvider(
      FakeAuthService(
        signedIn: const AppUser(id: 'u1', email: 'ayse@example.com'),
      ),
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider(
            create: (_) => SettingsProvider(FakeSettingsService())..setUser('u1'),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Log out'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(auth.user?.email, 'ayse@example.com');
  });
}
