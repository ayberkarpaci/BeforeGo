import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:before_go/providers/auth_provider.dart';
import 'package:before_go/routes.dart';
import 'package:before_go/screens/login_screen.dart';
import 'package:before_go/screens/sign_up_screen.dart';
import 'package:before_go/utils/app_theme.dart';

import 'helpers/fake_auth_service.dart';

Widget _wrap(Widget screen, {FakeAuthService? auth}) {
  return ChangeNotifierProvider(
    create: (_) => AuthProvider(auth ?? FakeAuthService()),
    child: MaterialApp(
      theme: AppTheme.light,
      home: screen,
      routes: {AppRoutes.home: (_) => const Text('Home screen')},
    ),
  );
}

Future<void> _fillLogin(
  WidgetTester tester,
  String email,
  String password,
) async {
  await tester.enterText(find.byType(TextFormField).at(0), email);
  await tester.enterText(find.byType(TextFormField).at(1), password);
  await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
  await tester.pumpAndSettle();
}

void main() {
  group('LoginScreen', () {
    testWidgets('shows errors under empty fields', (tester) async {
      await tester.pumpWidget(_wrap(const LoginScreen()));

      await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
      await tester.pump();

      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
    });

    testWidgets('pressing done on the keyboard validates the form', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const LoginScreen()));

      await tester.tap(find.byType(TextFormField).at(1));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
    });

    testWidgets('rejects an email without a domain', (tester) async {
      await tester.pumpWidget(_wrap(const LoginScreen()));

      await tester.enterText(find.byType(TextFormField).at(0), 'ayse@');
      await tester.enterText(find.byType(TextFormField).at(1), 'secret1');
      await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
      await tester.pump();

      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(find.text('Please enter your password'), findsNothing);
    });
  });

  group('LoginScreen with Firebase Authentication', () {
    testWidgets('wrong password shows a clear message and stays', (
      tester,
    ) async {
      final auth = FakeAuthService()..addAccount('ayse@example.com', 'secret1');
      await tester.pumpWidget(_wrap(const LoginScreen(), auth: auth));

      await _fillLogin(tester, 'ayse@example.com', 'wrong-one');

      expect(find.text('Email or password is incorrect'), findsOneWidget);
      expect(find.text('Home screen'), findsNothing);
    });

    testWidgets('without a connection says so and can try again', (
      tester,
    ) async {
      final auth = FakeAuthService()
        ..addAccount('ayse@example.com', 'secret1')
        ..offline = true;
      await tester.pumpWidget(_wrap(const LoginScreen(), auth: auth));

      await _fillLogin(tester, 'ayse@example.com', 'secret1');

      expect(
        find.text('No internet connection. Check your network and try again'),
        findsOneWidget,
      );
      expect(find.text('Home screen'), findsNothing);

      // The button is usable again, and works once the connection is back.
      auth.offline = false;
      await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
      await tester.pumpAndSettle();
      expect(find.text('Home screen'), findsOneWidget);
    });

    testWidgets('right password opens Home', (tester) async {
      final auth = FakeAuthService()..addAccount('ayse@example.com', 'secret1');
      await tester.pumpWidget(_wrap(const LoginScreen(), auth: auth));

      await _fillLogin(tester, 'ayse@example.com', 'secret1');

      expect(find.text('Home screen'), findsOneWidget);
    });
  });

  group('SignUpScreen', () {
    testWidgets('shows errors under empty fields', (tester) async {
      await tester.pumpWidget(_wrap(const SignUpScreen()));

      await tester.ensureVisible(
        find.widgetWithText(FilledButton, 'Create account'),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await tester.pump();

      expect(find.text('Please enter your name'), findsOneWidget);
      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(find.text('Use at least 6 characters'), findsOneWidget);
    });

    testWidgets('requires both passwords to match', (tester) async {
      await tester.pumpWidget(_wrap(const SignUpScreen()));

      await tester.enterText(find.byType(TextFormField).at(0), 'Ayse Kaya');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'ayse@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(2), 'secret1');
      await tester.enterText(find.byType(TextFormField).at(3), 'secret2');
      await tester.ensureVisible(
        find.widgetWithText(FilledButton, 'Create account'),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await tester.pump();

      expect(find.text('Passwords do not match'), findsOneWidget);
    });
  });

  group('SignUpScreen with Firebase Authentication', () {
    Future<void> fillSignUp(WidgetTester tester, String email) async {
      await tester.enterText(find.byType(TextFormField).at(0), 'Ayse Kaya');
      await tester.enterText(find.byType(TextFormField).at(1), email);
      await tester.enterText(find.byType(TextFormField).at(2), 'secret1');
      await tester.enterText(find.byType(TextFormField).at(3), 'secret1');
      final button = find.widgetWithText(FilledButton, 'Create account');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    testWidgets('a used email shows a clear message', (tester) async {
      final auth = FakeAuthService()..addAccount('ayse@example.com', 'secret1');
      await tester.pumpWidget(_wrap(const SignUpScreen(), auth: auth));

      await fillSignUp(tester, 'ayse@example.com');

      expect(
        find.text('An account with this email already exists'),
        findsOneWidget,
      );
      expect(find.text('Home screen'), findsNothing);
    });

    testWidgets('without a connection says so and stays', (tester) async {
      final auth = FakeAuthService()..offline = true;
      await tester.pumpWidget(_wrap(const SignUpScreen(), auth: auth));

      await fillSignUp(tester, 'new@example.com');

      expect(
        find.text('No internet connection. Check your network and try again'),
        findsOneWidget,
      );
      expect(find.text('Home screen'), findsNothing);
    });

    testWidgets('a new account opens Home', (tester) async {
      await tester.pumpWidget(_wrap(const SignUpScreen()));

      await fillSignUp(tester, 'new@example.com');

      expect(find.text('Home screen'), findsOneWidget);
    });
  });
}
