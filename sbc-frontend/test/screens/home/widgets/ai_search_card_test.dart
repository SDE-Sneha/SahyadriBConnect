import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sahyadri_bconnect/screens/home/widgets/ai_search_card.dart';

void main() {
  // ================================================================
  // WIDGET FINDERS
  // ================================================================

  final aiSearchCard = find.byKey(const Key('aiSearchCard'));

  final aiSearchIcon = find.byKey(const Key('aiSearchIcon'));

  final aiSearchTitle = find.byKey(const Key('aiSearchTitle'));

  final aiSearchDescription = find.byKey(const Key('aiSearchDescription'));

  final aiSearchButton = find.byKey(const Key('aiSearchButton'));

  final aiSearchArrowIcon = find.byKey(const Key('aiSearchArrowIcon'));

  // ================================================================
  // TEST HELPERS
  // ================================================================

  Future<void> pumpAiSearchCard(
    WidgetTester tester, {
    VoidCallback? onTap,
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
            child: AiSearchCard(onTap: onTap ?? () {}),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  void expectAllWidgetKeys() {
    expect(aiSearchCard, findsOneWidget);
    expect(aiSearchIcon, findsOneWidget);
    expect(aiSearchTitle, findsOneWidget);
    expect(aiSearchDescription, findsOneWidget);
    expect(aiSearchButton, findsOneWidget);
    expect(aiSearchArrowIcon, findsOneWidget);
  }

  // ================================================================
  // AI SEARCH CARD TESTS
  // ================================================================

  group('AiSearchCard Tests', () {
    // ==============================================================
    // BASIC RENDERING
    // ==============================================================

    testWidgets('AIC-001: AiSearchCard renders successfully', (tester) async {
      await pumpAiSearchCard(tester);

      expect(find.byType(AiSearchCard), findsOneWidget);

      expect(aiSearchCard, findsOneWidget);

      expect(tester.widget(aiSearchCard), isA<Card>());
    });

    testWidgets('AIC-002: Displays correct title', (tester) async {
      await pumpAiSearchCard(tester);

      expect(aiSearchTitle, findsOneWidget);

      final title = tester.widget<Text>(aiSearchTitle);

      expect(title.data, 'Ask BConnect AI');

      expect(find.text('Ask BConnect AI'), findsOneWidget);
    });

    testWidgets('AIC-003: Displays correct description', (tester) async {
      await pumpAiSearchCard(tester);

      expect(aiSearchDescription, findsOneWidget);

      final description = tester.widget<Text>(aiSearchDescription);

      expect(description.data, 'Find businesses using natural language');
    });

    // ==============================================================
    // ICONS
    // ==============================================================

    testWidgets('AIC-004: Displays expected AI and arrow icons', (
      tester,
    ) async {
      await pumpAiSearchCard(tester);

      expect(aiSearchIcon, findsOneWidget);
      expect(aiSearchArrowIcon, findsOneWidget);

      final sparkleIcon = tester.widget<Icon>(aiSearchIcon);

      final arrowIcon = tester.widget<Icon>(aiSearchArrowIcon);

      expect(sparkleIcon.icon, Icons.auto_awesome);

      expect(arrowIcon.icon, Icons.arrow_forward);

      expect(
        find.descendant(of: aiSearchButton, matching: aiSearchArrowIcon),
        findsOneWidget,
      );
    });

    // ==============================================================
    // USER INTERACTION
    // ==============================================================

    testWidgets('AIC-005: Forward button invokes callback once', (
      tester,
    ) async {
      int tapCount = 0;

      await pumpAiSearchCard(
        tester,
        onTap: () {
          tapCount++;
        },
      );

      expect(aiSearchButton, findsOneWidget);

      expect(tester.widget(aiSearchButton), isA<IconButton>());

      expect(tapCount, 0);

      await tester.tap(aiSearchButton);
      await tester.pumpAndSettle();

      expect(tapCount, 1);
    });

    testWidgets('AIC-006: Repeated taps invoke callback correctly', (
      tester,
    ) async {
      int tapCount = 0;

      await pumpAiSearchCard(
        tester,
        onTap: () {
          tapCount++;
        },
      );

      for (int index = 0; index < 3; index++) {
        await tester.tap(aiSearchButton);
        await tester.pumpAndSettle();
      }

      expect(tapCount, 3);
    });

    // ==============================================================
    // STABLE WIDGET KEYS
    // ==============================================================

    testWidgets('AIC-007: All stable widget keys are available', (
      tester,
    ) async {
      await pumpAiSearchCard(tester);

      expectAllWidgetKeys();
    });

    // ==============================================================
    // RESPONSIVE LAYOUT
    // ==============================================================

    testWidgets('AIC-008: AiSearchCard renders on narrow mobile screen', (
      tester,
    ) async {
      await pumpAiSearchCard(tester, screenSize: const Size(320, 640));

      expectAllWidgetKeys();

      expect(aiSearchButton.hitTestable(), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('AIC-009: AiSearchCard renders on tablet screen', (
      tester,
    ) async {
      await pumpAiSearchCard(tester, screenSize: const Size(768, 1024));

      expectAllWidgetKeys();

      expect(aiSearchButton.hitTestable(), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    // ==============================================================
    // EXISTING INTERACTION CONTRACT
    // ==============================================================

    testWidgets('AIC-010: Card content does not invoke callback', (
      tester,
    ) async {
      int tapCount = 0;

      await pumpAiSearchCard(
        tester,
        onTap: () {
          tapCount++;
        },
      );

      // Title is not an interactive control.
      await tester.tap(aiSearchTitle);
      await tester.pumpAndSettle();

      expect(tapCount, 0);

      // Description is not an interactive control.
      await tester.tap(aiSearchDescription);
      await tester.pumpAndSettle();

      expect(tapCount, 0);

      // AI sparkle icon is not interactive.
      await tester.tap(aiSearchIcon);
      await tester.pumpAndSettle();

      expect(tapCount, 0);

      // Forward button is the interactive control.
      await tester.tap(aiSearchButton);
      await tester.pumpAndSettle();

      expect(tapCount, 1);

      expect(tester.takeException(), isNull);
    });
  });
}
