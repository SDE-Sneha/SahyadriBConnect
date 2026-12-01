import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sahyadri_bconnect/screens/home/home_screen.dart';
import 'package:sahyadri_bconnect/screens/business/business_list_screen.dart';
import 'package:sahyadri_bconnect/screens/business/add_business_screen.dart';
import 'package:sahyadri_bconnect/screens/profile/profile_screen.dart';
import 'package:sahyadri_bconnect/screens/mcp/mcp_demo_screen.dart';

import '../../fixtures/business_fixtures.dart';
import '../../fixtures/user_fixtures.dart';
import '../../fixtures/mcp_fixtures.dart';

import '../../mocks/mock_auth_service.dart';
import '../../mocks/mock_api_service.dart';
import '../../mocks/mock_mcp_service.dart';

void main() {
  late MockAuthService mockAuthService;
  late MockApiService mockApiService;
  late MockMcpService mockMcpService;

  // ================================================================
  // HOME SCREEN FINDERS
  // ================================================================

  final homeScreen = find.byKey(const Key('homeScreen'));

  final homeScrollView = find.byKey(const Key('homeScrollView'));

  final bottomNavigation = find.byKey(const Key('homeBottomNavigation'));

  final navHome = find.byKey(const Key('navHome'));

  final navBusinesses = find.byKey(const Key('navBusinesses'));

  final navAddBusiness = find.byKey(const Key('navAddBusiness'));

  final navProfile = find.byKey(const Key('navProfile'));

  // ================================================================
  // PROFILE MENU FINDERS
  // ================================================================

  final homeHeaderProfileButton = find.byKey(
    const Key('homeHeaderProfileButton'),
  );

  final profileMenu = find.byKey(const Key('profileMenu'));

  final profileMenuTitle = find.byKey(const Key('profileMenuTitle'));

  final profileMenuItem = find.byKey(const Key('profileMenuItem'));

  final logoutButton = find.byKey(const Key('logoutButton'));

  // ================================================================
  // HOME ACTION FINDERS
  // ================================================================

  final categorySeeAllButton = find.byKey(const Key('categorySeeAllButton'));

  final aiSearchButton = find.byKey(const Key('aiSearchButton'));

  // ================================================================
  // DESTINATION SCREEN FINDERS
  // ================================================================

  final businessListScreen = find.byKey(const Key('businessListScreen'));

  final addBusinessScreen = find.byKey(const Key('addBusinessScreen'));

  final profileScreen = find.byKey(const Key('profileScreen'));

  final mcpDemoScreen = find.byKey(const Key('mcpDemoScreen'));

  // ================================================================
  // TEST SETUP
  // ================================================================

  setUp(() {
    mockAuthService = MockAuthService();

    mockApiService = MockApiService(
      onGetBusinesses: () async => [BusinessFixtures.approvedBusiness],
      onGetCurrentUser: () async => UserFixtures.regularUser,
    );

    mockMcpService = MockMcpService();

    // AUTH SERVICE STUBS

    when(() => mockAuthService.getUserAttributes())
        .thenAnswer((_) async => UserFixtures.cognitoAttributes);

    when(() => mockAuthService.signOut()).thenAnswer((_) async {});

    // MCP SERVICE STUBS

    when(() => mockMcpService.initialize()).thenAnswer((_) async {});

    when(() => mockMcpService.listTools())
        .thenAnswer((_) async => McpFixtures.availableTools);

    when(() => mockMcpService.getBusiness(any()))
        .thenAnswer((_) async => McpFixtures.approvedBusiness);

    when(() => mockMcpService.callTool(any(), any()))
        .thenAnswer((_) async => McpFixtures.searchResults);
  });

  // ================================================================
  // REUSABLE TEST HELPERS
  // ================================================================

  Future<void> pumpHomeScreen(
    WidgetTester tester, {
    Size screenSize = const Size(800, 600),
  }) async {
    tester.view.devicePixelRatio = 1.0;

    tester.view.physicalSize = screenSize;

    addTearDown(tester.view.resetPhysicalSize);

    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          authService: mockAuthService,
          apiService: mockApiService,
          mcpService: mockMcpService,
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    expect(finder, findsOneWidget);

    await tester.ensureVisible(finder);

    await tester.pumpAndSettle();

    await tester.tap(finder);

    await tester.pumpAndSettle();
  }

  Future<void> navigateBack(WidgetTester tester) async {
    await tester.pageBack();

    await tester.pumpAndSettle();
  }

  Future<void> openAiScreen(WidgetTester tester) async {
    final scrollable = find
        .descendant(of: homeScrollView, matching: find.byType(Scrollable))
        .first;

    await tester.scrollUntilVisible(
      aiSearchButton,
      150,
      scrollable: scrollable,
    );

    await tester.pumpAndSettle();

    await tapAndSettle(tester, aiSearchButton);
  }

  Future<void> verifyResponsiveProfileMenu(
    WidgetTester tester, {
    required Size screenSize,
  }) async {
    await pumpHomeScreen(tester, screenSize: screenSize);

    expect(homeScreen, findsOneWidget);

    expect(tester.takeException(), isNull);

    // Open the profile bottom sheet.

    await tapAndSettle(tester, navProfile);

    expect(profileMenu, findsOneWidget);

    expect(profileMenuTitle, findsOneWidget);

    expect(profileMenuItem, findsOneWidget);

    expect(logoutButton, findsOneWidget);

    // Verify that the menu is scrollable.

    expect(tester.widget(profileMenu), isA<SingleChildScrollView>());

    // Verify that the Profile control is accessible.

    await tester.ensureVisible(profileMenuItem);

    await tester.pumpAndSettle();

    expect(profileMenuItem.hitTestable(), findsOneWidget);

    // Verify that the Log out control is accessible.

    await tester.ensureVisible(logoutButton);

    await tester.pumpAndSettle();

    expect(logoutButton.hitTestable(), findsOneWidget);

    // Verify that no layout exceptions occurred.

    expect(tester.takeException(), isNull);

    // Dismiss the profile bottom sheet.

    Navigator.of(tester.element(profileMenu)).pop();

    await tester.pumpAndSettle();

    expect(profileMenu, findsNothing);

    expect(homeScreen, findsOneWidget);

    // Verify that opening and dismissing the menu
    // does not trigger authentication or profile requests.

    verifyNever(() => mockAuthService.signOut());

    expect(mockApiService.getCurrentUserCallCount, 0);

    expect(tester.takeException(), isNull);
  }
  // ================================================================
  // HOME SCREEN NAVIGATION TESTS
  // ================================================================

  group('HomeScreen Navigation Tests', () {
    // ==============================================================
    // NAV-001
    // ==============================================================

    testWidgets('NAV-001: Bottom navigation renders successfully', (
      tester,
    ) async {
      await pumpHomeScreen(tester);

      expect(homeScreen, findsOneWidget);

      expect(bottomNavigation, findsOneWidget);

      expect(tester.widget(bottomNavigation), isA<NavigationBar>());
    });

    // ==============================================================
    // NAV-002
    // ==============================================================

    testWidgets('NAV-002: All four navigation destinations exist', (
      tester,
    ) async {
      await pumpHomeScreen(tester);

      expect(navHome, findsOneWidget);
      expect(navBusinesses, findsOneWidget);
      expect(navAddBusiness, findsOneWidget);
      expect(navProfile, findsOneWidget);

      final navigationBar = tester.widget<NavigationBar>(bottomNavigation);

      expect(navigationBar.destinations.length, 4);

      expect(tester.widget<NavigationDestination>(navHome).label, 'Home');

      expect(
        tester.widget<NavigationDestination>(navBusinesses).label,
        'Explore',
      );

      expect(tester.widget<NavigationDestination>(navAddBusiness).label, 'Add');

      expect(tester.widget<NavigationDestination>(navProfile).label, 'Profile');
    });

    // ==============================================================
    // NAV-003
    // ==============================================================

    testWidgets('NAV-003: Home destination is selected by default', (
      tester,
    ) async {
      await pumpHomeScreen(tester);

      final navigationBar = tester.widget<NavigationBar>(bottomNavigation);

      expect(navigationBar.selectedIndex, 0);
    });

    // ==============================================================
    // NAV-004
    // ==============================================================

    testWidgets('NAV-004: Home tab remains on HomeScreen', (tester) async {
      await pumpHomeScreen(tester);

      await tapAndSettle(tester, navHome);

      expect(homeScreen, findsOneWidget);

      expect(businessListScreen, findsNothing);

      expect(addBusinessScreen, findsNothing);

      expect(profileMenu, findsNothing);

      expect(tester.widget<NavigationBar>(bottomNavigation).selectedIndex, 0);

      expect(mockApiService.getBusinessesCallCount, 1);
    });

    // ==============================================================
    // NAV-005
    // ==============================================================

    testWidgets('NAV-005: Explore opens BusinessListScreen', (tester) async {
      await pumpHomeScreen(tester);

      await tapAndSettle(tester, navBusinesses);

      expect(businessListScreen, findsOneWidget);

      expect(find.byType(BusinessListScreen), findsOneWidget);

      expect(homeScreen, findsNothing);

      final screen = tester.widget<BusinessListScreen>(
        find.byType(BusinessListScreen),
      );

      expect(screen.apiService, same(mockApiService));

      expect(mockApiService.getBusinessesCallCount, 2);
    });

    // ==============================================================
    // NAV-006
    // ==============================================================

    testWidgets('NAV-006: Back from BusinessListScreen returns home', (
      tester,
    ) async {
      await pumpHomeScreen(tester);

      await tapAndSettle(tester, navBusinesses);

      expect(businessListScreen, findsOneWidget);

      await navigateBack(tester);

      expect(homeScreen, findsOneWidget);

      expect(businessListScreen, findsNothing);

      expect(bottomNavigation, findsOneWidget);

      expect(mockApiService.getBusinessesCallCount, 2);
    });

    // ==============================================================
    // NAV-007
    // ==============================================================

    testWidgets('NAV-007: Add opens AddBusinessScreen', (tester) async {
      await pumpHomeScreen(tester);

      await tapAndSettle(tester, navAddBusiness);

      expect(addBusinessScreen, findsOneWidget);

      expect(find.byType(AddBusinessScreen), findsOneWidget);

      final screen = tester.widget<AddBusinessScreen>(
        find.byType(AddBusinessScreen),
      );

      expect(screen.apiService, same(mockApiService));

      expect(homeScreen, findsNothing);
    });

    // ==============================================================
    // NAV-008
    // ==============================================================

    testWidgets('NAV-008: Back from AddBusinessScreen returns home', (
      tester,
    ) async {
      await pumpHomeScreen(tester);

      await tapAndSettle(tester, navAddBusiness);

      expect(addBusinessScreen, findsOneWidget);

      await navigateBack(tester);

      expect(homeScreen, findsOneWidget);

      expect(addBusinessScreen, findsNothing);

      expect(bottomNavigation, findsOneWidget);
    });

    // ==============================================================
    // NAV-009
    // ==============================================================

    testWidgets('NAV-009: Profile tab opens profile menu', (tester) async {
      await pumpHomeScreen(tester);

      await tapAndSettle(tester, navProfile);

      expect(profileMenu, findsOneWidget);

      expect(profileMenuTitle, findsOneWidget);

      expect(mockApiService.getCurrentUserCallCount, 0);
    });

    // ==============================================================
    // NAV-010
    // ==============================================================

    testWidgets('NAV-010: Header profile button opens profile menu', (
      tester,
    ) async {
      await pumpHomeScreen(tester);

      await tapAndSettle(tester, homeHeaderProfileButton);

      expect(profileMenu, findsOneWidget);

      expect(profileMenuTitle, findsOneWidget);

      expect(find.text('My Account'), findsOneWidget);
    });

    // ==============================================================
    // NAV-011
    // ==============================================================

    testWidgets('NAV-011: Profile menu displays required controls', (
      tester,
    ) async {
      await pumpHomeScreen(tester);

      await tapAndSettle(tester, navProfile);

      expect(profileMenu, findsOneWidget);

      expect(profileMenuTitle, findsOneWidget);

      expect(profileMenuItem, findsOneWidget);

      expect(logoutButton, findsOneWidget);

      expect(
        find.descendant(of: profileMenu, matching: find.text('Profile')),
        findsOneWidget,
      );

      expect(
        find.descendant(of: profileMenu, matching: find.text('Log out')),
        findsOneWidget,
      );
    });

    // ==============================================================
    // NAV-012
    // ==============================================================

    testWidgets('NAV-012: Profile menu can be dismissed', (tester) async {
      await pumpHomeScreen(tester);

      await tapAndSettle(tester, navProfile);

      expect(profileMenu, findsOneWidget);

      await tester.tapAt(const Offset(20, 20));

      await tester.pumpAndSettle();

      expect(profileMenu, findsNothing);

      expect(homeScreen, findsOneWidget);

      verifyNever(() => mockAuthService.signOut());
    });

    // ==============================================================
    // NAV-013
    // ==============================================================

    testWidgets('NAV-013: Profile menu opens ProfileScreen', (tester) async {
      await pumpHomeScreen(tester);

      await tapAndSettle(tester, navProfile);

      await tapAndSettle(tester, profileMenuItem);

      expect(profileScreen, findsOneWidget);

      expect(find.byType(ProfileScreen), findsOneWidget);

      expect(profileMenu, findsNothing);

      final screen = tester.widget<ProfileScreen>(find.byType(ProfileScreen));

      expect(screen.apiService, same(mockApiService));

      expect(screen.authService, same(mockAuthService));

      expect(mockApiService.getCurrentUserCallCount, 1);

      verify(() => mockAuthService.getUserAttributes()).called(1);

      expect(find.byKey(const Key('profileName')), findsOneWidget);

      expect(
        find.descendant(
          of: find.byKey(const Key('profileHeader')),
          matching: find.text('Test Cognito User'),
        ),
        findsOneWidget,
      );
    });

    // ==============================================================
    // NAV-014
    // ==============================================================

    testWidgets('NAV-014: Category See all opens BusinessListScreen', (
      tester,
    ) async {
      await pumpHomeScreen(tester);

      await tapAndSettle(tester, categorySeeAllButton);

      expect(businessListScreen, findsOneWidget);

      expect(find.byType(BusinessListScreen), findsOneWidget);

      expect(mockApiService.getBusinessesCallCount, 2);
    });

    // ==============================================================
    // NAV-015
    // ==============================================================

    testWidgets('NAV-015: AI search button opens McpDemoScreen', (
      tester,
    ) async {
      await pumpHomeScreen(tester);

      await openAiScreen(tester);

      expect(mcpDemoScreen, findsOneWidget);

      expect(find.byType(McpDemoScreen), findsOneWidget);

      final screen = tester.widget<McpDemoScreen>(find.byType(McpDemoScreen));

      expect(screen.mcpService, same(mockMcpService));

      expect(find.byKey(const Key('mcpConnectButton')), findsOneWidget);

      verifyNever(() => mockMcpService.initialize());

      verifyNever(() => mockMcpService.listTools());
    });

    // ==============================================================
    // NAV-016
    // ==============================================================

    testWidgets('NAV-016: Back from McpDemoScreen returns home', (
      tester,
    ) async {
      await pumpHomeScreen(tester);

      await openAiScreen(tester);

      expect(mcpDemoScreen, findsOneWidget);

      await navigateBack(tester);

      expect(homeScreen, findsOneWidget);

      expect(mcpDemoScreen, findsNothing);

      expect(bottomNavigation, findsOneWidget);
    });

    // ==============================================================
    // NAV-017
    // ==============================================================

    testWidgets('NAV-017: Repeated navigation works correctly', (tester) async {
      await pumpHomeScreen(tester);

      for (int i = 0; i < 3; i++) {
        // EXPLORE

        await tapAndSettle(tester, navBusinesses);

        expect(businessListScreen, findsOneWidget);

        await navigateBack(tester);

        expect(homeScreen, findsOneWidget);

        // ADD BUSINESS

        await tapAndSettle(tester, navAddBusiness);

        expect(addBusinessScreen, findsOneWidget);

        await navigateBack(tester);

        expect(homeScreen, findsOneWidget);

        // PROFILE MENU

        await tapAndSettle(tester, navProfile);

        expect(profileMenu, findsOneWidget);

        await tester.tapAt(const Offset(20, 20));

        await tester.pumpAndSettle();

        expect(profileMenu, findsNothing);

        expect(homeScreen, findsOneWidget);
      }

      await tapAndSettle(tester, navHome);

      expect(tester.widget<NavigationBar>(bottomNavigation).selectedIndex, 0);

      // One initial HomeScreen request and
      // three BusinessListScreen requests.

      expect(mockApiService.getBusinessesCallCount, 4);

      expect(mockApiService.getCurrentUserCallCount, 0);

      verifyNever(() => mockAuthService.signOut());

      expect(tester.takeException(), isNull);
    });

    // ==============================================================
    // NAV-018
    // ==============================================================

    testWidgets('NAV-018: Profile menu renders on narrow mobile screen', (
      tester,
    ) async {
      await verifyResponsiveProfileMenu(
        tester,
        screenSize: const Size(320, 640),
      );
    });

    // ==============================================================
    // NAV-019
    // ==============================================================

    testWidgets('NAV-019: Profile menu renders on landscape mobile screen', (
      tester,
    ) async {
      await verifyResponsiveProfileMenu(
        tester,
        screenSize: const Size(640, 320),
      );
    });

    // ==============================================================
    // NAV-020
    // ==============================================================

    testWidgets('NAV-020: Profile menu renders on tablet screen', (
      tester,
    ) async {
      await verifyResponsiveProfileMenu(
        tester,
        screenSize: const Size(768, 1024),
      );
    });
  });
}
