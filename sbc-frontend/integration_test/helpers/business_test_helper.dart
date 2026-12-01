import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'test_config.dart';

class BusinessTestHelper {
  BusinessTestHelper._();

  static const Set<String> baselineIds = {
    'B001',
    'B002',
    'B003',
    'B004',
    'B005',
  };

  static const String testPrefix = 'SBC-E2E-';

  static String? _activeTestName;
  static String? _activeBusinessId;

  static String get baseUrl => TestConfig.backendBaseUrl;

  static const Map<String, String> headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  // ================================================================
  // LOCAL BACKEND SAFETY
  // ================================================================

  static void validateLocalBackend() {
    final uri = Uri.parse(baseUrl);

    const allowedHosts = {'localhost', '127.0.0.1', '10.0.2.2'};

    if (uri.scheme != 'http' ||
        !allowedHosts.contains(uri.host) ||
        uri.port != 8080 ||
        (uri.path.isNotEmpty && uri.path != '/') ||
        uri.hasQuery ||
        uri.hasFragment ||
        uri.userInfo.isNotEmpty) {
      throw StateError(
        'CRUD integration tests require the isolated '
        'local development backend on port 8080.',
      );
    }
  }

  static Uri _businessUri([String? id]) {
    validateLocalBackend();

    final base = Uri.parse(baseUrl);

    return base.replace(pathSegments: ['api', 'businesses', ?id]);
  }

  // ================================================================
  // GENERATE UNIQUE TEST DATA
  // ================================================================

  static String generateTestBusinessName() {
    if (_activeTestName != null) {
      throw StateError('Previous test business must be cleaned up first.');
    }

    final timestamp = DateTime.now().microsecondsSinceEpoch;

    _activeTestName = '$testPrefix$timestamp';
    _activeBusinessId = null;

    return _activeTestName!;
  }

  static Map<String, dynamic> createBusinessData(String name) {
    return {
      'name': name,
      'category': 'Food',
      'description': 'Automated integration test business',
      'city': 'Langley',
      'province': 'BC',
      'phone': '604-555-0100',
      'email': 'test@example.com',
      'website': 'https://example.com',
    };
  }

  static Map<String, dynamic> updatedBusinessData(String originalName) {
    return {
      'name': '$originalName Updated',
      'category': 'Services',
      'description': 'Updated integration test business',
      'city': 'Surrey',
      'province': 'BC',
      'phone': '604-555-0101',
      'email': 'updated@example.com',
      'website': 'https://example.com/updated',
    };
  }

  // ================================================================
  // GET ALL BUSINESSES
  // ================================================================

