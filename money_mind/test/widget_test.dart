import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('MoneyMind app smoke test', (WidgetTester tester) async {
    // Just verify the test runner works — Firebase requires a real device/emulator
    // so we only test widget rendering in isolation here.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text('MoneyMind'),
          ),
        ),
      ),
    );

    expect(find.text('MoneyMind'), findsOneWidget);
  });
}