import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sahyadri_bconnect/models/business.dart';

import 'package:sahyadri_bconnect/screens/home/home_screen.dart';
import 'package:sahyadri_bconnect/screens/home/widgets/business_card.dart';

import '../../fixtures/business_fixtures.dart';

import '../../mocks/mock_auth_service.dart';
import '../../mocks/mock_api_service.dart';

void main() {
  late MockAuthService mockAuthService;

  // ================================================================
  // HOME SCREEN FINDERS
  // ================================================================

  final homeScreen = find.byKey(const Key('homeScreen'));

  final homeScrollView = find.byKey(const Key('homeScrollView'));

  final homeHeader = find.byKey(const Key('homeHeader'));

  final homeSearchField = find.byKey(const Key('homeSearchField'));

  final categorySection = find.byKey(const Key('categorySection'));

  final aiSearchCard = find.byKey(const Key('aiSearchCard'));

  final bottomNavigation = find.byKey(const Key('homeBottomNavigation'));

  final navHome = find.byKey(const Key('navHome'));

  final navBusinesses = find.byKey(const Key('navBusinesses'));

  final navAddBusiness = find.byKey(const Key('navAddBusiness'));

  final navProfile = find.byKey(const Key('navProfile'));

  final addBusinessScreen = find.byKey(const Key('addBusinessScreen'));

  // ================================================================
  // POPULAR BUSINESSES FINDERS
  // ================================================================

  final popularBusinesses = find.byKey(const Key('popularBusinesses'));

  final loadingIndicator = find.byKey(
    const Key('popularBusinessesLoadingIndicator'),
  );

  final emptyState = find.byKey(const Key('popularBusinessesEmptyState'));

  final errorState = find.byKey(const Key('popularBusinessesErrorState'));

  final businessCards = find.descendant(
    of: popularBusinesses,
    matching: find.byType(BusinessCard),
  );

  Finder businessCard(String id) {
    return find.byKey(ValueKey('businessCard_$id'));
  }

  // ================================================================
  // TEST SETUP
  // ================================================================

  setUp(() {
    mockAuthService = MockAuthService();
  });

  // ================================================================
  // REUSABLE TEST HELPERS
  // ================================================================

  Future<void> pumpHomeScreen(
    WidgetTester tester,
    MockApiService apiService, {
    Size screenSize = const Size(800, 1000),
  }) async {
    tester.view.devicePixelRatio = 1.0;

    tester.view.physicalSize = screenSize;

    addTearDown(tester.view.resetPhysicalSize);

    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(authService: mockAuthService, apiService: apiService),
      ),
    );

    // Do not use pumpAndSettle here.
    // The loading indicator may still be animating.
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

  void expectHomeScreenSections() {
    expect(homeScreen, findsOneWidget);

    expect(homeScrollView, findsOneWidget);

    expect(homeHeader, findsOneWidget);

    expect(homeSearchField, findsOneWidget);

    expect(categorySection, findsOneWidget);

    expect(popularBusinesses, findsOneWidget);

    expect(aiSearchCard, findsOneWidget);

    expect(bottomNavigation, findsOneWidget);

    expect(navHome, findsOneWidget);

    expect(navBusinesses, findsOneWidget);

    expect(navAddBusiness, findsOneWidget);

    expect(navProfile, findsOneWidget);
  }

  // ================================================================
  // HOME SCREEN STATE TESTS
  // ================================================================

  group('HomeScreen State Tests', () {
    // ==============================================================
    // HST-001: LOADING STATE
    // ==============================================================

    testWidgets('HST-001: HomeScreen remains accessible during loading', (
      tester,
    ) async {
      final completer = Completer<List<Business>>();

      final apiService = MockApiService(
        onGetBusinesses: () => completer.future,
      );

      await pumpHomeScreen(tester, apiService);

      expectHomeScreenSections();

      expect(loadingIndicator, findsOneWidget);

      expect(emptyState, findsNothing);

      expect(errorState, findsNothing);

      expect(businessCards, findsNothing);

      expect(homeHeader.hitTestable(), findsOneWidget);

      expect(navHome.hitTestable(), findsOneWidget);

      expect(navBusinesses.hitTestable(), findsOneWidget);

      expect(navAddBusiness.hitTestable(), findsOneWidget);

      expect(navProfile.hitTestable(), findsOneWidget);

      // Verify that navigation remains interactive.
      await tester.tap(navHome);

      await tester.pump();

      expect(homeScreen, findsOneWidget);

      expect(loadingIndicator, findsOneWidget);

      expect(apiService.getBusinessesCallCount, 1);

      expect(tester.takeException(), isNull);

      // Complete the pending API request.
      completer.complete([]);

      await tester.pumpAndSettle();

      expect(loadingIndicator, findsNothing);

      expect(tester.takeException(), isNull);
    });

    // ==============================================================
    // HST-002: LOADING TO SUCCESS
    // ==============================================================

    testWidgets('HST-002: HomeScreen transitions from loading to success', (
      tester,
    ) async {
      final completer = Completer<List<Business>>();

      final apiService = MockApiService(
        onGetBusinesses: () => completer.future,
      );

      await pumpHomeScreen(tester, apiService);

      expectHomeScreenSections();

      expect(loadingIndicator, findsOneWidget);

      expect(businessCards, findsNothing);

      final businesses = BusinessFixtures.approvedBusinesses(3);

      completer.complete(businesses);

      await tester.pumpAndSettle();

      expectHomeScreenSections();

      expect(loadingIndicator, findsNothing);

      expect(emptyState, findsNothing);

      expect(errorState, findsNothing);

      expect(businessCards, findsNWidgets(3));

      for (final business in businesses) {
        expect(businessCard(business.id), findsOneWidget);
      }

      expect(apiService.getBusinessesCallCount, 1);

      expect(tester.takeException(), isNull);
    });

    // ==============================================================
    // HST-003: EMPTY API RESPONSE
    // ==============================================================

    testWidgets('HST-003: Empty response does not affect HomeScreen sections', (
      tester,
    ) async {
      final apiService = successfulApi([]);

      await pumpHomeScreen(tester, apiService);

      await tester.pumpAndSettle();

      expectHomeScreenSections();

      expect(emptyState, findsOneWidget);

      expect(find.text('No approved businesses found.'), findsOneWidget);

      expect(loadingIndicator, findsNothing);

      expect(errorState, findsNothing);

      expect(businessCards, findsNothing);

      expect(navHome.hitTestable(), findsOneWidget);

      expect(navBusinesses.hitTestable(), findsOneWidget);

      expect(navAddBusiness.hitTestable(), findsOneWidget);

      expect(navProfile.hitTestable(), findsOneWidget);

      expect(apiService.getBusinessesCallCount, 1);

      expect(tester.takeException(), isNull);
    });

    // ==============================================================
    // HST-004: BACKEND ERROR
    // ==============================================================

    testWidgets('HST-004: HomeScreen navigation works after backend error', (
      tester,
    ) async {
      final apiService = failingApi();

      await pumpHomeScreen(tester, apiService);

      await tester.pumpAndSettle();

      expectHomeScreenSections();

      expect(errorState, findsOneWidget);

      expect(find.text('Unable to load businesses'), findsOneWidget);

      expect(loadingIndicator, findsNothing);

      expect(emptyState, findsNothing);

      expect(businessCards, findsNothing);

      // Verify actual navigation despite API failure.
      await tester.tap(navAddBusiness);

      await tester.pumpAndSettle();

      expect(addBusinessScreen, findsOneWidget);

      // Return to HomeScreen.
      await tester.pageBack();

      await tester.pumpAndSettle();

      expectHomeScreenSections();

      expect(errorState, findsOneWidget);

      expect(apiService.getBusinessesCallCount, 1);

      expect(tester.takeException(), isNull);
    });

    // ==============================================================
    // HST-005: NO APPROVED BUSINESSES
    // ==============================================================

    testWidgets('HST-005: HomeScreen hides all unapproved businesses', (
      tester,
    ) async {
      final businesses = [
        BusinessFixtures.pendingBusiness,
        BusinessFixtures.rejectedBusiness,
        BusinessFixtures.suspendedBusiness,
      ];

      final apiService = successfulApi(businesses);

      await pumpHomeScreen(tester, apiService);

      await tester.pumpAndSettle();

      expectHomeScreenSections();

      expect(emptyState, findsOneWidget);

      expect(find.text('No approved businesses found.'), findsOneWidget);

      expect(loadingIndicator, findsNothing);

      expect(errorState, findsNothing);

      expect(businessCards, findsNothing);

      for (final business in businesses) {
        expect(businessCard(business.id), findsNothing);

        expect(find.text(business.name), findsNothing);
      }

      expect(apiService.getBusinessesCallCount, 1);

      expect(tester.takeException(), isNull);
    });
  });
}
