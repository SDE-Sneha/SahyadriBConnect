import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sahyadri_bconnect/screens/home/widgets/category_section.dart';
import 'package:sahyadri_bconnect/screens/home/widgets/category_item.dart';

void main() {
  // ================================================================
  // WIDGET FINDERS
  // ================================================================

  final categorySection = find.byKey(const Key('categorySection'));

  final categorySectionTitle = find.byKey(const Key('categorySectionTitle'));

  final seeAllButton = find.byKey(const Key('categorySeeAllButton'));

  final categoryList = find.byKey(const Key('categoryList'));

  const categoryKeys = {
    'Food': Key('categoryFood'),
    'Shopping': Key('categoryShopping'),
    'Services': Key('categoryServices'),
    'Professional': Key('categoryProfessional'),
    'Education': Key('categoryEducation'),
  };

  const categoryIcons = {
    'Food': Icons.restaurant_outlined,
    'Shopping': Icons.shopping_bag_outlined,
    'Services': Icons.home_repair_service_outlined,
    'Professional': Icons.business_center_outlined,
    'Education': Icons.school_outlined,
  };

  // ================================================================
  // TEST HELPERS
  // ================================================================

  Future<void> pumpCategorySection(
    WidgetTester tester, {
    VoidCallback? onSeeAll,
    Size screenSize = const Size(800, 600),
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = screenSize;

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: CategorySection(onSeeAll: onSeeAll ?? () {}),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  // ================================================================
  // CATEGORY SECTION TESTS
  // ================================================================

  group('CategorySection Tests', () {
    // CAT-001: Section rendering

    testWidgets('CAT-001: CategorySection renders successfully', (
      tester,
    ) async {
      await pumpCategorySection(tester);

      expect(categorySection, findsOneWidget);
    });

    // CAT-002: Section title

    testWidgets('CAT-002: CategorySection displays correct title', (
      tester,
    ) async {
      await pumpCategorySection(tester);

      expect(categorySectionTitle, findsOneWidget);

      final title = tester.widget<Text>(categorySectionTitle);

      expect(title.data, 'Categories');
    });

    // CAT-003: See all button

    testWidgets('CAT-003: See all button is displayed', (tester) async {
      await pumpCategorySection(tester);

      expect(seeAllButton, findsOneWidget);

      expect(
        find.descendant(of: seeAllButton, matching: find.text('See all')),
        findsOneWidget,
      );
    });

    // CAT-004: See all callback

    testWidgets('CAT-004: See all invokes callback once', (tester) async {
      int callbackCount = 0;

      await pumpCategorySection(tester, onSeeAll: () => callbackCount++);

      expect(callbackCount, 0);

      await tester.tap(seeAllButton);
      await tester.pumpAndSettle();

      expect(callbackCount, 1);
    });

    // CAT-005: Repeated callback

    testWidgets('CAT-005: See all handles repeated taps', (tester) async {
      int callbackCount = 0;

      await pumpCategorySection(tester, onSeeAll: () => callbackCount++);

      for (int i = 0; i < 3; i++) {
        await tester.tap(seeAllButton);
        await tester.pumpAndSettle();
      }

      expect(callbackCount, 3);
    });

    // CAT-006: All five categories

    testWidgets('CAT-006: All five categories are displayed', (tester) async {
      await pumpCategorySection(tester);

      expect(find.byType(CategoryItem), findsNWidgets(5));

      for (final key in categoryKeys.values) {
        expect(find.byKey(key), findsOneWidget);
      }
    });

    // CAT-007: Category labels

    testWidgets('CAT-007: Categories display correct labels', (tester) async {
      await pumpCategorySection(tester);

      for (final entry in categoryKeys.entries) {
        expect(
          find.descendant(
            of: find.byKey(entry.value),
            matching: find.text(entry.key),
          ),
          findsOneWidget,
        );
      }
    });

    // CAT-008: Category icons

    testWidgets('CAT-008: Categories display correct icons', (tester) async {
      await pumpCategorySection(tester);

      for (final entry in categoryKeys.entries) {
        expect(
          find.descendant(
            of: find.byKey(entry.value),
            matching: find.byIcon(categoryIcons[entry.key]!),
          ),
          findsOneWidget,
        );
      }
    });

    // CAT-009: Horizontal scrolling

    testWidgets('CAT-009: Category list scrolls horizontally', (tester) async {
      await pumpCategorySection(tester);

      final listView = tester.widget<ListView>(categoryList);

      expect(listView.scrollDirection, Axis.horizontal);
    });

    // CAT-010: Access off-screen categories

    testWidgets('CAT-010: Education category is accessible by scrolling', (
      tester,
    ) async {
      await pumpCategorySection(tester, screenSize: const Size(320, 640));

      final educationCategory = find.byKey(const Key('categoryEducation'));

      final scrollable = find.descendant(
        of: categoryList,
        matching: find.byType(Scrollable),
      );

      await tester.scrollUntilVisible(
        educationCategory,
        100,
        scrollable: scrollable,
      );

      await tester.pumpAndSettle();

      expect(educationCategory.hitTestable(), findsOneWidget);
    });

    // CAT-011: Mobile layout

    testWidgets('CAT-011: CategorySection renders on mobile screen', (
      tester,
    ) async {
      await pumpCategorySection(tester, screenSize: const Size(320, 640));

      expect(categorySection, findsOneWidget);
      expect(categorySectionTitle, findsOneWidget);
      expect(seeAllButton, findsOneWidget);
      expect(categoryList, findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    // CAT-012: Tablet layout

    testWidgets('CAT-012: CategorySection renders on tablet screen', (
      tester,
    ) async {
      await pumpCategorySection(tester, screenSize: const Size(768, 1024));

      expect(categorySection, findsOneWidget);
      expect(categorySectionTitle, findsOneWidget);
      expect(seeAllButton, findsOneWidget);
      expect(find.byType(CategoryItem), findsNWidgets(5));

      expect(tester.takeException(), isNull);
    });
  });
}
