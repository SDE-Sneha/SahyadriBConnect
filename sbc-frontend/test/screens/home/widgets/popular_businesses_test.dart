import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sahyadri_bconnect/models/business.dart';
import 'package:sahyadri_bconnect/screens/home/widgets/popular_businesses.dart';
import 'package:sahyadri_bconnect/screens/home/widgets/business_card.dart';
import 'package:sahyadri_bconnect/screens/business/business_detail_screen.dart';

import '../../../fixtures/business_fixtures.dart';
import '../../../mocks/mock_api_service.dart';

void main() {
  // ================================================================
  // WIDGET FINDERS
  // ================================================================

  final popularBusinesses = find.byKey(const Key('popularBusinesses'));

  final sectionTitle = find.byKey(const Key('popularBusinessesTitle'));

  final loadingIndicator = find.byKey(
    const Key('popularBusinessesLoadingIndicator'),
  );

  final emptyState = find.byKey(const Key('popularBusinessesEmptyState'));

  final errorState = find.byKey(const Key('popularBusinessesErrorState'));

  final businessCards = find.byType(BusinessCard);

  Finder businessCard(String id) {
    return find.byKey(ValueKey('businessCard_$id'));
  }

  // ================================================================
  // TEST HELPERS
  // ================================================================

  Future<void> pumpPopularBusinesses(
    WidgetTester tester,
    MockApiService apiService, {
    Size screenSize = const Size(800, 600),
  }) async {
    tester.view.physicalSize = screenSize;
    tester.view.devicePixelRatio = 1.0;

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: PopularBusinesses(apiService: apiService),
          ),
        ),
      ),
    );

    await tester.pump();
  }

  MockApiService successfulApi(List<Business> businesses) {
    return MockApiService(onGetBusinesses: () async => businesses);
  }

  MockApiService failingApi() {
    return MockApiService(
      onGetBusinesses: () async {
        throw Exception('Backend unavailable');
      },
    );
  }

  // ================================================================
  // POPULAR BUSINESSES TESTS
  // ================================================================

  group('PopularBusinesses Tests', () {
    // ==============================================================
    // BASIC RENDERING
    // ==============================================================

    testWidgets('POP-001: PopularBusinesses renders successfully', (
      tester,
    ) async {
      final apiService = successfulApi([]);

      await pumpPopularBusinesses(tester, apiService);

      await tester.pumpAndSettle();

      expect(popularBusinesses, findsOneWidget);
    });

    testWidgets('POP-002: PopularBusinesses displays correct title', (
      tester,
    ) async {
      final apiService = successfulApi([]);

      await pumpPopularBusinesses(tester, apiService);

      await tester.pumpAndSettle();

      expect(sectionTitle, findsOneWidget);

      expect(find.text('Popular Businesses'), findsOneWidget);
    });

    // ==============================================================
    // LOADING STATE
    // ==============================================================

    testWidgets('POP-003: Loading indicator is displayed during API call', (
      tester,
    ) async {
      final completer = Completer<List<Business>>();

      final apiService = MockApiService(
        onGetBusinesses: () => completer.future,
      );

      await pumpPopularBusinesses(tester, apiService);

      expect(loadingIndicator, findsOneWidget);
      expect(businessCards, findsNothing);
      expect(emptyState, findsNothing);
      expect(errorState, findsNothing);

      // Complete the pending API request.
      completer.complete([]);

      await tester.pumpAndSettle();
    });

    testWidgets('POP-004: Loading indicator disappears after API response', (
      tester,
    ) async {
      final completer = Completer<List<Business>>();

      final apiService = MockApiService(
        onGetBusinesses: () => completer.future,
      );

      await pumpPopularBusinesses(tester, apiService);

      expect(loadingIndicator, findsOneWidget);

      completer.complete([BusinessFixtures.approvedBusiness]);

      await tester.pumpAndSettle();

      expect(loadingIndicator, findsNothing);
      expect(businessCards, findsOneWidget);
    });

    // ==============================================================
    // SUCCESSFUL API RESPONSES
    // ==============================================================

    testWidgets('POP-005: Displays one approved business', (tester) async {
      final apiService = successfulApi([BusinessFixtures.approvedBusiness]);

      await pumpPopularBusinesses(tester, apiService);

      await tester.pumpAndSettle();

      expect(businessCards, findsOneWidget);
      expect(businessCard('B001'), findsOneWidget);
      expect(emptyState, findsNothing);
      expect(errorState, findsNothing);
    });

    testWidgets('POP-006: Displays multiple approved businesses', (
      tester,
    ) async {
      final businesses = BusinessFixtures.approvedBusinesses(3);

      final apiService = successfulApi(businesses);

      await pumpPopularBusinesses(tester, apiService);

      await tester.pumpAndSettle();

      expect(businessCards, findsNWidgets(3));

      for (final business in businesses) {
        expect(businessCard(business.id), findsOneWidget);
      }
    });

    testWidgets('POP-007: Displays maximum five approved businesses', (
      tester,
    ) async {
      final businesses = BusinessFixtures.approvedBusinesses(8);

      final apiService = successfulApi(businesses);

      await pumpPopularBusinesses(tester, apiService);

      await tester.pumpAndSettle();

      expect(businessCards, findsNWidgets(5));

      for (final business in businesses.take(5)) {
        expect(businessCard(business.id), findsOneWidget);
      }

      for (final business in businesses.skip(5)) {
        expect(businessCard(business.id), findsNothing);
      }
    });

    // ==============================================================
    // BUSINESS STATUS FILTERING
    // ==============================================================

    testWidgets('POP-008: Pending businesses are excluded', (tester) async {
      final apiService = successfulApi([
        BusinessFixtures.approvedBusiness,
        BusinessFixtures.pendingBusiness,
      ]);

      await pumpPopularBusinesses(tester, apiService);

      await tester.pumpAndSettle();

      expect(businessCard('B001'), findsOneWidget);
      expect(businessCard('B002'), findsNothing);
      expect(businessCards, findsOneWidget);
    });

    testWidgets('POP-009: Rejected businesses are excluded', (tester) async {
      final apiService = successfulApi([
        BusinessFixtures.approvedBusiness,
        BusinessFixtures.rejectedBusiness,
      ]);

      await pumpPopularBusinesses(tester, apiService);

      await tester.pumpAndSettle();

      expect(businessCard('B001'), findsOneWidget);
      expect(businessCard('B003'), findsNothing);
      expect(businessCards, findsOneWidget);
    });

    testWidgets('POP-010: Suspended businesses are excluded', (tester) async {
      final apiService = successfulApi([
        BusinessFixtures.approvedBusiness,
        BusinessFixtures.suspendedBusiness,
      ]);

      await pumpPopularBusinesses(tester, apiService);

      await tester.pumpAndSettle();

      expect(businessCard('B001'), findsOneWidget);
      expect(businessCard('B004'), findsNothing);
      expect(businessCards, findsOneWidget);
    });

    testWidgets('POP-011: Mixed statuses display only approved businesses', (
      tester,
    ) async {
      final apiService = successfulApi(
        BusinessFixtures.mixedStatusBusinesses(),
      );

      await pumpPopularBusinesses(tester, apiService);

      await tester.pumpAndSettle();

      expect(businessCards, findsOneWidget);

      expect(businessCard('B001'), findsOneWidget);
      expect(businessCard('B002'), findsNothing);
      expect(businessCard('B003'), findsNothing);
      expect(businessCard('B004'), findsNothing);
    });

    testWidgets('POP-012: Status filtering occurs before five-business limit', (
      tester,
    ) async {
      final approved = BusinessFixtures.approvedBusinesses(6);

      final businesses = [
        BusinessFixtures.pendingBusiness,
        BusinessFixtures.rejectedBusiness,
        BusinessFixtures.suspendedBusiness,
        ...approved,
      ];

      final apiService = successfulApi(businesses);

      await pumpPopularBusinesses(tester, apiService);

      await tester.pumpAndSettle();

      expect(businessCards, findsNWidgets(5));

      for (final business in approved.take(5)) {
        expect(businessCard(business.id), findsOneWidget);
      }

      expect(businessCard('APP-6'), findsNothing);
      expect(businessCard('B002'), findsNothing);
      expect(businessCard('B003'), findsNothing);
      expect(businessCard('B004'), findsNothing);
    });

    // ==============================================================
    // EMPTY STATE
    // ==============================================================

    testWidgets('POP-013: Empty API response displays empty state', (
      tester,
    ) async {
      final apiService = successfulApi([]);

      await pumpPopularBusinesses(tester, apiService);

      await tester.pumpAndSettle();

      expect(emptyState, findsOneWidget);

      expect(find.text('No approved businesses found.'), findsOneWidget);

      expect(businessCards, findsNothing);
      expect(loadingIndicator, findsNothing);
      expect(errorState, findsNothing);
    });

    testWidgets('POP-014: No approved businesses displays empty state', (
      tester,
    ) async {
      final apiService = successfulApi([
        BusinessFixtures.pendingBusiness,
        BusinessFixtures.rejectedBusiness,
        BusinessFixtures.suspendedBusiness,
      ]);

      await pumpPopularBusinesses(tester, apiService);

      await tester.pumpAndSettle();

      expect(emptyState, findsOneWidget);
      expect(businessCards, findsNothing);
      expect(errorState, findsNothing);
      expect(loadingIndicator, findsNothing);
    });

    // ==============================================================
    // ERROR HANDLING
    // ==============================================================

    testWidgets('POP-015: API exception displays error state', (tester) async {
      final apiService = failingApi();

      await pumpPopularBusinesses(tester, apiService);

      await tester.pumpAndSettle();

      expect(errorState, findsOneWidget);

      expect(find.text('Unable to load businesses'), findsOneWidget);

      expect(loadingIndicator, findsNothing);
      expect(emptyState, findsNothing);
      expect(businessCards, findsNothing);

      expect(tester.takeException(), isNull);
    });

    // ==============================================================
    // BUSINESS CARD DATA
    // ==============================================================

    testWidgets('POP-016: Business card displays correct name', (tester) async {
      final business = BusinessFixtures.approvedBusiness;

      final apiService = successfulApi([business]);

      await pumpPopularBusinesses(tester, apiService);

      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: businessCard(business.id),
          matching: find.text(business.name),
        ),
        findsOneWidget,
      );
    });

    testWidgets('POP-017: Business card displays category and city', (
      tester,
    ) async {
      final business = BusinessFixtures.approvedBusiness;

      final apiService = successfulApi([business]);

      await pumpPopularBusinesses(tester, apiService);

      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: businessCard(business.id),
          matching: find.text('${business.category} • ${business.city}'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('POP-018: Business cards have unique stable keys', (
      tester,
    ) async {
      final businesses = BusinessFixtures.approvedBusinesses(3);

      final apiService = successfulApi(businesses);

      await pumpPopularBusinesses(tester, apiService);

      await tester.pumpAndSettle();

      for (final business in businesses) {
        final finder = businessCard(business.id);

        expect(finder, findsOneWidget);

        final card = tester.widget<BusinessCard>(finder);

        expect(card.business.id, business.id);

        expect(card.key, ValueKey('businessCard_${business.id}'));
      }
    });

    testWidgets('POP-019: Preserves API response order', (tester) async {
      final businesses = BusinessFixtures.approvedBusinesses(3).reversed
          .toList();

      final apiService = successfulApi(businesses);

      await pumpPopularBusinesses(tester, apiService);

      await tester.pumpAndSettle();

      final displayedIds = tester
          .widgetList<BusinessCard>(businessCards)
          .map((card) => card.business.id)
          .toList();

      final expectedIds = businesses.map((business) => business.id).toList();

      expect(displayedIds, expectedIds);
    });

    // ==============================================================
    // NAVIGATION
    // ==============================================================

    testWidgets('POP-020: Business card opens correct details screen', (
      tester,
    ) async {
      final business = BusinessFixtures.approvedBusiness;

      final apiService = successfulApi([business]);

      await pumpPopularBusinesses(tester, apiService);

      await tester.pumpAndSettle();

      final cardTile = find.descendant(
        of: businessCard(business.id),
        matching: find.byType(ListTile),
      );

      await tester.ensureVisible(cardTile);
      await tester.tap(cardTile);
      await tester.pumpAndSettle();

      final detailsScreen = find.byType(BusinessDetailsScreen);

      expect(detailsScreen, findsOneWidget);

      final screen = tester.widget<BusinessDetailsScreen>(detailsScreen);

      expect(screen.business.id, business.id);

      expect(screen.business.name, business.name);
    });

    // ==============================================================
    // RESPONSIVE LAYOUT
    // ==============================================================

    testWidgets('POP-021: PopularBusinesses renders on mobile screen', (
      tester,
    ) async {
      final apiService = successfulApi(BusinessFixtures.approvedBusinesses(3));

      await pumpPopularBusinesses(
        tester,
        apiService,
        screenSize: const Size(320, 640),
      );

      await tester.pumpAndSettle();

      expect(popularBusinesses, findsOneWidget);
      expect(sectionTitle, findsOneWidget);
      expect(businessCards, findsNWidgets(3));

      expect(tester.takeException(), isNull);
    });

    testWidgets('POP-022: PopularBusinesses renders on tablet screen', (
      tester,
    ) async {
      final apiService = successfulApi(BusinessFixtures.approvedBusinesses(5));

      await pumpPopularBusinesses(
        tester,
        apiService,
        screenSize: const Size(768, 1024),
      );

      await tester.pumpAndSettle();

      expect(popularBusinesses, findsOneWidget);
      expect(sectionTitle, findsOneWidget);
      expect(businessCards, findsNWidgets(5));

      expect(tester.takeException(), isNull);
    });

    // ==============================================================
    // WIDGET LIFECYCLE
    // ==============================================================

    testWidgets('POP-023: Successful API response after disposal is safe', (
      tester,
    ) async {
      final completer = Completer<List<Business>>();

      final apiService = MockApiService(
        onGetBusinesses: () => completer.future,
      );

      await pumpPopularBusinesses(tester, apiService);

      expect(loadingIndicator, findsOneWidget);

      // Remove PopularBusinesses from widget tree.
      await tester.pumpWidget(const SizedBox.shrink());

      expect(popularBusinesses, findsNothing);

      // Complete API request after widget disposal.
      completer.complete([BusinessFixtures.approvedBusiness]);

      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('POP-024: Failed API response after disposal is safe', (
      tester,
    ) async {
      final completer = Completer<List<Business>>();

      final apiService = MockApiService(
        onGetBusinesses: () => completer.future,
      );

      await pumpPopularBusinesses(tester, apiService);

      expect(loadingIndicator, findsOneWidget);

      // Dispose widget before API failure.
      await tester.pumpWidget(const SizedBox.shrink());

      expect(popularBusinesses, findsNothing);

      completer.completeError(Exception('Delayed API failure'));

      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    // ==============================================================
    // API INTERACTION
    // ==============================================================

    testWidgets(
      'POP-025: Parent rebuild does not trigger duplicate API calls',
      (tester) async {
        final apiService = successfulApi([BusinessFixtures.approvedBusiness]);

        late StateSetter rebuildParent;

        int rebuildCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  rebuildParent = setState;

                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Text('Rebuild count: $rebuildCount'),
                        PopularBusinesses(apiService: apiService),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(apiService.getBusinessesCallCount, 1);

        rebuildParent(() {
          rebuildCount++;
        });

        await tester.pumpAndSettle();

        expect(find.text('Rebuild count: 1'), findsOneWidget);

        expect(apiService.getBusinessesCallCount, 1);

        expect(businessCards, findsOneWidget);
      },
    );

    testWidgets(
      'POP-026: Requests businesses without category or city filters',
      (tester) async {
        final apiService = successfulApi([BusinessFixtures.approvedBusiness]);

        await pumpPopularBusinesses(tester, apiService);

        await tester.pumpAndSettle();

        expect(apiService.getBusinessesCallCount, 1);

        expect(apiService.lastRequestedCategory, isNull);

        expect(apiService.lastRequestedCity, isNull);
      },
    );
  });
}
