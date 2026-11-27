import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sahyadri_bconnect/screens/splash/splash_screen.dart';
import 'package:sahyadri_bconnect/screens/auth/login_screen.dart';

import '../mocks/mock_auth_service.dart';

void main() {
  late MockAuthService mockAuthService;

  setUp(() {
    mockAuthService = MockAuthService();
  });

  group('SplashScreen Tests', () {
    testWidgets('Splash screen displays app name', (WidgetTester tester) async {
      when(() => mockAuthService.isSignedIn()).thenAnswer((_) async => false);

      await tester.pumpWidget(
        MaterialApp(home: SplashScreen(authService: mockAuthService)),
      );

      expect(find.text('Sahyadri BConnect'), findsOneWidget);

      expect(find.text('Connecting local businesses'), findsOneWidget);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Complete the pending splash timer.
      await tester.pump(const Duration(seconds: 2));

      await tester.pumpAndSettle();
    });

    testWidgets('Splash screen navigates to login', (
      WidgetTester tester,
    ) async {
      when(() => mockAuthService.isSignedIn()).thenAnswer((_) async => false);

      await tester.pumpWidget(
        MaterialApp(home: SplashScreen(authService: mockAuthService)),
      );

      await tester.pump(const Duration(seconds: 2));

      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);

      verify(() => mockAuthService.isSignedIn()).called(1);
    });

    testWidgets('Splash screen navigates to login on authentication error', (
      WidgetTester tester,
    ) async {
      when(() => mockAuthService.isSignedIn()).thenAnswer((_) async {
        throw Exception('Authentication unavailable');
      });

      await tester.pumpWidget(
        MaterialApp(home: SplashScreen(authService: mockAuthService)),
      );

      await tester.pump(const Duration(seconds: 2));

      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);

      verify(() => mockAuthService.isSignedIn()).called(1);
    });

    testWidgets('Splash screen waits before checking authentication', (
      WidgetTester tester,
    ) async {
      when(() => mockAuthService.isSignedIn()).thenAnswer((_) async => false);

      await tester.pumpWidget(
        MaterialApp(home: SplashScreen(authService: mockAuthService)),
      );

      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(SplashScreen), findsOneWidget);

      verifyNever(() => mockAuthService.isSignedIn());

      await tester.pump(const Duration(seconds: 1));

      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);

      verify(() => mockAuthService.isSignedIn()).called(1);
    });
  });
}
