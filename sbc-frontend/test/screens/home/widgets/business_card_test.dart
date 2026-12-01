import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sahyadri_bconnect/models/business.dart';
import 'package:sahyadri_bconnect/screens/home/widgets/business_card.dart';

import '../../../fixtures/business_fixtures.dart';

void main() {
  // ================================================================
  // WIDGET FINDERS
  // ================================================================

  Finder businessCard(String id) {
    return find.byKey(ValueKey('businessCard_$id'));
  }

  Finder cardElement(String businessId, String elementKey) {
    return find.descendant(
      of: businessCard(businessId),
      matching: find.byKey(Key(elementKey)),
    );
  }

  // ================================================================
  // TEST HELPER
  // ================================================================

  Future<void> pumpBusinessCard(
    WidgetTester tester, {
    Business? business,
    VoidCallback? onTap,
    Size screenSize = const Size(800, 600),
  }) async {
    final testBusiness = business ?? BusinessFixtures.approvedBusiness;

    tester.view.physicalSize = screenSize;
    tester.view.devicePixelRatio = 1.0;

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: BusinessCard(
              key: ValueKey('businessCard_${testBusiness.id}'),
              business: testBusiness,
              onTap: onTap,
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  // ================================================================
  // BUSINESS CARD TESTS
  // ================================================================

  group('BusinessCard Tests', () {
    // ==============================================================
    // BASIC RENDERING
    // ==============================================================

    testWidgets('BCD-001: BusinessCard renders successfully', (tester) async {
      await pumpBusinessCard(tester);

      expect(businessCard('B001'), findsOneWidget);

      expect(cardElement('B001', 'businessCardContainer'), findsOneWidget);

      expect(cardElement('B001', 'businessCardTile'), findsOneWidget);

      expect(find.byType(Card), findsOneWidget);
      expect(find.byType(ListTile), findsOneWidget);
    });

    testWidgets('BCD-002: Displays correct business name', (tester) async {
      final business = BusinessFixtures.approvedBusiness;

      await pumpBusinessCard(tester, business: business);

      final nameFinder = cardElement(business.id, 'businessCardName');

      expect(nameFinder, findsOneWidget);

      final nameWidget = tester.widget<Text>(nameFinder);

      expect(nameWidget.data, business.name);
    });

    testWidgets('BCD-003: Displays correct category and city', (tester) async {
      final business = BusinessFixtures.approvedBusiness;

      await pumpBusinessCard(tester, business: business);

      final subtitleFinder = cardElement(business.id, 'businessCardSubtitle');

      expect(subtitleFinder, findsOneWidget);

      final subtitle = tester.widget<Text>(subtitleFinder);

      expect(subtitle.data, '${business.category} • ${business.city}');
    });

    // ==============================================================
    // ICONS
    // ==============================================================

    testWidgets('BCD-004: Displays storefront icon', (tester) async {
      await pumpBusinessCard(tester);

      final iconFinder = cardElement('B001', 'businessCardStorefrontIcon');

      expect(iconFinder, findsOneWidget);

      final icon = tester.widget<Icon>(iconFinder);

      expect(icon.icon, Icons.storefront_outlined);
    });

    testWidgets('BCD-005: Displays navigation chevron', (tester) async {
      await pumpBusinessCard(tester);

      final iconFinder = cardElement('B001', 'businessCardChevron');

      expect(iconFinder, findsOneWidget);

      final icon = tester.widget<Icon>(iconFinder);

      expect(icon.icon, Icons.chevron_right);
    });

    // ==============================================================
    // USER INTERACTION
    // ==============================================================

    testWidgets('BCD-006: Tap invokes callback once', (tester) async {
      int tapCount = 0;

      await pumpBusinessCard(
        tester,
        onTap: () {
          tapCount++;
        },
      );

      await tester.tap(cardElement('B001', 'businessCardTile'));

      await tester.pumpAndSettle();

      expect(tapCount, 1);
    });

    testWidgets('BCD-007: Repeated taps invoke callback correctly', (
      tester,
    ) async {
      int tapCount = 0;

      await pumpBusinessCard(
        tester,
        onTap: () {
          tapCount++;
        },
      );

      final tile = cardElement('B001', 'businessCardTile');

      for (int index = 0; index < 3; index++) {
        await tester.tap(tile);
        await tester.pumpAndSettle();
      }

      expect(tapCount, 3);
    });

    testWidgets('BCD-008: Null callback is handled safely', (tester) async {
      await pumpBusinessCard(tester, onTap: null);

      final tileFinder = cardElement('B001', 'businessCardTile');

      final tile = tester.widget<ListTile>(tileFinder);

      expect(tile.onTap, isNull);

      await tester.tap(tileFinder);
      await tester.pumpAndSettle();

      expect(businessCard('B001'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    // ==============================================================
    // WIDGET IDENTITY
    // ==============================================================

    testWidgets('BCD-009: Supports stable business ID key', (tester) async {
      final business = BusinessFixtures.create(
        id: 'CUSTOM-001',
        name: 'Custom Business',
      );

      await pumpBusinessCard(tester, business: business);

      final finder = businessCard(business.id);

      expect(finder, findsOneWidget);

      final card = tester.widget<BusinessCard>(finder);

      expect(card.key, const ValueKey('businessCard_CUSTOM-001'));

      expect(card.business.id, business.id);
    });

    testWidgets('BCD-010: Multiple business cards have unique keys', (
      tester,
    ) async {
      final businesses = BusinessFixtures.approvedBusinesses(3);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: businesses.map((business) {
                  return BusinessCard(
                    key: ValueKey('businessCard_${business.id}'),
                    business: business,
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(BusinessCard), findsNWidgets(3));

      for (final business in businesses) {
        expect(businessCard(business.id), findsOneWidget);

        final nameFinder = cardElement(business.id, 'businessCardName');

        expect(nameFinder, findsOneWidget);

        final nameWidget = tester.widget<Text>(nameFinder);

        expect(nameWidget.data, business.name);
      }
    });

    // ==============================================================
    // EDGE CASES
    // ==============================================================

    testWidgets('BCD-011: Handles long business name', (tester) async {
      final business = BusinessFixtures.create(
        id: 'LONG-001',
        name:
            'Sahyadri International Restaurant '
            'and Professional Catering Services '
            'for Community Events',
      );

      await pumpBusinessCard(
        tester,
        business: business,
        screenSize: const Size(320, 640),
      );

      final nameFinder = cardElement(business.id, 'businessCardName');

      expect(nameFinder, findsOneWidget);

      expect(tester.widget<Text>(nameFinder).data, business.name);

      expect(tester.takeException(), isNull);
    });

    testWidgets('BCD-012: Handles empty business fields', (tester) async {
      final business = BusinessFixtures.create(
        id: 'EMPTY-001',
        name: '',
        category: '',
        city: '',
      );

      await pumpBusinessCard(tester, business: business);

      expect(businessCard(business.id), findsOneWidget);

      final nameFinder = cardElement(business.id, 'businessCardName');

      final subtitleFinder = cardElement(business.id, 'businessCardSubtitle');

      expect(tester.widget<Text>(nameFinder).data, '');

      // Preserve existing subtitle behavior.
      expect(tester.widget<Text>(subtitleFinder).data, ' • ');

      expect(tester.takeException(), isNull);
    });

    // ==============================================================
    // RESPONSIVE LAYOUT
    // ==============================================================

    testWidgets('BCD-013: BusinessCard renders on narrow mobile screen', (
      tester,
    ) async {
      await pumpBusinessCard(tester, screenSize: const Size(320, 640));

      expect(businessCard('B001'), findsOneWidget);

      expect(cardElement('B001', 'businessCardName'), findsOneWidget);

      expect(cardElement('B001', 'businessCardSubtitle'), findsOneWidget);

      expect(cardElement('B001', 'businessCardStorefrontIcon'), findsOneWidget);

      expect(cardElement('B001', 'businessCardChevron'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('BCD-014: BusinessCard renders on tablet screen', (
      tester,
    ) async {
      await pumpBusinessCard(tester, screenSize: const Size(768, 1024));

      expect(businessCard('B001'), findsOneWidget);

      expect(cardElement('B001', 'businessCardName'), findsOneWidget);

      expect(cardElement('B001', 'businessCardSubtitle'), findsOneWidget);

      expect(cardElement('B001', 'businessCardStorefrontIcon'), findsOneWidget);

      expect(cardElement('B001', 'businessCardChevron'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
