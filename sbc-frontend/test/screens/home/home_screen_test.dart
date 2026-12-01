import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sahyadri_bconnect/models/business.dart';
import 'package:sahyadri_bconnect/screens/home/home_screen.dart';

import 'package:sahyadri_bconnect/screens/home/widgets/home_header.dart';
import 'package:sahyadri_bconnect/screens/home/widgets/home_search.dart';
import 'package:sahyadri_bconnect/screens/home/widgets/category_section.dart';
import 'package:sahyadri_bconnect/screens/home/widgets/popular_businesses.dart';
import 'package:sahyadri_bconnect/screens/home/widgets/ai_search_card.dart';

import '../../fixtures/business_fixtures.dart';
import '../../mocks/mock_auth_service.dart';
import '../../mocks/mock_api_service.dart';

void main() {
  late MockAuthService mockAuthService;
  late MockApiService mockApiService;

  final homeScreen = find.byKey(const Key('homeScreen'));

  final homeScrollView = find.byKey(const Key('homeScrollView'));

  final homeHeader = find.byType(HomeHeader);

  final homeSearch = find.byType(HomeSearch);

  final categorySection = find.byType(CategorySection);

  final popularBusinesses = find.byType(PopularBusinesses);

  final aiSearchCard = find.byType(AiSearchCard);

  setUp(() {
    mockAuthService = MockAuthService();

    mockApiService = MockApiService(
      onGetBusinesses: () async => [BusinessFixtures.approvedBusiness],
    );
  });

  Future<void> pumpHomeScreen(
    WidgetTester tester, {
    Size screenSize = const Size(800, 600),
    List<Business>? businesses,
  }) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = screenSize;

    addTearDown(tester.view.resetPhysicalSize);

    addTearDown(tester.view.resetDevicePixelRatio);

    if (businesses != null) {
      mockApiService = MockApiService(onGetBusinesses: () async => businesses);
    }

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          authService: mockAuthService,
          apiService: mockApiService,
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  group('HomeScreen Tests', () {
    testWidgets('HOME-001: HomeScreen renders successfully', (tester) async {
      await pumpHomeScreen(tester);

      expect(homeScreen, findsOneWidget);

      expect(tester.widget(homeScreen), isA<Scaffold>());

      expect(tester.takeException(), isNull);
    });

    testWidgets('HOME-002: HomeScreen displays ScrollView', (tester) async {
      await pumpHomeScreen(tester);

      expect(homeScrollView, findsOneWidget);

      expect(tester.widget(homeScrollView), isA<SingleChildScrollView>());
    });

    testWidgets('HOME-003: HomeHeader is displayed', (tester) async {
      await pumpHomeScreen(tester);

      expect(homeHeader, findsOneWidget);

      expect(find.byKey(const Key('homeHeader')), findsOneWidget);

      expect(find.text('Namaskar !'), findsOneWidget);
    });

    testWidgets('HOME-004: HomeSearch is displayed', (tester) async {
      await pumpHomeScreen(tester);

      expect(homeSearch, findsOneWidget);

      expect(find.byKey(const Key('homeSearchField')), findsOneWidget);
    });

    testWidgets('HOME-005: CategorySection is displayed', (tester) async {
      await pumpHomeScreen(tester);

      expect(categorySection, findsOneWidget);

      expect(find.byKey(const Key('categorySection')), findsOneWidget);

      expect(find.byKey(const Key('categorySeeAllButton')), findsOneWidget);
    });

    testWidgets('HOME-006: PopularBusinesses is displayed', (tester) async {
      await pumpHomeScreen(tester);

      expect(popularBusinesses, findsOneWidget);

      expect(find.byKey(const Key('popularBusinesses')), findsOneWidget);

      expect(find.text('Popular Businesses'), findsOneWidget);
    });

    testWidgets('HOME-007: AiSearchCard is displayed', (tester) async {
      await pumpHomeScreen(tester);

      expect(aiSearchCard, findsOneWidget);

      expect(find.text('Ask BConnect AI'), findsOneWidget);

      expect(
        find.text('Find businesses using natural language'),
        findsOneWidget,
      );
    });

    testWidgets('HOME-008: Displays approved business data', (tester) async {
      await pumpHomeScreen(
        tester,
        businesses: BusinessFixtures.mixedStatusBusinesses(),
      );

      final approvedBusiness = BusinessFixtures.approvedBusiness;

      expect(
        find.byKey(ValueKey('businessCard_${approvedBusiness.id}')),
        findsOneWidget,
      );

      expect(find.text(approvedBusiness.name), findsOneWidget);

      expect(find.text(BusinessFixtures.pendingBusiness.name), findsNothing);

      expect(find.text(BusinessFixtures.rejectedBusiness.name), findsNothing);

      expect(find.text(BusinessFixtures.suspendedBusiness.name), findsNothing);
    });

    testWidgets('HOME-009: API is requested exactly once', (tester) async {
      await pumpHomeScreen(tester);

      expect(mockApiService.getBusinessesCallCount, 1);

      expect(mockApiService.lastRequestedCategory, isNull);

      expect(mockApiService.lastRequestedCity, isNull);

      await tester.pump();

      expect(mockApiService.getBusinessesCallCount, 1);
    });

    testWidgets('HOME-010: HomeScreen renders on narrow mobile screen', (
      tester,
    ) async {
      await pumpHomeScreen(tester, screenSize: const Size(320, 640));

      expect(homeScreen, findsOneWidget);
      expect(homeScrollView, findsOneWidget);
      expect(homeHeader, findsOneWidget);
      expect(homeSearch, findsOneWidget);
      expect(categorySection, findsOneWidget);
      expect(popularBusinesses, findsOneWidget);
      expect(aiSearchCard, findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('HOME-011: HomeScreen renders on tablet screen', (
      tester,
    ) async {
      await pumpHomeScreen(tester, screenSize: const Size(768, 1024));

      expect(homeScreen, findsOneWidget);
      expect(homeScrollView, findsOneWidget);
      expect(homeHeader, findsOneWidget);
      expect(homeSearch, findsOneWidget);
      expect(categorySection, findsOneWidget);
      expect(popularBusinesses, findsOneWidget);
      expect(aiSearchCard, findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('HOME-012: User can scroll to AiSearchCard', (tester) async {
      await pumpHomeScreen(
        tester,
        screenSize: const Size(320, 640),
        businesses: BusinessFixtures.approvedBusinesses(5),
      );

      final scrollable = find
          .descendant(of: homeScrollView, matching: find.byType(Scrollable))
          .first;

      await tester.scrollUntilVisible(
        aiSearchCard,
        150,
        scrollable: scrollable,
      );

      await tester.pumpAndSettle();

      expect(aiSearchCard.hitTestable(), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
