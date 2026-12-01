import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sahyadri_bconnect/screens/splash/splash_screen.dart';

import '../mocks/mock_auth_service.dart';

void main() {
  late MockAuthService mockAuthService;

  // ================================================================
  // WIDGET FINDERS
  // ================================================================

  final splashScreen = find.byKey(const Key('splashScreen'));

  final loginScreen = find.byKey(const Key('loginScreen'));

  // ================================================================
  // TEST SETUP
  // ================================================================

  setUp(() {
    mockAuthService = MockAuthService();
  });

  // ================================================================
  // SPLASH SCREEN TESTS
  // ================================================================

  group('SplashScreen Tests', () {
    // --------------------------------------------------------------
    // SPL-001: Verify SplashScreen UI
    // --------------------------------------------------------------

    testWidgets('SPL-001: Splash screen displays required controls', (
      WidgetTester tester,
    ) async {
      when(() => mockAuthService.isSignedIn()).thenAnswer((_) async => false);

      await tester.pumpWidget(
        MaterialApp(home: SplashScreen(authService: mockAuthService)),
      );

      expect(splashScreen, findsOneWidget);

      expect(find.text('Sahyadri BConnect'), findsOneWidget);

      expect(find.text('Connecting local businesses'), findsOneWidget);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Complete the pending splash timer.
      await tester.pump(const Duration(seconds: 2));

      await tester.pumpAndSettle();
    });

    // --------------------------------------------------------------
    // SPL-002: Verify unauthenticated navigation
    // --------------------------------------------------------------

    testWidgets('SPL-002: Splash screen navigates to login', (
      WidgetTester tester,
    ) async {
      when(() => mockAuthService.isSignedIn()).thenAnswer((_) async => false);

      await tester.pumpWidget(
        MaterialApp(home: SplashScreen(authService: mockAuthService)),
      );

      expect(splashScreen, findsOneWidget);

      await tester.pump(const Duration(seconds: 2));

      await tester.pumpAndSettle();

      expect(loginScreen, findsOneWidget);

      expect(splashScreen, findsNothing);

      verify(() => mockAuthService.isSignedIn()).called(1);
    });

    // --------------------------------------------------------------
    // SPL-003: Verify authentication error handling
    // --------------------------------------------------------------

    testWidgets(
      'SPL-003: Splash screen navigates to login on authentication error',
      (WidgetTester tester) async {
        when(() => mockAuthService.isSignedIn()).thenAnswer((_) async {
          throw Exception('Authentication unavailable');
        });

        await tester.pumpWidget(
          MaterialApp(home: SplashScreen(authService: mockAuthService)),
        );

        expect(splashScreen, findsOneWidget);

        await tester.pump(const Duration(seconds: 2));

        await tester.pumpAndSettle();

        expect(loginScreen, findsOneWidget);

        expect(splashScreen, findsNothing);

        verify(() => mockAuthService.isSignedIn()).called(1);
      },
    );

    // --------------------------------------------------------------
    // SPL-004: Verify splash timer behavior
    // --------------------------------------------------------------

    testWidgets('SPL-004: Splash screen waits before checking authentication', (
      WidgetTester tester,
    ) async {
      when(() => mockAuthService.isSignedIn()).thenAnswer((_) async => false);

      await tester.pumpWidget(
        MaterialApp(home: SplashScreen(authService: mockAuthService)),
      );

      expect(splashScreen, findsOneWidget);

      await tester.pump(const Duration(seconds: 1));

      expect(splashScreen, findsOneWidget);

      expect(loginScreen, findsNothing);

      verifyNever(() => mockAuthService.isSignedIn());

      await tester.pump(const Duration(seconds: 1));

      await tester.pumpAndSettle();

      expect(loginScreen, findsOneWidget);

      expect(splashScreen, findsNothing);

      verify(() => mockAuthService.isSignedIn()).called(1);
    });
  });
}
