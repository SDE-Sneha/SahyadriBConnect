import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sahyadri_bconnect/main.dart' as app;

import 'test_config.dart';
import 'test_helpers.dart';

class AuthHelper {
  AuthHelper._();

  // ================================================================
  // LAUNCH APPLICATION
  // ================================================================

  static Future<void> launchApp(WidgetTester tester) async {
    await app.main();

    await tester.pump();

    expect(
      Amplify.isConfigured,
      isTrue,
      reason: 'Amplify configuration failed.',
    );
  }

  // ================================================================
  // CHECK AUTHENTICATION SESSION
  // ================================================================

  static Future<bool> isSignedIn() async {
    final session = await Amplify.Auth.fetchAuthSession().timeout(
      TestConfig.authenticationTimeout,
    );

    return session.isSignedIn;
  }

  // ================================================================
  // PREPARE CLEAN AUTHENTICATION STATE
  // ================================================================

  static Future<void> prepareLoginScreen(WidgetTester tester) async {
    await launchApp(tester);

    if (await isSignedIn()) {
      await TestHelpers.expectScreen(
        tester,
        'homeScreen',
        timeout: TestConfig.authenticationTimeout,
      );

      await logout(tester);
    }

    await TestHelpers.expectScreen(
      tester,
      'loginScreen',
      timeout: TestConfig.authenticationTimeout,
    );
  }

  // ================================================================
  // LOGIN WITH REAL COGNITO CREDENTIALS
  // ================================================================

  static Future<void> login(
    WidgetTester tester, {
    String email = TestConfig.email,
    String password = TestConfig.password,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) {
      throw StateError('Test authentication credentials are missing.');
    }

    await TestHelpers.expectScreen(tester, 'loginScreen');

    await TestHelpers.enterTextByKey(tester, 'emailField', email);

    await TestHelpers.enterTextByKey(tester, 'passwordField', password);

    await TestHelpers.dismissKeyboard(tester);

    await TestHelpers.tapByKey(tester, 'loginButton');

    await TestHelpers.expectScreen(
      tester,
      'homeScreen',
      timeout: TestConfig.authenticationTimeout,
    );

    // Wait until the previous screen is no longer visible
    // to the default widget finder.
    await TestHelpers.waitForWidgetToDisappear(
      tester,
      TestHelpers.byKey('loginScreen'),
    );

    expect(TestHelpers.byKey('loginScreen'), findsNothing);

    expect(
      await isSignedIn(),
      isTrue,
      reason: 'Cognito session was not authenticated.',
    );

    TestHelpers.expectNoExceptions(tester);
  }

  // ================================================================
  // LAUNCH AND LOGIN
  // ================================================================

  static Future<void> launchAndLogin(WidgetTester tester) async {
    TestConfig.validateCredentials();

    await prepareLoginScreen(tester);

    await login(tester);
  }

  // ================================================================
  // LOGOUT THROUGH HOME SCREEN
  // ================================================================

  static Future<void> logout(WidgetTester tester) async {
    await TestHelpers.expectScreen(tester, 'homeScreen');

    await TestHelpers.tapByKey(tester, 'navProfile');

    await TestHelpers.waitForWidget(tester, TestHelpers.byKey('profileMenu'));

    await TestHelpers.tapByKey(tester, 'logoutButton');

    await TestHelpers.expectScreen(
      tester,
      'loginScreen',
      timeout: TestConfig.authenticationTimeout,
    );

    // Wait for HomeScreen navigation to complete.
    await TestHelpers.waitForWidgetToDisappear(
      tester,
      TestHelpers.byKey('homeScreen'),
    );

    expect(TestHelpers.byKey('homeScreen'), findsNothing);

    expect(
      await isSignedIn(),
      isFalse,
      reason: 'Cognito session remains authenticated.',
    );

    TestHelpers.expectNoExceptions(tester);
  }

  // ================================================================
  // AUTHENTICATION CLEANUP
  // ================================================================

  static Future<void> cleanupSession() async {
    if (!Amplify.isConfigured) {
      return;
    }

    if (await isSignedIn()) {
      await Amplify.Auth.signOut().timeout(TestConfig.authenticationTimeout);

      expect(
        await isSignedIn(),
        isFalse,
        reason: 'Unable to clean up test session.',
      );
    }
  }
}
