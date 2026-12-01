import 'dart:async';

import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sahyadri_bconnect/screens/auth/login_screen.dart';

import '../mocks/mock_auth_service.dart';

void main() {
  // late MockAuthService mockAuthService;
  late MockAuthService mockAuthService;

  // ================================================================
  // WIDGET FINDERS
  // ================================================================
  final loginScreen = find.byKey(const Key('loginScreen'));
  final emailField = find.byKey(const Key('emailField'));

  final passwordField = find.byKey(const Key('passwordField'));

  final loginButton = find.byKey(const Key('loginButton'));

  final loadingIndicator = find.byKey(const Key('loginLoadingIndicator'));

  final passwordVisibilityButton = find.byKey(
    const Key('passwordVisibilityButton'),
  );

  final forgotPasswordButton = find.byKey(const Key('forgotPasswordButton'));

  final createAccountButton = find.byKey(const Key('createAccountButton'));

  // ================================================================
  // TEST SETUP
  // ================================================================

  setUp(() {
    mockAuthService = MockAuthService();
  });

  // ================================================================
  // REUSABLE TEST HELPERS
  // ================================================================

  Future<void> pumpLogin(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      MaterialApp(home: LoginScreen(authService: mockAuthService)),
    );
  }

  Future<void> enterCredentials(
    WidgetTester tester, {
    String email = 'test@example.com',
    String password = 'password123',
  }) async {
    await tester.ensureVisible(emailField);

    await tester.enterText(emailField, email);

    await tester.ensureVisible(passwordField);

    await tester.enterText(passwordField, password);
  }

  Future<void> tapLogin(WidgetTester tester) async {
    await tester.ensureVisible(loginButton);
    await tester.tap(loginButton);
    await tester.pump();
  }

  void mockSignInResult(bool result) {
    when(
      () => mockAuthService.signIn(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => result);
  }

  // ================================================================
  // LOGIN SCREEN TESTS
  // ================================================================

  group('LoginScreen Tests', () {
    // ==============================================================
    // LGN-001: DISPLAY REQUIRED CONTROLS
    // ==============================================================

    testWidgets('LGN-001: Login screen displays required controls', (
      tester,
    ) async {
      await pumpLogin(tester);
      expect(loginScreen, findsOneWidget);
      expect(emailField, findsOneWidget);
      expect(passwordField, findsOneWidget);
      expect(loginButton, findsOneWidget);

      expect(passwordVisibilityButton, findsOneWidget);

      expect(forgotPasswordButton, findsOneWidget);

      expect(createAccountButton, findsOneWidget);

      expect(find.text('Sahyadri BConnect'), findsOneWidget);

      expect(find.text('Welcome'), findsOneWidget);

      expect(find.text('LOGIN'), findsOneWidget);

      expect(find.text('Forgot Password?'), findsOneWidget);

      expect(find.text('CREATE ACCOUNT'), findsOneWidget);

      verifyZeroInteractions(mockAuthService);
    });

    // ==============================================================
    // LGN-002: EMPTY EMAIL AND PASSWORD
    // ==============================================================

    testWidgets('LGN-002: Login validates empty fields', (tester) async {
      await pumpLogin(tester);

      await tapLogin(tester);
      await tester.pumpAndSettle();

      expect(find.text('Please enter your email'), findsOneWidget);

      expect(find.text('Please enter your password'), findsOneWidget);

      verifyZeroInteractions(mockAuthService);
    });

    // ==============================================================
    // LGN-003: INVALID EMAIL
    // ==============================================================

    testWidgets('LGN-003: Login validates invalid email', (tester) async {
      await pumpLogin(tester);

      await enterCredentials(tester, email: 'invalid-email');

      await tapLogin(tester);
      await tester.pumpAndSettle();

      expect(find.text('Please enter a valid email'), findsOneWidget);

      verifyZeroInteractions(mockAuthService);
    });

    // ==============================================================
    // LGN-004: EMPTY PASSWORD
    // ==============================================================

    testWidgets('LGN-004: Login validates empty password', (tester) async {
      await pumpLogin(tester);

      await enterCredentials(tester, password: '');

      await tapLogin(tester);
      await tester.pumpAndSettle();

      expect(find.text('Please enter your password'), findsOneWidget);

      expect(find.text('Please enter a valid email'), findsNothing);

      verifyZeroInteractions(mockAuthService);
    });

    // ==============================================================
    // LGN-005: VALID CREDENTIALS FORMAT
    // ==============================================================

    testWidgets('LGN-005: Login accepts valid credentials format', (
      tester,
    ) async {
      mockSignInResult(false);

      await pumpLogin(tester);
      await enterCredentials(tester);

      await tapLogin(tester);
      await tester.pumpAndSettle();

      expect(find.text('Please enter your email'), findsNothing);

      expect(find.text('Please enter a valid email'), findsNothing);

      expect(find.text('Please enter your password'), findsNothing);

      verify(
        () => mockAuthService.signIn(
          email: 'test@example.com',
          password: 'password123',
        ),
      ).called(1);
    });

    // ==============================================================
    // LGN-006: PASSWORD VISIBILITY
    // ==============================================================

    testWidgets('LGN-006: Login toggles password visibility', (tester) async {
      await pumpLogin(tester);

      final editablePassword = find.descendant(
        of: passwordField,
        matching: find.byType(EditableText),
      );

      expect(tester.widget<EditableText>(editablePassword).obscureText, isTrue);

      await tester.ensureVisible(passwordVisibilityButton);

      await tester.tap(passwordVisibilityButton);

      await tester.pump();

      expect(
        tester.widget<EditableText>(editablePassword).obscureText,
        isFalse,
      );

      await tester.tap(passwordVisibilityButton);

      await tester.pump();

      expect(tester.widget<EditableText>(editablePassword).obscureText, isTrue);

      verifyZeroInteractions(mockAuthService);
    });

    // ==============================================================
    // LGN-007: UNEXPECTED AUTHENTICATION ERROR
    // ==============================================================

    testWidgets('LGN-007: Login handles unexpected authentication error', (
      tester,
    ) async {
      when(
        () => mockAuthService.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async {
        throw Exception('Authentication unavailable');
      });

      await pumpLogin(tester);
      await enterCredentials(tester);

      await tapLogin(tester);
      await tester.pumpAndSettle();

      expect(find.text('Unable to sign in. Please try again.'), findsOneWidget);

      expect(loadingIndicator, findsNothing);

      expect(tester.widget<ElevatedButton>(loginButton).onPressed, isNotNull);
    });

    // ==============================================================
    // LGN-008: LOADING AND DUPLICATE REQUEST PREVENTION
    // ==============================================================

    testWidgets(
      'LGN-008: Login displays loading and prevents duplicate submission',
      (tester) async {
        final completer = Completer<bool>();

        when(
          () => mockAuthService.signIn(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        ).thenAnswer((_) => completer.future);

        await pumpLogin(tester);
        await enterCredentials(tester);

        await tapLogin(tester);

        expect(loadingIndicator, findsOneWidget);

        expect(tester.widget<ElevatedButton>(loginButton).onPressed, isNull);

        expect(tester.widget<TextFormField>(emailField).enabled, isFalse);

        expect(tester.widget<TextFormField>(passwordField).enabled, isFalse);

        // Attempt another submission while loading.
        await tester.tap(loginButton, warnIfMissed: false);

        await tester.pump();

        // Complete the simulated authentication request.
        completer.complete(false);

        await tester.pumpAndSettle();

        verify(
          () => mockAuthService.signIn(
            email: 'test@example.com',
            password: 'password123',
          ),
        ).called(1);

        expect(loadingIndicator, findsNothing);

        expect(tester.widget<ElevatedButton>(loginButton).onPressed, isNotNull);

        expect(tester.widget<TextFormField>(emailField).enabled, isTrue);
      },
    );

    // ==============================================================
    // LGN-009: ADDITIONAL AUTHENTICATION REQUIRED
    // ==============================================================

    testWidgets('LGN-009: Login handles incomplete authentication', (
      tester,
    ) async {
      mockSignInResult(false);

      await pumpLogin(tester);
      await enterCredentials(tester);

      await tapLogin(tester);
      await tester.pumpAndSettle();

      expect(
        find.text('Additional authentication is required.'),
        findsOneWidget,
      );

      expect(find.byType(LoginScreen), findsOneWidget);

      expect(loadingIndicator, findsNothing);

      verify(
        () => mockAuthService.signIn(
          email: 'test@example.com',
          password: 'password123',
        ),
      ).called(1);
    });

    // ==============================================================
    // LGN-010: EMAIL WHITESPACE TRIMMING
    // ==============================================================

    testWidgets('LGN-010: Login trims email whitespace', (tester) async {
      mockSignInResult(false);

      await pumpLogin(tester);

      await enterCredentials(
        tester,
        email: '  test@example.com  ',
        password: ' password123 ',
      );

      await tapLogin(tester);
      await tester.pumpAndSettle();

      // Email should be trimmed.
      // Password must remain unchanged.
      verify(
        () => mockAuthService.signIn(
          email: 'test@example.com',
          password: ' password123 ',
        ),
      ).called(1);
    });

    // ==============================================================
    // LGN-011: INCORRECT CREDENTIALS
    // ==============================================================
    testWidgets('LGN-011: Login displays Cognito authentication error', (
      tester,
    ) async {
      when(
        () => mockAuthService.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async {
        throw const AuthNotAuthorizedException(
          'Incorrect username or password.',
        );
      });

      await pumpLogin(tester);
      await enterCredentials(tester);

      await tapLogin(tester);
      await tester.pumpAndSettle();

      expect(find.text('Incorrect username or password.'), findsOneWidget);

      expect(find.byType(LoginScreen), findsOneWidget);

      expect(loadingIndicator, findsNothing);

      expect(tester.widget<ElevatedButton>(loginButton).onPressed, isNotNull);

      verify(
        () => mockAuthService.signIn(
          email: 'test@example.com',
          password: 'password123',
        ),
      ).called(1);
    });
    // ==============================================================
    // LGN-012: WIDGET DISPOSAL DURING AUTHENTICATION
    // ==============================================================

    testWidgets('LGN-012: Login handles disposal during authentication', (
      tester,
    ) async {
      final completer = Completer<bool>();

      when(
        () => mockAuthService.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) => completer.future);

      await pumpLogin(tester);
      await enterCredentials(tester);

      await tapLogin(tester);

      expect(loadingIndicator, findsOneWidget);

      // Remove LoginScreen while authentication is pending.
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: Text('Replacement Screen'))),
      );

      // Authentication completes after LoginScreen is disposed.
      completer.complete(true);

      await tester.pumpAndSettle();

      expect(find.text('Replacement Screen'), findsOneWidget);

      expect(tester.takeException(), isNull);

      verify(
        () => mockAuthService.signIn(
          email: 'test@example.com',
          password: 'password123',
        ),
      ).called(1);
    });
  });
}
