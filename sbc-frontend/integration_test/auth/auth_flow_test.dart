import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../helpers/auth_helper.dart';
import '../helpers/test_config.dart';
import '../helpers/test_helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Real Cognito Authentication Integration Tests', () {
    setUpAll(() {
      TestConfig.validateCredentials();
    });

    tearDown(() async {
      await AuthHelper.cleanupSession();
    });

    testWidgets('INT-AUTH-001 to INT-AUTH-009: '
        'Complete authentication lifecycle', (WidgetTester tester) async {
      // ==========================================================
      // INT-AUTH-001: Launch application
      // ==========================================================

      await AuthHelper.prepareLoginScreen(tester);

      // ==========================================================
      // INT-AUTH-002: Verify Amplify configuration
      // ==========================================================

      expect(
        Amplify.isConfigured,
        isTrue,
        reason: 'Amplify must be configured.',
      );

      // ==========================================================
      // INT-AUTH-003: Verify unauthenticated navigation
      // ==========================================================

      expect(TestHelpers.byKey('loginScreen'), findsOneWidget);

      expect(await AuthHelper.isSignedIn(), isFalse);

      expect(TestHelpers.byKey('emailField'), findsOneWidget);

      expect(TestHelpers.byKey('passwordField'), findsOneWidget);

      expect(TestHelpers.byKey('loginButton'), findsOneWidget);

      // ==========================================================
      // INT-AUTH-004: Real Cognito login
      // ==========================================================

      await AuthHelper.login(tester);

      expect(TestHelpers.byKey('homeScreen'), findsOneWidget);

      expect(TestHelpers.byKey('loginScreen'), findsNothing);

      // ==========================================================
      // INT-AUTH-005: Verify authenticated session
      // ==========================================================

      expect(await AuthHelper.isSignedIn(), isTrue);

      // ==========================================================
      // INT-AUTH-006: Verify profile menu
      // ==========================================================

      await TestHelpers.tapByKey(tester, 'navProfile');

      await TestHelpers.waitForWidget(tester, TestHelpers.byKey('profileMenu'));

      expect(TestHelpers.byKey('profileMenuTitle'), findsOneWidget);

      expect(TestHelpers.byKey('profileMenuItem'), findsOneWidget);

      expect(TestHelpers.byKey('logoutButton'), findsOneWidget);

      // ==========================================================
      // INT-AUTH-007: Perform logout
      // ==========================================================

      await TestHelpers.tapByKey(tester, 'logoutButton');
      await TestHelpers.expectScreen(
        tester,
        'loginScreen',
        timeout: TestConfig.authenticationTimeout,
      );

      await TestHelpers.waitForWidgetToDisappear(
        tester,
        TestHelpers.byKey('homeScreen'),
      );

      expect(TestHelpers.byKey('homeScreen'), findsNothing);

      // ==========================================================
      // INT-AUTH-008: Verify session cleared
      // ==========================================================

      expect(
        await AuthHelper.isSignedIn(),
        isFalse,
        reason: 'Cognito session must be cleared after logout.',
      );

      // ==========================================================
      // INT-AUTH-009: Verify framework exceptions
      // ==========================================================

      TestHelpers.expectNoExceptions(tester);
    }, timeout: const Timeout(Duration(minutes: 5)));
  });
}
