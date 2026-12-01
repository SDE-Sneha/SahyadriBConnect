import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sahyadri_bconnect/screens/home/widgets/home_search.dart';

void main() {
  // ================================================================
  // WIDGET FINDERS
  // ================================================================

  final searchField = find.byKey(const Key('homeSearchField'));

  final searchIcon = find.byKey(const Key('homeSearchIcon'));

  final filterIcon = find.byKey(const Key('homeSearchFilterIcon'));

  // ================================================================
  // TEST HELPERS
  // ================================================================

  Future<void> pumpHomeSearch(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(padding: EdgeInsets.all(20), child: HomeSearch()),
        ),
      ),
    );
  }

  String getSearchText(WidgetTester tester) {
    final editableText = find.descendant(
      of: searchField,
      matching: find.byType(EditableText),
    );

    return tester.widget<EditableText>(editableText).controller.text;
  }

  // ================================================================
  // HOME SEARCH TESTS
  // ================================================================

  group('HomeSearch Tests', () {
    // SRCH-001: Verify search field rendering

    testWidgets('SRCH-001: HomeSearch renders successfully', (
      WidgetTester tester,
    ) async {
      await pumpHomeSearch(tester);

      expect(searchField, findsOneWidget);

      expect(find.byType(TextField), findsOneWidget);
    });

    // SRCH-002: Verify placeholder text

    testWidgets('SRCH-002: Search field displays correct placeholder', (
      WidgetTester tester,
    ) async {
      await pumpHomeSearch(tester);

      final textField = tester.widget<TextField>(searchField);

      expect(textField.decoration?.hintText, 'Search businesses, services...');
    });

    // SRCH-003: Verify search icon

    testWidgets('SRCH-003: Search icon is displayed', (
      WidgetTester tester,
    ) async {
      await pumpHomeSearch(tester);

      expect(searchIcon, findsOneWidget);

      final icon = tester.widget<Icon>(searchIcon);

      expect(icon.icon, Icons.search);
    });

    // SRCH-004: Verify filter icon

    testWidgets('SRCH-004: Filter icon is displayed', (
      WidgetTester tester,
    ) async {
      await pumpHomeSearch(tester);

      expect(filterIcon, findsOneWidget);

      final icon = tester.widget<Icon>(filterIcon);

      expect(icon.icon, Icons.tune);
    });

    // SRCH-005: Verify search text entry

    testWidgets('SRCH-005: User can enter search text', (
      WidgetTester tester,
    ) async {
      await pumpHomeSearch(tester);

      await tester.enterText(searchField, 'Restaurant');

      await tester.pump();

      expect(getSearchText(tester), 'Restaurant');
    });

    // SRCH-006: Verify replacing search text

    testWidgets('SRCH-006: User can replace search text', (
      WidgetTester tester,
    ) async {
      await pumpHomeSearch(tester);

      await tester.enterText(searchField, 'Food');

      await tester.pump();

      expect(getSearchText(tester), 'Food');

      await tester.enterText(searchField, 'Technology');

      await tester.pump();

      expect(getSearchText(tester), 'Technology');
    });

    // SRCH-007: Verify empty search input

    testWidgets('SRCH-007: User can delete search text', (
      WidgetTester tester,
    ) async {
      await pumpHomeSearch(tester);

      await tester.enterText(searchField, 'Shopping');

      await tester.pump();

      expect(getSearchText(tester), 'Shopping');

      await tester.enterText(searchField, '');

      await tester.pump();

      expect(getSearchText(tester), isEmpty);
    });

    // SRCH-008: Verify special characters

    testWidgets('SRCH-008: Search field accepts special characters', (
      WidgetTester tester,
    ) async {
      await pumpHomeSearch(tester);

      const searchText = 'Food & Services @ Langley';

      await tester.enterText(searchField, searchText);

      await tester.pump();

      expect(getSearchText(tester), searchText);
    });

    // SRCH-009: Verify mobile layout

    testWidgets('SRCH-009: HomeSearch renders on narrow mobile screen', (
      WidgetTester tester,
    ) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(320, 640);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await pumpHomeSearch(tester);

      expect(searchField, findsOneWidget);
      expect(searchIcon, findsOneWidget);
      expect(filterIcon, findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    // SRCH-010: Verify tablet layout

    testWidgets('SRCH-010: HomeSearch renders on tablet screen', (
      WidgetTester tester,
    ) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(768, 1024);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await pumpHomeSearch(tester);

      expect(searchField, findsOneWidget);
      expect(searchIcon, findsOneWidget);
      expect(filterIcon, findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
