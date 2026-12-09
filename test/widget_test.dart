import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/main.dart';

import 'helpers/fake_auth_service.dart';
import 'helpers/fake_checklist_service.dart';

BeforeGoApp _app([FakeAuthService? auth]) => BeforeGoApp(
  authService: auth ?? FakeAuthService(),
  checklistService: FakeChecklistService(),
);

void main() {
  testWidgets('App starts on the welcome screen', (WidgetTester tester) async {
    await tester.pumpWidget(_app());

    expect(find.text('BeforeGo'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
  });

  testWidgets('Log in opens the tabs with the bottom bar', (
    WidgetTester tester,
  ) async {
    final auth = FakeAuthService()..addAccount('ayse@example.com', 'secret1');
    await tester.pumpWidget(_app(auth));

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
}
