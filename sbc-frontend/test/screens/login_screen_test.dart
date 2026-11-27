import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sahyadri_bconnect/screens/auth/login_screen.dart';

void main() {
  testWidgets(
    'Login screen displays required controls',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoginScreen(),
        ),
      );

      expect(find.byKey(const Key('emailField')), findsOneWidget);
      expect(find.byKey(const Key('passwordField')), findsOneWidget);
      expect(find.byKey(const Key('loginButton')), findsOneWidget);

      expect(find.text('Welcome back!'), findsOneWidget);
      expect(find.text('Login'), findsOneWidget);
    },
  );

  testWidgets(
    'Login validates empty fields',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoginScreen(),
        ),
      );

      await tester.tap(
        find.byKey(const Key('loginButton')),
      );

      await tester.pump();

      expect(
        find.text('Please enter your email'),
        findsOneWidget,
      );

      expect(
        find.text('Please enter your password'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Login validates invalid email',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoginScreen(),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('emailField')),
        'invalid-email',
      );

      await tester.enterText(
        find.byKey(const Key('passwordField')),
        'password123',
      );

      await tester.tap(
        find.byKey(const Key('loginButton')),
      );

      await tester.pump();

      expect(
        find.text('Please enter a valid email'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Login accepts valid credentials format',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoginScreen(),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('emailField')),
        'test@example.com',
      );

      await tester.enterText(
        find.byKey(const Key('passwordField')),
        'password123',
      );

      await tester.tap(
        find.byKey(const Key('loginButton')),
      );

      await tester.pump();

      expect(
        find.text('Login validation successful'),
        findsOneWidget,
      );
    },
  );
}