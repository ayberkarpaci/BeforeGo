import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/widgets/primary_button.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('shows the label and calls onPressed', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(PrimaryButton(label: 'Log in', onPressed: () => taps++)),
    );

    await tester.tap(find.text('Log in'));

    expect(taps, 1);
  });

  testWidgets('loading shows a spinner and ignores taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        PrimaryButton(
          label: 'Log in',
          onPressed: () => taps++,
          isLoading: true,
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Log in'), findsNothing);
    await tester.tap(find.byType(FilledButton));
    expect(taps, 0);
  });
}