  static Future<List<Map<String, dynamic>>> getAllBusinesses() async {
    final response = await http
        .get(_businessUri(), headers: headers)
        .timeout(TestConfig.apiTimeout);

    expect(response.statusCode, 200, reason: 'Unable to retrieve businesses.');

    final decoded = jsonDecode(response.body);

    expect(decoded, isA<List>());

    return (decoded as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  // ================================================================
  // CAPTURE ORIGINAL BASELINE
  // ================================================================

  static Future<Map<String, Map<String, dynamic>>> captureBaseline() async {
    final businesses = await getAllBusinesses();

    final baseline = <String, Map<String, dynamic>>{};

    for (final business in businesses) {
      final id = business['id'] as String;

      if (baselineIds.contains(id)) {
        baseline[id] = Map<String, dynamic>.from(business);
      }
    }

    expect(
      baseline.keys.toSet(),
      equals(baselineIds),
      reason: 'Original baseline records are missing.',
    );

    expect(
      businesses.length,
      baselineIds.length,
      reason:
          'Expected an isolated backend with only '
          'the original five businesses.',
    );

    return baseline;
  }

  // ================================================================
  // FIND BUSINESS BY EXACT NAME
  // ================================================================

  static Future<Map<String, dynamic>?> findBusinessByName(String name) async {
    final businesses = await getAllBusinesses();

    final matches = businesses
        .where((business) => business['name'] == name)
        .toList();

    if (matches.isEmpty) {
      return null;
    }

    expect(matches.length, 1, reason: 'Duplicate test business name: $name');

    return matches.single;
  }

  // ================================================================
  // WAIT FOR CREATED BUSINESS
  // ================================================================

  static Future<Map<String, dynamic>> waitForCreatedBusiness(
    String name,
  ) async {
    if (name != _activeTestName) {
      throw StateError('Unexpected test business name.');
    }

    final stopwatch = Stopwatch()..start();

    while (stopwatch.elapsed < TestConfig.apiTimeout) {
      final business = await findBusinessByName(name);

      if (business != null) {
        final id = business['id'] as String;

        _validateTestId(id);

        _activeBusinessId = id;

        return business;
      }

      await Future<void>.delayed(TestConfig.pollingInterval);
    }

    throw TestFailure('Created test business was not found: $name');
  }

  // ================================================================
  // GET BUSINESS BY ID
  // ================================================================

  static Future<Map<String, dynamic>> getBusinessById(String id) async {
    final response = await http
        .get(_businessUri(id), headers: headers)
        .timeout(TestConfig.apiTimeout);

    expect(response.statusCode, 200, reason: 'Business not found: $id');

    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  // ================================================================
  // PROTECT BASELINE RECORDS
  // ================================================================

  static void _validateTestId(String id) {
    if (id.trim().isEmpty || baselineIds.contains(id)) {
      throw StateError('Unsafe business ID: $id');
    }
  }

  static bool _matchesActiveName(dynamic name) {
    final originalName = _activeTestName;

    return originalName != null &&
        (name == originalName || name == '$originalName Updated');
  }

  static Future<void> _verifyMutationTarget(String id) async {
    validateLocalBackend();
    _validateTestId(id);

    if (_activeBusinessId != id) {
      throw StateError(
        'Mutation restricted to the current '
        'test business.',
      );
    }

    final business = await getBusinessById(id);

    if (!_matchesActiveName(business['name'])) {
      throw StateError(
        'Business name does not match the '
        'current test record.',
      );
    }
  }

  // ================================================================
  // VERIFY BUSINESS FIELDS
  // ================================================================

  static void verifyBusinessFields(
    Map<String, dynamic> actual,
    Map<String, dynamic> expected,
  ) {
    for (final entry in expected.entries) {
      expect(
        actual[entry.key],
        equals(entry.value),
        reason: 'Unexpected value for ${entry.key}',
      );
    }
  }

  // ================================================================
  // UPDATE TEST BUSINESS
  // ================================================================

  static Future<Map<String, dynamic>> updateBusiness(
    String id,
    Map<String, dynamic> data,
  ) async {
    await _verifyMutationTarget(id);

    if (!_matchesActiveName(data['name'])) {
      throw StateError(
        'Updated name must belong to the '
        'current test record.',
      );
    }

    final response = await http
        .put(_businessUri(id), headers: headers, body: jsonEncode(data))
        .timeout(TestConfig.apiTimeout);

    expect(response.statusCode, 200, reason: 'Business update failed.');

    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  // ================================================================
  // DELETE TEST BUSINESS
  // ================================================================

  static Future<void> deleteBusiness(String id) async {
    await _verifyMutationTarget(id);

    final response = await http
        .delete(_businessUri(id), headers: headers)
        .timeout(TestConfig.apiTimeout);

    expect(response.statusCode, 204, reason: 'Business deletion failed.');
  }

  // ================================================================
  // VERIFY DELETION
  // ================================================================

  static Future<void> verifyBusinessDeleted(String id) async {
    _validateTestId(id);

    final response = await http
        .get(_businessUri(id), headers: headers)
        .timeout(TestConfig.apiTimeout);

    expect(
      response.statusCode,
      404,
      reason: 'Deleted business remains accessible.',
    );
  }

  // ================================================================
  // VERIFY ORIGINAL BASELINE
  // ================================================================

  static Future<void> verifyBaselineUnchanged(
    Map<String, Map<String, dynamic>> original,
  ) async {
    final current = await captureBaseline();

    expect(
      current,
      equals(original),
      reason:
          'Original baseline business records '
          'were modified.',
    );
  }

  // ================================================================
  // AUTOMATIC CLEANUP
  // ================================================================

  static Future<void> cleanupTestBusiness() async {
    final name = _activeTestName;

    if (name == null) {
      return;
    }

    validateLocalBackend();

    final businesses = await getAllBusinesses();

    final matches = businesses
        .where((business) => _matchesActiveName(business['name']))
        .toList();

    if (matches.length > 1) {
      throw StateError(
        'Cleanup stopped: multiple matching '
        'test records found.',
      );
    }

    if (matches.isNotEmpty) {
      final id = matches.single['id'] as String;

      _validateTestId(id);

      if (_activeBusinessId != null && _activeBusinessId != id) {
        throw StateError('Cleanup stopped: business ID mismatch.');
      }

      _activeBusinessId = id;

      await deleteBusiness(id);
      await verifyBusinessDeleted(id);
    } else if (_activeBusinessId != null) {
      await verifyBusinessDeleted(_activeBusinessId!);
    }

    _activeBusinessId = null;
    _activeTestName = null;
  }
}
