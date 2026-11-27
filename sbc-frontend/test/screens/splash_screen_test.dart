import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sahyadri_bconnect/screens/splash/splash_screen.dart';
import 'package:sahyadri_bconnect/screens/auth/login_screen.dart';

void main() {
  testWidgets(
    'Splash screen displays app name',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SplashScreen(),
        ),
      );

      expect(
        find.text('Sahyadri BConnect'),
        findsOneWidget,
      );

      expect(
        find.text('Connecting local businesses'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Splash screen navigates to login',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SplashScreen(),
        ),
      );

      await tester.pump(
        const Duration(seconds: 2),
      );

      await tester.pumpAndSettle();

      expect(
        find.byType(LoginScreen),
        findsOneWidget,
      );
    },
  );
}