import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sahyadri_bconnect/config/backend_config.dart';

import '../helpers/auth_helper.dart';
import '../helpers/business_test_helper.dart';
import '../helpers/test_config.dart';
import '../helpers/test_helpers.dart';

const _textFields = {
  'name': 'addBusinessNameField',
  'description': 'addBusinessDescriptionField',
  'city': 'addBusinessCityField',
  'province': 'addBusinessProvinceField',
  'phone': 'addBusinessPhoneField',
  'email': 'addBusinessEmailField',
  'website': 'addBusinessWebsiteField',
};

Finder _key(String value) => TestHelpers.byKey(value);

void _pass(String checkpoint, String detail) {
  debugPrint('PASS: INT-CRUD-$checkpoint $detail');
}

Future<void> _enterField(
  WidgetTester tester,
  String fieldKey,
  String value,
) async {
  final field = _key(fieldKey);
  await TestHelpers.tapWidget(tester, field);

  final editableFinder = find.descendant(
    of: field,
    matching: find.byType(EditableText),
  );
  expect(editableFinder, findsOneWidget);

  final editable = tester.widget<EditableText>(editableFinder);
  expect(editable.focusNode.hasFocus, isTrue, reason: 'Focus for $fieldKey');

  await tester.enterText(editableFinder, value);
  await tester.pump();
  expect(editable.controller.text, value, reason: 'Text entry for $fieldKey');

  await TestHelpers.dismissKeyboard(tester);
  expect(
    editable.controller.text,
    value,
    reason: 'Retained text for $fieldKey',
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Real Business CRUD Integration Tests', () {
    testWidgets(
      'INT-CRUD-001 to INT-CRUD-026: Complete business CRUD integration flow',
      (WidgetTester tester) async {
        var loginAttempted = false;
        var submissionAttempted = false;
        var flowFailed = false;
        final cleanupFailures = <String>[];

        Future<void> cleanUp(
          String label,
          Future<void> Function() action,
        ) async {
          try {
            await action();
          } catch (error) {
            final failure = '$label (${error.runtimeType})';
            cleanupFailures.add(failure);
            debugPrint('Business CRUD cleanup failed: $failure');
          }
        }

        try {
          BusinessTestHelper.validateLocalBackend();
          expect(
            Uri.parse('${BackendConfig.baseUrl}/api/businesses'),
            Uri.parse(TestConfig.backendBaseUrl)
                .replace(pathSegments: ['api', 'businesses']),
            reason:
                'The app and REST helpers must use the same local endpoint.',
          );
          TestConfig.validateCredentials();

          loginAttempted = true;
          await AuthHelper.launchAndLogin(tester);
          expect(_key('homeScreen'), findsOneWidget);
          _pass('001', 'Authenticated through Cognito.');

          // The live integration binding supports real I/O. Keep helper
          // failures in this test's error path by awaiting them directly.
          final baseline = await BusinessTestHelper.captureBaseline();
          _pass(
            '002',
            'Captured isolated baseline: ${baseline.keys.join(', ')}.',
          );

          await TestHelpers.tapByKey(tester, 'navAddBusiness');
          await TestHelpers.expectScreen(tester, 'addBusinessScreen');
          _pass('003', 'Opened AddBusinessScreen.');

          final category = _key('addBusinessCategoryDropdown');
          final submit = _key('addBusinessSubmitButton');
          for (final fieldKey in _textFields.values) {
            expect(
              tester.widget<TextFormField>(_key(fieldKey)).enabled,
              isTrue,
            );
          }
          expect(
            tester.widget<DropdownButtonFormField<String>>(category).onChanged,
            isNotNull,
          );
          expect(tester.widget<ElevatedButton>(submit).onPressed, isNotNull);
          _pass('004', 'Verified form controls.');

          // Province starts at BC, so explicitly clear it for validation.
          await _enterField(tester, _textFields['province']!, '');
          await TestHelpers.tapWidget(tester, submit);
          _pass('005', 'Submitted with empty required fields.');

          const requiredMessages = {
            'name': 'Business Name is required',
            'city': 'City is required',
            'province': 'Province is required',
          };
          for (final entry in requiredMessages.entries) {
            final field = _key(_textFields[entry.key]!);
            expect(
              tester.state<FormFieldState<String>>(field).errorText,
              entry.value,
            );
            expect(
              find.descendant(of: field, matching: find.text(entry.value)),
              findsOneWidget,
            );
          }
          expect(_key('addBusinessSuccessDialog'), findsNothing);
          _pass('006', 'Verified inline required-field validation messages.');

          final name = BusinessTestHelper.generateTestBusinessName();
          final data = BusinessTestHelper.createBusinessData(name);
          for (final entry in _textFields.entries) {
            await _enterField(tester, entry.value, data[entry.key] as String);
          }
          _pass('007', 'Entered test record $name.');

          // Category validation runs after the text-field validators succeed.
          await TestHelpers.tapWidget(tester, submit);
          expect(
            find.descendant(
              of: _key('addBusinessMessageSnackBar'),
              matching: find.text('Please select a category.'),
            ),
            findsOneWidget,
          );

          await TestHelpers.tapWidget(tester, category);

          // Allow the dropdown overlay animation to complete.
          await tester.pump(const Duration(milliseconds: 500));

          // Locate the visible category option.
          final foodOption = find.text('Food').hitTestable();

          await TestHelpers.waitForWidget(
            tester,
            foodOption,
            timeout: TestConfig.defaultTimeout,
          );

          expect(foodOption, findsOneWidget);

          await tester.tap(foodOption);

          await tester.pump(const Duration(milliseconds: 500));

          // Verify the actual selected form value.
          expect(tester.state<FormFieldState<String>>(category).value, 'Food');

          _pass('008', 'Verified the category prompt and selected Food.');

          submissionAttempted = true;
          await TestHelpers.tapWidget(tester, submit);
          _pass('009', 'Submitted the populated form.');

          final success = _key('addBusinessSuccessDialog');
          await TestHelpers.waitForWidget(
            tester,
            success,
            timeout: TestConfig.apiTimeout,
          );
          expect(
            find.descendant(of: success, matching: find.text('Submitted')),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: success,
              matching: find.textContaining('submitted successfully'),
            ),
            findsOneWidget,
          );
          _pass('010', 'Verified the submission confirmation.');

          await TestHelpers.tapByKey(tester, 'addBusinessSuccessDoneButton');
          await TestHelpers.expectScreen(tester, 'homeScreen');
          await TestHelpers.waitForWidgetToDisappear(
            tester,
            find.byKey(
              const ValueKey<String>('addBusinessScreen'),
              skipOffstage: false,
            ),
          );
          expect(success, findsNothing);
          _pass('011', 'Returned to HomeScreen through Done.');

          final created = await BusinessTestHelper.waitForCreatedBusiness(name);
          final id = created['id'] as String;
          _pass('012', 'Found the created record by its exact name.');

          expect(
            id,
            matches(
              RegExp(
                r'^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
                caseSensitive: false,
              ),
            ),
          );
          _pass('013', 'Verified generated UUID $id.');

          BusinessTestHelper.verifyBusinessFields(created, data);
          _pass('014', 'Verified all eight submitted fields.');

          expect(created['status'], 'PENDING');
          _pass('015', 'Verified PENDING status.');

          await TestHelpers.tapByKey(tester, 'navBusinesses');
          await TestHelpers.expectScreen(tester, 'businessListScreen');
          await TestHelpers.waitForWidgetToDisappear(
            tester,
            _key('businessListLoadingIndicator'),
            timeout: TestConfig.apiTimeout,
          );
          expect(_key('businessListErrorState'), findsNothing);
          final results = _key('businessResultsList');
          await TestHelpers.waitForWidget(tester, results);
          _pass('016', 'Explore loaded real backend data.');

          expect(
            tester
                .widget<ListView>(results)
                .childrenDelegate
                .estimatedChildCount,
            TestConfig.approvedBusinessIds.length,
          );

          final scrollable = find.descendant(
            of: results,
            matching: find.byType(Scrollable),
          );

          final position = tester.state<ScrollableState>(scrollable).position;
          for (final approvedId in TestConfig.approvedBusinessIds) {
            position.jumpTo(position.minScrollExtent);
            await tester.pump();
            await TestHelpers.scrollToWidget(
              tester,
              _key('businessResultCard_$approvedId'),
              scrollable: scrollable,
            );
          }
          expect(_key('businessResultCard_$id'), findsNothing);
          _pass(
            '017',
            'Explore showed all three approved records and excluded $name.',
          );

          final byId = await BusinessTestHelper.getBusinessById(id);
          BusinessTestHelper.verifyBusinessFields(byId, {
            ...data,
            'id': id,
            'status': 'PENDING',
          });
          _pass('018', 'Read the created record by ID through REST.');

          final updatedData = BusinessTestHelper.updatedBusinessData(name);
          await BusinessTestHelper.updateBusiness(id, updatedData);
          _pass('019', 'Updated the test record through the guarded helper.');

          final updated = await BusinessTestHelper.getBusinessById(id);
          BusinessTestHelper.verifyBusinessFields(updated, updatedData);
          _pass('020', 'Verified updated fields with a fresh GET.');

          expect(updated['id'], id);
          expect(updated['status'], 'PENDING');
          _pass('021', 'Verified the original ID and PENDING status.');

          await BusinessTestHelper.deleteBusiness(id);
          _pass('022', 'Deleted the test record through the guarded helper.');

          await BusinessTestHelper.verifyBusinessDeleted(id);
          _pass('023', 'GET by ID returned HTTP 404.');

          await BusinessTestHelper.verifyBaselineUnchanged(baseline);
          _pass('024', 'All five original baseline records are unchanged.');

          await TestHelpers.navigateBack(
            tester,
            screenKey: 'businessListScreen',
          );
          await AuthHelper.logout(tester);
          _pass('025', 'Logged out and verified the Cognito session ended.');
        } catch (_) {
          flowFailed = true;
          rethrow;
        } finally {
          if (submissionAttempted) {
            // Give an in-flight UI submission time to finish before searching
            // for the record, even if the success dialog assertion failed.
            await cleanUp('wait for submission', () async {
              await tester.pump();
              await TestHelpers.waitForWidgetToDisappear(
                tester,
                _key('addBusinessLoadingIndicator'),
                timeout: TestConfig.apiTimeout,
              );
            });
          }
          await cleanUp(
            'business record',
            BusinessTestHelper.cleanupTestBusiness,
          );
          if (loginAttempted) {
            await cleanUp('authentication session', AuthHelper.cleanupSession);
          }
          if (!flowFailed && cleanupFailures.isNotEmpty) {
            throw TestFailure(
              'Business CRUD cleanup failed: ${cleanupFailures.join(', ')}',
            );
          }
        }

        TestHelpers.expectNoExceptions(tester);
        _pass('026', 'No unexpected Flutter framework exceptions.');
      },
      timeout: const Timeout(Duration(minutes: 10)),
    );
  });
}
