import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../helpers/auth_helper.dart';
import '../helpers/test_config.dart';
import '../helpers/test_helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Real HomeScreen Integration Tests', () {
    setUpAll(() {
      TestConfig.validateCredentials();
    });

    tearDown(() async {
      await AuthHelper.cleanupSession();
    });

    testWidgets('INT-HOME-001 to INT-HOME-014: '
        'Complete HomeScreen integration flow', (WidgetTester tester) async {
      // ==========================================================
      // INT-HOME-001: Real Cognito login
      // ==========================================================

      await AuthHelper.launchAndLogin(tester);

      expect(TestHelpers.byKey('homeScreen'), findsOneWidget);

      debugPrint('PASS: INT-HOME-001');

      // ==========================================================
      // INT-HOME-002: Verify HomeHeader
      // ==========================================================

      expect(TestHelpers.byKey('homeHeader'), findsOneWidget);

      expect(TestHelpers.byKey('homeHeaderWelcomeText'), findsOneWidget);

      expect(TestHelpers.byKey('homeHeaderTitle'), findsOneWidget);

      expect(TestHelpers.byKey('homeHeaderProfileButton'), findsOneWidget);

      debugPrint('PASS: INT-HOME-002');

      // ==========================================================
      // INT-HOME-003: Verify HomeSearch
      // ==========================================================

      expect(TestHelpers.byKey('homeSearchField'), findsOneWidget);

      expect(TestHelpers.byKey('homeSearchIcon'), findsOneWidget);

      expect(TestHelpers.byKey('homeSearchFilterIcon'), findsOneWidget);

      debugPrint('PASS: INT-HOME-003');

      // ==========================================================
      // INT-HOME-004: Verify CategorySection
      // ==========================================================

      expect(TestHelpers.byKey('categorySection'), findsOneWidget);

      expect(TestHelpers.byKey('categorySectionTitle'), findsOneWidget);

      expect(TestHelpers.byKey('categorySeeAllButton'), findsOneWidget);

      expect(TestHelpers.byKey('categoryList'), findsOneWidget);

      const categoryKeys = [
        'categoryFood',
        'categoryShopping',
        'categoryServices',
        'categoryProfessional',
        'categoryEducation',
      ];

      for (final key in categoryKeys) {
        expect(TestHelpers.byKey(key), findsOneWidget);
      }

      debugPrint('PASS: INT-HOME-004');

      // ==========================================================
      // INT-HOME-005: Verify PopularBusinesses
      // ==========================================================

      expect(TestHelpers.byKey('popularBusinesses'), findsOneWidget);

      expect(TestHelpers.byKey('popularBusinessesTitle'), findsOneWidget);

      debugPrint('PASS: INT-HOME-005');

      // ==========================================================
      // INT-HOME-006: Wait for real backend response
      // ==========================================================

      await TestHelpers.waitForWidgetToDisappear(
        tester,
        TestHelpers.byKey('popularBusinessesLoadingIndicator'),
        timeout: TestConfig.apiTimeout,
      );

      expect(
        TestHelpers.byKey('popularBusinessesErrorState'),
        findsNothing,
        reason: 'Real backend request must succeed.',
      );

      expect(
        TestHelpers.byKey('popularBusinessesEmptyState'),
        findsNothing,
        reason: 'Baseline businesses must be available.',
      );

      await TestHelpers.waitForWidget(
        tester,
        TestHelpers.byKey('businessCard_${TestConfig.approvedBusinessId}'),
        timeout: TestConfig.apiTimeout,
      );

      debugPrint('PASS: INT-HOME-006');

      // ==========================================================
      // INT-HOME-007: Verify approved businesses
      // ==========================================================

      final popularBusinesses = TestHelpers.byKey('popularBusinesses');

      for (final id in TestConfig.approvedBusinessIds) {
        final card = find.descendant(
          of: popularBusinesses,
          matching: TestHelpers.byKey('businessCard_$id'),
        );

        expect(
          card,
          findsOneWidget,
          reason: 'Approved business $id must be displayed.',
        );
      }

      final displayedCards = find.descendant(
        of: popularBusinesses,
        matching: TestHelpers.byKey('businessCardContainer'),
      );

      expect(
        displayedCards,
        findsNWidgets(TestConfig.approvedBusinessIds.length),
        reason: 'Expected three approved baseline businesses.',
      );

      debugPrint('PASS: INT-HOME-007');

      // ==========================================================
      // INT-HOME-008: Verify pending businesses are excluded
      // ==========================================================

      for (final id in TestConfig.pendingBusinessIds) {
        expect(
          TestHelpers.byKey('businessCard_$id'),
          findsNothing,
          reason: 'Pending business $id must not be displayed.',
        );
      }

      debugPrint('PASS: INT-HOME-008');

      // ==========================================================
      // INT-HOME-009: Verify AI search card is accessible
      // ==========================================================

      final homeScrollView = TestHelpers.byKey('homeScrollView');

      final verticalScrollable = find.descendant(
        of: homeScrollView,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              (widget.axisDirection == AxisDirection.down ||
                  widget.axisDirection == AxisDirection.up),
        ),
      );

      expect(verticalScrollable, findsOneWidget);

      await TestHelpers.scrollToWidget(
        tester,
        TestHelpers.byKey('aiSearchCard'),
        scrollable: verticalScrollable,
      );

      expect(TestHelpers.byKey('aiSearchTitle'), findsOneWidget);

      expect(TestHelpers.byKey('aiSearchDescription'), findsOneWidget);

      await tester.ensureVisible(TestHelpers.byKey('aiSearchButton'));

      await tester.pump(const Duration(milliseconds: 300));

      expect(TestHelpers.byKey('aiSearchButton').hitTestable(), findsOneWidget);

      debugPrint('PASS: INT-HOME-009');

      // ==========================================================
      // INT-HOME-010: Verify bottom navigation
      // ==========================================================

      expect(TestHelpers.byKey('homeBottomNavigation'), findsOneWidget);

      const navigationKeys = [
        'navHome',
        'navBusinesses',
        'navAddBusiness',
        'navProfile',
      ];

      for (final key in navigationKeys) {
        expect(TestHelpers.byKey(key).hitTestable(), findsOneWidget);
      }

      debugPrint('PASS: INT-HOME-010');

      // ==========================================================
      // INT-HOME-011: Open correct business details
      // ==========================================================

      final approvedBusinessCard = TestHelpers.byKey(
        'businessCard_${TestConfig.approvedBusinessId}',
      );

      expect(approvedBusinessCard, findsOneWidget);

      final businessCardTile = find.descendant(
        of: approvedBusinessCard,
        matching: TestHelpers.byKey('businessCardTile'),
      );

      await TestHelpers.tapWidget(tester, businessCardTile);

      await TestHelpers.expectScreen(tester, 'businessDetailScreen');

      final detailName = tester.widget<Text>(
        TestHelpers.byKey('businessDetailName'),
      );

      expect(detailName.data, TestConfig.approvedBusinessName);

      final detailCategory = tester.widget<Text>(
        TestHelpers.byKey('businessDetailCategory'),
      );

      expect(
        detailCategory.data,
        contains(TestConfig.approvedBusinessCategory),
      );

      final detailLocation = tester.widget<Text>(
        TestHelpers.byKey('businessDetailLocation'),
      );

      expect(detailLocation.data, contains(TestConfig.approvedBusinessCity));

      expect(TestHelpers.byKey('businessDetailDescription'), findsOneWidget);

      debugPrint('PASS: INT-HOME-011');

      // ==========================================================
      // INT-HOME-012: Return to HomeScreen
      // ==========================================================

      await TestHelpers.navigateBack(tester);

      await TestHelpers.expectScreen(tester, 'homeScreen');

      await TestHelpers.waitForWidgetToDisappear(
        tester,
        find.byKey(
          const ValueKey<String>('businessDetailScreen'),
          skipOffstage: false,
        ),
      );

      expect(TestHelpers.byKey('homeBottomNavigation'), findsOneWidget);

      expect(
        TestHelpers.byKey('businessCard_${TestConfig.approvedBusinessId}'),
        findsOneWidget,
      );

      debugPrint('PASS: INT-HOME-012');

      // ==========================================================
      // INT-HOME-013: Logout
      // ==========================================================

      await AuthHelper.logout(tester);

      await TestHelpers.waitForWidgetToDisappear(
        tester,
        find.byKey(const ValueKey<String>('homeScreen'), skipOffstage: false),
      );

      expect(TestHelpers.byKey('loginScreen'), findsOneWidget);

      expect(await AuthHelper.isSignedIn(), isFalse);

      debugPrint('PASS: INT-HOME-013');

      // ==========================================================
      // INT-HOME-014: Verify framework exceptions
      // ==========================================================

      TestHelpers.expectNoExceptions(tester);

      debugPrint('PASS: INT-HOME-014');

      debugPrint(
        'HomeScreen integration: '
        'all 14 checkpoints passed.',
      );
    }, timeout: const Timeout(Duration(minutes: 5)));
  });
}
