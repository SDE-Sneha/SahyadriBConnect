import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../helpers/auth_helper.dart';
import '../helpers/test_config.dart';
import '../helpers/test_helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Real BusinessListScreen Integration Tests', () {
    setUpAll(() {
      TestConfig.validateCredentials();
    });

    tearDown(() async {
      await AuthHelper.cleanupSession();
    });

    Finder key(String value) => TestHelpers.byKey(value);

    Finder businessCard(String id) {
      return key('businessResultCard_$id');
    }

    Future<void> expectResults(
      WidgetTester tester,
      List<String> expectedIds,
    ) async {
      await tester.pump(const Duration(milliseconds: 300));

      expect(key('businessListErrorState'), findsNothing);

      expect(key('businessListLoadingIndicator'), findsNothing);

      if (expectedIds.isEmpty) {
        await TestHelpers.waitForWidget(tester, key('businessListEmptyState'));

        expect(key('businessResultsList'), findsNothing);

        expect(find.text('No businesses found'), findsOneWidget);

        return;
      }

      await TestHelpers.waitForWidget(tester, key('businessResultsList'));

      expect(key('businessListEmptyState'), findsNothing);

      final resultsList = tester.widget<ListView>(key('businessResultsList'));

      final delegate = resultsList.childrenDelegate;

      final searchText = tester
          .widget<TextField>(key('businessListSearchField'))
          .controller
          ?.text;

      final cityText = tester
          .widget<TextField>(key('businessListCityField'))
          .controller
          ?.text;

      final selectedCategories = tester
          .widgetList<ChoiceChip>(
            find.descendant(
              of: key('businessListCategories'),
              matching: find.byType(ChoiceChip),
            ),
          )
          .where((chip) => chip.selected)
          .map((chip) {
            final label = chip.label;
            return label is Text ? label.data : 'Unknown';
          })
          .toList();

      expect(
        delegate.estimatedChildCount,
        expectedIds.length,
        reason:
            'Unexpected number of business results.\n'
            'Expected IDs: $expectedIds\n'
            'Expected count: ${expectedIds.length}\n'
            'Actual count: ${delegate.estimatedChildCount}\n'
            'Search text: "$searchText"\n'
            'City text: "$cityText"\n'
            'Selected categories: $selectedCategories',
      );

      final scrollable = find.descendant(
        of: key('businessResultsList'),
        matching: find.byType(Scrollable),
      );

      expect(scrollable, findsOneWidget);

      // Reset the list before checking each expected result.
      for (final id in expectedIds) {
        final state = tester.state<ScrollableState>(scrollable);

        state.position.jumpTo(state.position.minScrollExtent);

        await tester.pump();

        await tester.scrollUntilVisible(
          businessCard(id),
          150,
          scrollable: scrollable,
          maxScrolls: 30,
        );

        expect(
          businessCard(id),
          findsOneWidget,
          reason: 'Expected business $id was not displayed.',
        );
      }

      // Verify unexpected baseline businesses are not present.
      final baselineIds = [
        ...TestConfig.approvedBusinessIds,
        ...TestConfig.pendingBusinessIds,
      ];

      for (final id in baselineIds) {
        if (!expectedIds.contains(id)) {
          expect(
            businessCard(id),
            findsNothing,
            reason: 'Unexpected business $id was displayed.',
          );
        }
      }
    }

    Future<void> enterSearch(WidgetTester tester, String value) async {
      final finder = key('businessListSearchField');

      await TestHelpers.waitForWidget(tester, finder);

      expect(finder, findsOneWidget);

      await tester.ensureVisible(finder);

      await tester.pump(const Duration(milliseconds: 300));

      // Explicitly focus the search field.
      await tester.tap(finder);

      await tester.pump(const Duration(milliseconds: 300));

      final editableFinder = find.descendant(
        of: finder,
        matching: find.byType(EditableText),
      );

      expect(editableFinder, findsOneWidget);

      final editable = tester.widget<EditableText>(editableFinder);

      expect(
        editable.focusNode.hasFocus,
        isTrue,
        reason: 'Search field did not receive focus.',
      );

      // Enter text through the EditableText widget.
      await tester.enterText(editableFinder, value);

      await tester.pump(const Duration(milliseconds: 500));

      expect(
        editable.controller.text,
        value,
        reason: 'Search text was not entered correctly.',
      );

      await TestHelpers.dismissKeyboard(tester);

      await tester.pump(const Duration(milliseconds: 300));

      expect(
        editable.controller.text,
        value,
        reason: 'Search text changed after keyboard dismissal.',
      );
    }

    Future<void> enterCity(WidgetTester tester, String value) async {
      final finder = key('businessListCityField');

      await TestHelpers.waitForWidget(tester, finder);

      expect(finder, findsOneWidget);

      await tester.ensureVisible(finder);

      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(finder);

      await tester.pump(const Duration(milliseconds: 300));

      final editableFinder = find.descendant(
        of: finder,
        matching: find.byType(EditableText),
      );

      expect(editableFinder, findsOneWidget);

      final editable = tester.widget<EditableText>(editableFinder);

      expect(
        editable.focusNode.hasFocus,
        isTrue,
        reason: 'City field did not receive focus.',
      );

      await tester.enterText(editableFinder, value);

      await tester.pump(const Duration(milliseconds: 500));

      expect(
        editable.controller.text,
        value,
        reason: 'City text was not entered correctly.',
      );

      await TestHelpers.dismissKeyboard(tester);

      await tester.pump(const Duration(milliseconds: 300));

      expect(
        editable.controller.text,
        value,
        reason: 'City text changed after keyboard dismissal.',
      );
    }

    Future<void> selectCategory(WidgetTester tester, String category) async {
      final categoryKey = category == 'All'
          ? 'businessListCategoryAll'
          : 'businessListCategory_$category';

      final categoryFinder = key(categoryKey);

      final horizontalScrollable = find.descendant(
        of: key('businessListCategories'),
        matching: find.byType(Scrollable),
      );

      expect(horizontalScrollable, findsOneWidget);

      final state = tester.state<ScrollableState>(horizontalScrollable);

      state.position.jumpTo(state.position.minScrollExtent);

      await tester.pump();

      await tester.scrollUntilVisible(
        categoryFinder,
        100,
        scrollable: horizontalScrollable,
        maxScrolls: 20,
      );

      final chip = find.descendant(
        of: categoryFinder,
        matching: find.byType(ChoiceChip),
      );

      await TestHelpers.tapWidget(tester, chip);

      expect(tester.widget<ChoiceChip>(chip).selected, isTrue);
    }

    Future<void> clearFilters(WidgetTester tester) async {
      final button = key('businessListClearFiltersButton');

      if (button.evaluate().isNotEmpty) {
        await TestHelpers.tapWidget(tester, button);
      }

      await TestHelpers.dismissKeyboard(tester);

      await tester.pump(const Duration(milliseconds: 300));

      final searchField = tester.widget<TextField>(
        key('businessListSearchField'),
      );

      final cityField = tester.widget<TextField>(key('businessListCityField'));

      expect(searchField.controller?.text, isEmpty);
      expect(cityField.controller?.text, isEmpty);

      expect(key('businessListClearFiltersButton'), findsNothing);
    }

    testWidgets('INT-BLS-001 to INT-BLS-023: '
        'Complete BusinessListScreen integration flow', (
      WidgetTester tester,
    ) async {
      // INT-BLS-001: Real Cognito login.
      await AuthHelper.launchAndLogin(tester);

      expect(key('homeScreen'), findsOneWidget);

      debugPrint('PASS: INT-BLS-001');

      // INT-BLS-002: Open Explore.
      await TestHelpers.tapByKey(tester, 'navBusinesses');

      await TestHelpers.expectScreen(tester, 'businessListScreen');

      expect(key('businessListSearchField'), findsOneWidget);

      expect(key('businessListCityField'), findsOneWidget);

      expect(key('businessListCategories'), findsOneWidget);

      debugPrint('PASS: INT-BLS-002');

      // INT-BLS-003: Wait for real backend response.
      await TestHelpers.waitForWidgetToDisappear(
        tester,
        key('businessListLoadingIndicator'),
        timeout: TestConfig.apiTimeout,
      );

      await TestHelpers.waitForWidget(
        tester,
        key('businessResultsList'),
        timeout: TestConfig.apiTimeout,
      );

      expect(key('businessListErrorState'), findsNothing);

      debugPrint('PASS: INT-BLS-003');

      // INT-BLS-004: Default All category.
      final allChip = find.descendant(
        of: key('businessListCategoryAll'),
        matching: find.byType(ChoiceChip),
      );

      expect(tester.widget<ChoiceChip>(allChip).selected, isTrue);

      await expectResults(tester, TestConfig.approvedBusinessIds);

      debugPrint('PASS: INT-BLS-004');

      // INT-BLS-005: Pending businesses excluded.
      for (final id in TestConfig.pendingBusinessIds) {
        expect(businessCard(id), findsNothing);
      }

      await enterSearch(tester, TestConfig.pendingBusinessName);

      await expectResults(tester, []);

      await clearFilters(tester);

      debugPrint('PASS: INT-BLS-005');

      // INT-BLS-006: Search by business name.
      await enterSearch(tester, TestConfig.approvedBusinessName);

      await expectResults(tester, ['B001']);

      debugPrint('PASS: INT-BLS-006');

      // INT-BLS-007: Case-insensitive search.
      await enterSearch(tester, 'SAHYADRI SWEETS');

      await expectResults(tester, ['B001']);

      debugPrint('PASS: INT-BLS-007');

      // INT-BLS-008: Search by description.
      await enterSearch(tester, 'vegetarian');

      await expectResults(tester, ['B004']);

      debugPrint('PASS: INT-BLS-008');

      // INT-BLS-009: Search by category text.
      await enterSearch(tester, 'Food');

      await expectResults(tester, ['B001', 'B004']);

      await clearFilters(tester);

      debugPrint('PASS: INT-BLS-009');

      // INT-BLS-010: Food category filter.
      await selectCategory(tester, 'Food');

      await expectResults(tester, ['B001', 'B004']);

      debugPrint('PASS: INT-BLS-010');

      // INT-BLS-011: Education category filter.
      await selectCategory(tester, 'Education');

      await expectResults(tester, ['B002']);

      await selectCategory(tester, 'Shopping');

      await expectResults(tester, []);

      await selectCategory(tester, 'All');

      debugPrint('PASS: INT-BLS-011');

      // INT-BLS-012: City filter - Surrey.
      await enterCity(tester, 'Surrey');

      await expectResults(tester, ['B001']);

      debugPrint('PASS: INT-BLS-012');

      // INT-BLS-013: City filter and partial match.
      await enterCity(tester, 'Langley');

      await expectResults(tester, ['B002']);

      await enterCity(tester, 'BURN');

      await expectResults(tester, ['B004']);

      await clearFilters(tester);

      debugPrint('PASS: INT-BLS-013');

      // INT-BLS-014: Combined category and city.
      await selectCategory(tester, 'Food');

      await enterCity(tester, 'Surrey');

      await expectResults(tester, ['B001']);

      await enterCity(tester, 'Burnaby');

      await expectResults(tester, ['B004']);

      await enterCity(tester, 'Langley');

      await expectResults(tester, []);

      await clearFilters(tester);

      debugPrint('PASS: INT-BLS-014');

      // INT-BLS-015: No matching search results.
      await enterSearch(tester, 'SBC-NONEXISTENT-BUSINESS');

      await expectResults(tester, []);

      debugPrint('PASS: INT-BLS-015');

      // INT-BLS-016: Clear search.
      await TestHelpers.tapByKey(tester, 'businessListClearSearchButton');

      await expectResults(tester, TestConfig.approvedBusinessIds);

      debugPrint('PASS: INT-BLS-016');

      // INT-BLS-017: Clear city filter.
      await enterCity(tester, 'Surrey');

      await expectResults(tester, ['B001']);

      await TestHelpers.tapByKey(tester, 'businessListClearCityButton');

      await expectResults(tester, TestConfig.approvedBusinessIds);

      debugPrint('PASS: INT-BLS-017');

      // INT-BLS-018: Clear all filters.
      await enterSearch(tester, 'Sweets');

      await enterCity(tester, 'Surrey');

      await selectCategory(tester, 'Food');

      await expectResults(tester, ['B001']);

      await clearFilters(tester);

      await expectResults(tester, TestConfig.approvedBusinessIds);

      final resetAllChip = find.descendant(
        of: key('businessListCategoryAll'),
        matching: find.byType(ChoiceChip),
      );

      await tester.ensureVisible(resetAllChip);

      expect(tester.widget<ChoiceChip>(resetAllChip).selected, isTrue);

      debugPrint('PASS: INT-BLS-018');

      // INT-BLS-019: Open correct business details.
      await enterSearch(tester, TestConfig.approvedBusinessName);

      await expectResults(tester, ['B001']);

      await TestHelpers.tapWidget(
        tester,
        businessCard(TestConfig.approvedBusinessId),
      );

      await TestHelpers.expectScreen(tester, 'businessDetailScreen');

      expect(
        tester.widget<Text>(key('businessDetailName')).data,
        TestConfig.approvedBusinessName,
      );

      expect(
        tester.widget<Text>(key('businessDetailCategory')).data,
        contains(TestConfig.approvedBusinessCategory),
      );

      expect(
        tester.widget<Text>(key('businessDetailLocation')).data,
        contains(TestConfig.approvedBusinessCity),
      );

      expect(key('businessDetailDescription'), findsOneWidget);

      debugPrint('PASS: INT-BLS-019');

      // INT-BLS-020: Return to BusinessListScreen.
      await TestHelpers.navigateBack(tester, screenKey: 'businessDetailScreen');
      await TestHelpers.expectScreen(tester, 'businessListScreen');

      await TestHelpers.waitForWidgetToDisappear(
        tester,
        find.byKey(
          const ValueKey<String>('businessDetailScreen'),
          skipOffstage: false,
        ),
      );

      // Verify existing search state is preserved.
      await expectResults(tester, ['B001']);

      debugPrint('PASS: INT-BLS-020');

      // INT-BLS-021: Return to HomeScreen.
      // INT-BLS-021: Return to HomeScreen.
      await TestHelpers.navigateBack(tester, screenKey: 'businessListScreen');
      await TestHelpers.expectScreen(tester, 'homeScreen');

      await TestHelpers.waitForWidgetToDisappear(
        tester,
        find.byKey(
          const ValueKey<String>('businessListScreen'),
          skipOffstage: false,
        ),
      );

      debugPrint('PASS: INT-BLS-021');

      // INT-BLS-022: Logout and session cleanup.
      await AuthHelper.logout(tester);

      expect(key('loginScreen'), findsOneWidget);

      expect(await AuthHelper.isSignedIn(), isFalse);

      debugPrint('PASS: INT-BLS-022');

      // INT-BLS-023: No unexpected exceptions.
      TestHelpers.expectNoExceptions(tester);

      debugPrint('PASS: INT-BLS-023');

      debugPrint(
        'BusinessListScreen integration: '
        'all 23 checkpoints passed.',
      );
    }, timeout: const Timeout(Duration(minutes: 10)));
  });
}
