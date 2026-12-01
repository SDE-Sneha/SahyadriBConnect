import 'dart:async';

import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sahyadri_bconnect/screens/home/home_screen.dart';
import 'package:sahyadri_bconnect/screens/auth/login_screen.dart';

import '../../fixtures/business_fixtures.dart';
import '../../fixtures/user_fixtures.dart';

import '../../mocks/mock_auth_service.dart';
import '../../mocks/mock_api_service.dart';
import '../../mocks/mock_mcp_service.dart';

void main() {
  late MockAuthService mockAuthService;
  late MockApiService mockApiService;
  late MockMcpService mockMcpService;

  // ================================================================
  // WIDGET FINDERS
  // ================================================================

  final homeScreen = find.byKey(const Key('homeScreen'));

  final loginScreen = find.byKey(const Key('loginScreen'));

  final navProfile = find.byKey(const Key('navProfile'));

  final profileMenu = find.byKey(const Key('profileMenu'));

  final logoutButton = find.byKey(const Key('logoutButton'));

  final logoutLoadingIndicator = find.byKey(
    const Key('logoutLoadingIndicator'),
  );

  final replacementScreen = find.byKey(const Key('replacementScreen'));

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

    when(() => mockAuthService.signOut()).thenAnswer((_) async {});

    when(() => mockAuthService.getUserAttributes())
        .thenAnswer((_) async => UserFixtures.cognitoAttributes);
  });

  // ================================================================
  // REUSABLE TEST HELPERS
  // ================================================================

  Widget buildHomeScreen() {
    return HomeScreen(
      authService: mockAuthService,
      apiService: mockApiService,
      mcpService: mockMcpService,
    );
  }

  Future<void> pumpHomeScreen(
    WidgetTester tester, {
    bool includePreviousRoute = false,
  }) async {
    tester.view.devicePixelRatio = 1.0;

    tester.view.physicalSize = const Size(800, 1000);

    addTearDown(tester.view.resetPhysicalSize);

    addTearDown(tester.view.resetDevicePixelRatio);

    if (includePreviousRoute) {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: Text('Previous Route'))),
      );

      final navigator = tester.state<NavigatorState>(find.byType(Navigator));

      navigator.push(MaterialPageRoute(builder: (_) => buildHomeScreen()));
    } else {
      await tester.pumpWidget(MaterialApp(home: buildHomeScreen()));
    }

    await tester.pumpAndSettle();

    expect(homeScreen, findsOneWidget);
  }

  Future<void> openProfileMenu(
    WidgetTester tester, {
    bool logoutPending = false,
  }) async {
    await tester.ensureVisible(navProfile);

    await tester.tap(navProfile);

    if (logoutPending) {
      // Avoid pumpAndSettle while the circular
      // progress indicator is continuously animating.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    } else {
      await tester.pumpAndSettle();
    }

    expect(profileMenu, findsOneWidget);

    expect(logoutButton, findsOneWidget);

    await tester.ensureVisible(logoutButton);

    await tester.pump();
  }

  Future<void> tapLogout(
    WidgetTester tester, {
    bool waitForCompletion = true,
  }) async {
    expect(logoutButton, findsOneWidget);

    await tester.ensureVisible(logoutButton);

    await tester.tap(logoutButton);

    await tester.pump();

    if (waitForCompletion) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  Future<void> startLogout(
    WidgetTester tester, {
    bool waitForCompletion = true,
  }) async {
    await openProfileMenu(tester);

    await tapLogout(tester, waitForCompletion: waitForCompletion);
  }

  Future<void> disposeHomeScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        key: Key('replacementApp'),
        home: Scaffold(
          key: Key('replacementScreen'),
          body: Text('Replacement Screen'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(replacementScreen, findsOneWidget);

    expect(homeScreen, findsNothing);
  }

  // ================================================================
  // HOME SCREEN LOGOUT TESTS
  // ================================================================

  group('HomeScreen Logout Tests', () {
    // ==============================================================
    // LGT-001: LOGOUT BUTTON DISPLAY
    // ==============================================================

    testWidgets('LGT-001: Profile menu displays logout button', (tester) async {
      await pumpHomeScreen(tester);

      await openProfileMenu(tester);

      expect(logoutButton, findsOneWidget);

      expect(
        find.descendant(of: profileMenu, matching: find.text('Log out')),
        findsOneWidget,
      );

      expect(tester.widget<ListTile>(logoutButton).onTap, isNotNull);

      expect(logoutLoadingIndicator, findsNothing);

      verifyNever(() => mockAuthService.signOut());
    });

    // ==============================================================
    // LGT-002: SIGN OUT CALLED EXACTLY ONCE
    // ==============================================================

    testWidgets('LGT-002: Logout calls AuthService signOut once', (
      tester,
    ) async {
      await pumpHomeScreen(tester);

      await startLogout(tester);

      verify(() => mockAuthService.signOut()).called(1);

      expect(profileMenu, findsNothing);

      expect(tester.takeException(), isNull);
    });

    // ==============================================================
    // LGT-003: SUCCESSFUL LOGOUT
    // ==============================================================

    testWidgets('LGT-003: Successful logout opens LoginScreen', (tester) async {
      await pumpHomeScreen(tester);

      await startLogout(tester);

      expect(loginScreen, findsOneWidget);

      expect(find.byType(LoginScreen), findsOneWidget);

      expect(homeScreen, findsNothing);

      expect(profileMenu, findsNothing);

      verify(() => mockAuthService.signOut()).called(1);
    });

    // ==============================================================
    // LGT-004: NAVIGATION STACK CLEARED
    // ==============================================================

    testWidgets('LGT-004: Logout clears previous navigation routes', (
      tester,
    ) async {
      await pumpHomeScreen(tester, includePreviousRoute: true);

      final navigatorBeforeLogout = tester.state<NavigatorState>(
        find.byType(Navigator),
      );

      expect(navigatorBeforeLogout.canPop(), isTrue);

      await startLogout(tester);

      expect(loginScreen, findsOneWidget);

      final navigatorAfterLogout = tester.state<NavigatorState>(
        find.byType(Navigator),
      );

      expect(navigatorAfterLogout.canPop(), isFalse);

      expect(find.byType(HomeScreen, skipOffstage: false), findsNothing);

      expect(find.text('Previous Route', skipOffstage: false), findsNothing);

      verify(() => mockAuthService.signOut()).called(1);
    });

    // ==============================================================
    // LGT-005: COGNITO AUTHENTICATION EXCEPTION
    // ==============================================================

    testWidgets('LGT-005: Logout displays Cognito authentication error', (
      tester,
    ) async {
      when(() => mockAuthService.signOut()).thenAnswer((_) async {
        throw const AuthNotAuthorizedException(
          'Authentication session is invalid.',
        );
      });

      await pumpHomeScreen(tester);

      await startLogout(tester);

      expect(find.text('Authentication session is invalid.'), findsOneWidget);

      expect(homeScreen, findsOneWidget);

      expect(loginScreen, findsNothing);

      expect(profileMenu, findsNothing);

      verify(() => mockAuthService.signOut()).called(1);

      await openProfileMenu(tester);

      expect(tester.widget<ListTile>(logoutButton).onTap, isNotNull);

      expect(logoutLoadingIndicator, findsNothing);
    });

    // ==============================================================
    // LGT-006: UNEXPECTED EXCEPTION
    // ==============================================================

    testWidgets('LGT-006: Logout handles unexpected exception', (tester) async {
      when(() => mockAuthService.signOut()).thenAnswer((_) async {
        throw Exception('Authentication service unavailable');
      });

      await pumpHomeScreen(tester);

      await startLogout(tester);

      expect(find.text('Unable to log out. Please try again.'), findsOneWidget);

      expect(homeScreen, findsOneWidget);

      expect(loginScreen, findsNothing);

      verify(() => mockAuthService.signOut()).called(1);

      expect(tester.takeException(), isNull);
    });

    // ==============================================================
    // LGT-007: RETRY AFTER FAILURE
    // ==============================================================

    testWidgets('LGT-007: User can retry logout after failure', (tester) async {
      int logoutAttempts = 0;

      when(() => mockAuthService.signOut()).thenAnswer((_) async {
        logoutAttempts++;

        if (logoutAttempts == 1) {
          throw Exception('Temporary authentication failure');
        }
      });

      await pumpHomeScreen(tester);

      // First attempt fails.
      await startLogout(tester);

      expect(homeScreen, findsOneWidget);

      expect(find.text('Unable to log out. Please try again.'), findsOneWidget);

      // Second attempt succeeds.
      await startLogout(tester);

      expect(loginScreen, findsOneWidget);

      expect(homeScreen, findsNothing);

      expect(logoutAttempts, 2);

      verify(() => mockAuthService.signOut()).called(2);

      expect(tester.takeException(), isNull);
    });

    // ==============================================================
    // LGT-008: LOADING AND DUPLICATE REQUEST PREVENTION
    // ==============================================================

    testWidgets('LGT-008: Logout prevents duplicate requests', (tester) async {
      final completer = Completer<void>();

      when(() => mockAuthService.signOut()).thenAnswer((_) => completer.future);

      await pumpHomeScreen(tester);

      await startLogout(tester, waitForCompletion: false);

      expect(homeScreen, findsOneWidget);

      expect(loginScreen, findsNothing);

      expect(profileMenu, findsNothing);

      // Reopen the profile menu while logout
      // is still in progress.
      await openProfileMenu(tester, logoutPending: true);

      expect(logoutLoadingIndicator, findsOneWidget);

      expect(tester.widget<ListTile>(logoutButton).onTap, isNull);

      // Attempt duplicate logout.
      await tester.tap(logoutButton, warnIfMissed: false);

      await tester.pump();

      // Dismiss the reopened profile menu.
      Navigator.of(tester.element(profileMenu)).pop();

      await tester.pump();

      await tester.pump(const Duration(milliseconds: 500));

      // Complete the original logout request.
      completer.complete();

      await tester.pumpAndSettle();

      expect(loginScreen, findsOneWidget);

      expect(homeScreen, findsNothing);

      verify(() => mockAuthService.signOut()).called(1);

      expect(tester.takeException(), isNull);
    });

    // ==============================================================
    // LGT-009: SUCCESS AFTER WIDGET DISPOSAL
    // ==============================================================

    testWidgets('LGT-009: Logout success after disposal is safe', (
      tester,
    ) async {
      final completer = Completer<void>();

      when(() => mockAuthService.signOut()).thenAnswer((_) => completer.future);

      await pumpHomeScreen(tester);

      await startLogout(tester, waitForCompletion: false);

      // Dispose HomeScreen before logout completes.
      await disposeHomeScreen(tester);

      completer.complete();

      await tester.pumpAndSettle();

      expect(replacementScreen, findsOneWidget);

      expect(loginScreen, findsNothing);

      expect(homeScreen, findsNothing);

      expect(tester.takeException(), isNull);

      verify(() => mockAuthService.signOut()).called(1);
    });

    // ==============================================================
    // LGT-010: FAILURE AFTER WIDGET DISPOSAL
    // ==============================================================

    testWidgets('LGT-010: Logout failure after disposal is safe', (
      tester,
    ) async {
      final completer = Completer<void>();

      when(() => mockAuthService.signOut()).thenAnswer((_) => completer.future);

      await pumpHomeScreen(tester);

      await startLogout(tester, waitForCompletion: false);

      // Dispose HomeScreen before logout fails.
      await disposeHomeScreen(tester);

      completer.completeError(Exception('Delayed logout failure'));

      await tester.pumpAndSettle();

      expect(replacementScreen, findsOneWidget);

      expect(homeScreen, findsNothing);

      expect(loginScreen, findsNothing);

      expect(find.text('Unable to log out. Please try again.'), findsNothing);

      expect(tester.takeException(), isNull);

      verify(() => mockAuthService.signOut()).called(1);
    });
  });
}
