import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luna_care/screens/auth_screen.dart';

void main() {
  testWidgets('LUNA CARE authentication opens first', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AuthScreen()));
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('LUNA CARE'), findsWidgets);
  });
}
