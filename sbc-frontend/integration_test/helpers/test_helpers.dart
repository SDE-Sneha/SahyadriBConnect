import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_config.dart';

class TestHelpers {
  TestHelpers._();

  // ================================================================
  // WIDGET FINDER
  // ================================================================

  static Finder byKey(String key) {
    return find.byKey(ValueKey<String>(key));
  }

  // ================================================================
  // WAIT FOR WIDGET
  // ================================================================

  static Future<void> waitForWidget(
    WidgetTester tester,
    Finder finder, {
    Duration timeout = TestConfig.defaultTimeout,
  }) async {
    final stopwatch = Stopwatch()..start();

    while (stopwatch.elapsed < timeout) {
      if (finder.evaluate().isNotEmpty) {
        return;
      }

      await tester.pump(TestConfig.pollingInterval);
    }

    throw TestFailure(
      'Timed out waiting for widget: $finder '
      'after ${timeout.inSeconds} seconds.',
    );
  }

  // ================================================================
  // WAIT FOR WIDGET TO DISAPPEAR
  // ================================================================

  static Future<void> waitForWidgetToDisappear(
    WidgetTester tester,
    Finder finder, {
    Duration timeout = TestConfig.defaultTimeout,
  }) async {
    final stopwatch = Stopwatch()..start();

    while (stopwatch.elapsed < timeout) {
      if (finder.evaluate().isEmpty) {
        return;
      }

      await tester.pump(TestConfig.pollingInterval);
    }

    throw TestFailure(
      'Widget did not disappear: $finder '
      'after ${timeout.inSeconds} seconds.',
    );
  }

  // ================================================================
  // WAIT FOR INTERACTIVE WIDGET
  // ================================================================

  static Future<void> waitForHitTestableWidget(
    WidgetTester tester,
    Finder finder, {
    Duration timeout = TestConfig.defaultTimeout,
  }) async {
    await waitForWidget(tester, finder.hitTestable(), timeout: timeout);
  }

  // ================================================================
  // TAP WIDGET
  // ================================================================

  static Future<void> tapWidget(
    WidgetTester tester,
    Finder finder, {
    Duration timeout = TestConfig.defaultTimeout,
  }) async {
    await waitForWidget(tester, finder, timeout: timeout);

    expect(finder, findsOneWidget);

    await tester.ensureVisible(finder);

    await tester.pump(const Duration(milliseconds: 300));

    await waitForHitTestableWidget(tester, finder, timeout: timeout);

    await tester.tap(finder);

    await tester.pump(const Duration(milliseconds: 300));
  }

  // ================================================================
  // TAP WIDGET BY KEY
  // ================================================================

  static Future<void> tapByKey(
    WidgetTester tester,
    String key, {
    Duration timeout = TestConfig.defaultTimeout,
  }) async {
    await tapWidget(tester, byKey(key), timeout: timeout);
  }

  // ================================================================
  // ENTER TEXT
  // ================================================================

  static Future<void> enterText(
    WidgetTester tester,
    Finder finder,
    String value, {
    Duration timeout = TestConfig.defaultTimeout,
  }) async {
    await waitForWidget(tester, finder, timeout: timeout);

    expect(finder, findsOneWidget);

    await tester.ensureVisible(finder);

    await tester.pump();

    await tester.enterText(finder, value);

    await tester.pump();
  }

  // ================================================================
  // ENTER TEXT BY KEY
  // ================================================================

  static Future<void> enterTextByKey(
    WidgetTester tester,
    String key,
    String value, {
    Duration timeout = TestConfig.defaultTimeout,
  }) async {
    await enterText(tester, byKey(key), value, timeout: timeout);
  }

  // ================================================================
  // DISMISS KEYBOARD
  // ================================================================

  static Future<void> dismissKeyboard(WidgetTester tester) async {
    FocusManager.instance.primaryFocus?.unfocus();

    await tester.pump(const Duration(milliseconds: 300));
  }

  // ================================================================
  // SCROLL UNTIL WIDGET IS VISIBLE
  // ================================================================

  static Future<void> scrollToWidget(
    WidgetTester tester,
    Finder target, {
    required Finder scrollable,
    double delta = 200,
    int maxScrolls = 30,
  }) async {
    expect(scrollable, findsOneWidget);

    await tester.scrollUntilVisible(
      target,
      delta,
      scrollable: scrollable,
      maxScrolls: maxScrolls,
    );

    await tester.pump(const Duration(milliseconds: 300));

    expect(target.hitTestable(), findsOneWidget);
  }

  // ================================================================
  // VERIFY SCREEN
  // ================================================================

  static Future<void> expectScreen(
    WidgetTester tester,
    String screenKey, {
    Duration timeout = TestConfig.defaultTimeout,
  }) async {
    final finder = byKey(screenKey);

    await waitForWidget(tester, finder, timeout: timeout);

    expect(finder, findsOneWidget);
  }

  // ================================================================
  // NAVIGATE BACK
  // ================================================================
  static Future<void> navigateBack(
    WidgetTester tester, {
    String? screenKey,
  }) async {
    if (screenKey == null) {
      // Preserve compatibility with existing tests.
      await tester.pageBack();

      await tester.pump(const Duration(milliseconds: 500));

      return;
    }

    final screenFinder = byKey(screenKey);

    await waitForWidget(tester, screenFinder);

    expect(
      screenFinder,
      findsOneWidget,
      reason: 'Expected current screen: $screenKey',
    );

    final backButton = find.descendant(
      of: screenFinder,
      matching: find.byType(BackButton),
    );

    await waitForHitTestableWidget(tester, backButton);

    expect(
      backButton.hitTestable(),
      findsOneWidget,
      reason:
          'Expected one accessible back button '
          'inside $screenKey.',
    );

    await tester.tap(backButton.hitTestable());

    await tester.pump(const Duration(milliseconds: 500));
  }

  // ================================================================
  // VERIFY NO FRAMEWORK EXCEPTIONS
  // ================================================================

  static void expectNoExceptions(WidgetTester tester) {
    expect(
      tester.takeException(),
      isNull,
      reason: 'Unexpected Flutter framework exception.',
    );
  }
}
