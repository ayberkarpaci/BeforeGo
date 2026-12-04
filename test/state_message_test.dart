import 'package:before_go/widgets/state_message.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('empty state shows the message and no button by default',
      (tester) async {
    await tester.pumpWidget(_wrap(const StateMessage.empty('No checklists yet')));

    expect(find.text('No checklists yet'), findsOneWidget);
    expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNothing);
  });

  testWidgets('empty state shows details and calls its action',
      (tester) async {
    var tapped = false;
    await tester.pumpWidget(_wrap(StateMessage.empty(
      'No checklists yet',
      details: 'Tap + to create your first one.',
      actionLabel: 'Create checklist',
      onAction: () => tapped = true,
    )));

    expect(find.text('Tap + to create your first one.'), findsOneWidget);
    await tester.tap(find.text('Create checklist'));
    expect(tapped, isTrue);
  });

  testWidgets('error state calls onRetry from the Try again button',
      (tester) async {
    var retries = 0;
    await tester.pumpWidget(_wrap(StateMessage.error(
      'Could not load your checklists.',
      onRetry: () => retries++,
    )));

    expect(find.text('Could not load your checklists.'), findsOneWidget);
    expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
    await tester.tap(find.text('Try again'));
    expect(retries, 1);
  });

  testWidgets('error state without onRetry has no button', (tester) async {
    await tester.pumpWidget(_wrap(const StateMessage.error('Offline')));

    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('long text does not overflow on a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(StateMessage.error(
      'Something went wrong while loading. ' * 6,
      details: 'Check your connection and try again. ' * 8,
      onRetry: () {},
    )));

    expect(tester.takeException(), isNull);
  });
}
