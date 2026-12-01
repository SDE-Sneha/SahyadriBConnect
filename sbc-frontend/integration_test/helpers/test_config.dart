import 'package:flutter/foundation.dart';

class TestConfig {
  TestConfig._();

  // ================================================================
  // AUTHENTICATION CONFIGURATION
  // ================================================================

  static const String email = String.fromEnvironment('TEST_EMAIL');

  static const String password = String.fromEnvironment('TEST_PASSWORD');

  // ================================================================
  // BACKEND CONFIGURATION
  // ================================================================

  static String get backendBaseUrl {
    const configuredUrl = String.fromEnvironment('TEST_BACKEND_URL');

    if (configuredUrl.isNotEmpty) {
      return configuredUrl;
    }

    if (kIsWeb) {
      return 'http://localhost:8080';
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }

    return 'http://localhost:8080';
  }

  // ================================================================
  // TIMEOUT CONFIGURATION
  // ================================================================

  static const Duration defaultTimeout = Duration(seconds: 30);

  static const Duration authenticationTimeout = Duration(seconds: 60);

  static const Duration apiTimeout = Duration(seconds: 30);

  static const Duration mcpTimeout = Duration(seconds: 60);

  static const Duration pollingInterval = Duration(milliseconds: 250);

  // ================================================================
  // BASELINE TEST DATA
  // ================================================================

  static const String approvedBusinessId = 'B001';

  static const String approvedBusinessName = 'Sahyadri Sweets';

  static const String approvedBusinessCategory = 'Food';

  static const String approvedBusinessCity = 'Surrey';

  static const String pendingBusinessId = 'B003';

  static const String pendingBusinessName = 'Desi Tech Solutions';

  static const List<String> approvedBusinessIds = ['B001', 'B002', 'B004'];

  static const List<String> pendingBusinessIds = ['B003', 'B005'];

  // ================================================================
  // TEST DATA IDENTIFICATION
  // ================================================================

  static const String testBusinessPrefix = 'SBC-E2E-';

  static String generateTestBusinessName() {
    return '$testBusinessPrefix'
        '${DateTime.now().microsecondsSinceEpoch}';
  }

  // ================================================================
  // CONFIGURATION VALIDATION
  // ================================================================

  static void validateCredentials() {
    if (email.trim().isEmpty) {
      throw StateError(
        'TEST_EMAIL is missing. '
        'Provide it using --dart-define=TEST_EMAIL.',
      );
    }

    if (password.isEmpty) {
      throw StateError(
        'TEST_PASSWORD is missing. '
        'Provide it using --dart-define=TEST_PASSWORD.',
      );
    }
  }
}
