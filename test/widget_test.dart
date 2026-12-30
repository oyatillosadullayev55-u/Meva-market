import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meva_market/main.dart';
import 'package:meva_market/screens/login_screen.dart';

void main() {
  testWidgets('a fresh session opens the login form', (tester) async {
    await tester.pumpWidget(const MevaMarketApp());
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
  });
}
