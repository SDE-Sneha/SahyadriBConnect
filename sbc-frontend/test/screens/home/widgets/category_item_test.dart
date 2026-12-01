import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sahyadri_bconnect/screens/home/widgets/category_item.dart';

void main() {
  // ================================================================
  // WIDGET FINDERS
  // ================================================================

  const itemKey = Key('testCategoryItem');

  final categoryItem = find.byKey(itemKey);

  // ================================================================
  // TEST HELPERS
  // ================================================================

  Future<void> pumpCategoryItem(
    WidgetTester tester, {
    String title = 'Food',
    IconData icon = Icons.restaurant_outlined,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: CategoryItem(key: itemKey, title: title, icon: icon),
          ),
        ),
      ),
    );
  }

  // ================================================================
  // CATEGORY ITEM TESTS
  // ================================================================

  group('CategoryItem Tests', () {
    // CIT-001: Rendering

    testWidgets('CIT-001: CategoryItem renders successfully', (tester) async {
      await pumpCategoryItem(tester);

      expect(categoryItem, findsOneWidget);
    });

    // CIT-002: Category title

    testWidgets('CIT-002: CategoryItem displays correct title', (tester) async {
      await pumpCategoryItem(tester);

      expect(
        find.descendant(of: categoryItem, matching: find.text('Food')),
        findsOneWidget,
      );
    });

    // CIT-003: Category icon

    testWidgets('CIT-003: CategoryItem displays correct icon', (tester) async {
      await pumpCategoryItem(tester);

      expect(
        find.descendant(
          of: categoryItem,
          matching: find.byIcon(Icons.restaurant_outlined),
        ),
        findsOneWidget,
      );
    });

    // CIT-004: Custom title

    testWidgets('CIT-004: CategoryItem supports custom title', (tester) async {
      await pumpCategoryItem(tester, title: 'Technology');

      expect(find.text('Technology'), findsOneWidget);
      expect(find.text('Food'), findsNothing);
    });

    // CIT-005: Custom icon

    testWidgets('CIT-005: CategoryItem supports custom icon', (tester) async {
      await pumpCategoryItem(tester, icon: Icons.computer);

      expect(find.byIcon(Icons.computer), findsOneWidget);

      expect(find.byIcon(Icons.restaurant_outlined), findsNothing);
    });

    // CIT-006: Multiple category instances

    testWidgets('CIT-006: Multiple category items have unique keys', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                CategoryItem(
                  key: Key('categoryFood'),
                  title: 'Food',
                  icon: Icons.restaurant_outlined,
                ),
                CategoryItem(
                  key: Key('categoryShopping'),
                  title: 'Shopping',
                  icon: Icons.shopping_bag_outlined,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(CategoryItem), findsNWidgets(2));

      expect(find.byKey(const Key('categoryFood')), findsOneWidget);

      expect(find.byKey(const Key('categoryShopping')), findsOneWidget);
    });

    // CIT-007: Professional category layout

    testWidgets('CIT-007: CategoryItem renders Professional label', (
      tester,
    ) async {
      await pumpCategoryItem(
        tester,
        title: 'Professional',
        icon: Icons.business_center_outlined,
      );

      expect(find.text('Professional'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    // CIT-008: Configured item width

    testWidgets('CIT-008: CategoryItem preserves configured width', (
      tester,
    ) async {
      await pumpCategoryItem(tester);

      final containerFinder = find
          .descendant(of: categoryItem, matching: find.byType(Container))
          .first;

      final container = tester.widget<Container>(containerFinder);

      expect(container.constraints?.maxWidth, 90.0);
    });
  });
}
