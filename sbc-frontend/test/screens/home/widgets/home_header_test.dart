import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sahyadri_bconnect/screens/home/widgets/home_header.dart';

void main() {
  // ================================================================
  // WIDGET FINDERS
  // ================================================================

  final homeHeader = find.byKey(const Key('homeHeader'));

  final welcomeText = find.byKey(const Key('homeHeaderWelcomeText'));

  final headerTitle = find.byKey(const Key('homeHeaderTitle'));

  final profileButton = find.byKey(const Key('homeHeaderProfileButton'));

  // ================================================================
  // TEST HELPER
  // ================================================================

  Future<void> pumpHomeHeader(
    WidgetTester tester, {
    VoidCallback? onProfileTap,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: HomeHeader(onProfileTap: onProfileTap ?? () {}),
          ),
        ),
      ),
    );
  }

  // ================================================================
  // HOME HEADER TESTS
  // ================================================================

  group('HomeHeader Tests', () {
    // HDR-001: Verify header rendering

    testWidgets('HDR-001: HomeHeader renders successfully', (
      WidgetTester tester,
    ) async {
      await pumpHomeHeader(tester);

      expect(homeHeader, findsOneWidget);
    });

    // HDR-002: Verify welcome message

    testWidgets('HDR-002: HomeHeader displays welcome message', (
      WidgetTester tester,
    ) async {
      await pumpHomeHeader(tester);

      expect(welcomeText, findsOneWidget);

      final text = tester.widget<Text>(welcomeText);

      expect(text.data, 'Namaskar !');
    });

    // HDR-003: Verify header title

    testWidgets('HDR-003: HomeHeader displays correct title', (
      WidgetTester tester,
    ) async {
      await pumpHomeHeader(tester);

      expect(headerTitle, findsOneWidget);

      final text = tester.widget<Text>(headerTitle);

      expect(text.data, 'Discover Local Businesses');
    });

    // HDR-004: Verify profile button

    testWidgets('HDR-004: HomeHeader displays profile button', (
      WidgetTester tester,
    ) async {
      await pumpHomeHeader(tester);

      expect(profileButton, findsOneWidget);

      expect(
        find.descendant(
          of: profileButton,
          matching: find.byIcon(Icons.person_outline),
        ),
        findsOneWidget,
      );
    });

    // HDR-005: Verify profile callback

    testWidgets('HDR-005: Profile button invokes callback once', (
      WidgetTester tester,
    ) async {
      int callbackCount = 0;

      await pumpHomeHeader(
        tester,
        onProfileTap: () {
          callbackCount++;
        },
      );

      expect(callbackCount, 0);

      await tester.tap(profileButton);
      await tester.pumpAndSettle();

      expect(callbackCount, 1);
    });

    // HDR-006: Verify repeated profile interaction

    testWidgets('HDR-006: Profile button handles repeated taps', (
      WidgetTester tester,
    ) async {
      int callbackCount = 0;

      await pumpHomeHeader(
        tester,
        onProfileTap: () {
          callbackCount++;
        },
      );

      await tester.tap(profileButton);
      await tester.pumpAndSettle();

      await tester.tap(profileButton);
      await tester.pumpAndSettle();

      await tester.tap(profileButton);
      await tester.pumpAndSettle();

      expect(callbackCount, 3);
    });

    // HDR-007: Verify mobile layout

    testWidgets('HDR-007: HomeHeader renders on narrow mobile screen', (
      WidgetTester tester,
    ) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(320, 640);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await pumpHomeHeader(tester);

      expect(homeHeader, findsOneWidget);
      expect(welcomeText, findsOneWidget);
      expect(headerTitle, findsOneWidget);
      expect(profileButton, findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    // HDR-008: Verify tablet layout

    testWidgets('HDR-008: HomeHeader renders on tablet screen', (
      WidgetTester tester,
    ) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(768, 1024);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await pumpHomeHeader(tester);

      expect(homeHeader, findsOneWidget);
      expect(welcomeText, findsOneWidget);
      expect(headerTitle, findsOneWidget);
      expect(profileButton, findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
