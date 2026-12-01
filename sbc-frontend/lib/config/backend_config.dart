import 'package:flutter/foundation.dart';

class BackendConfig {
  BackendConfig._();

  static String get baseUrl {
    // Explicit environment configuration takes priority.
    const configuredUrl = String.fromEnvironment(
      'BACKEND_URL',
    );

    if (configuredUrl.isNotEmpty) {
      return configuredUrl;
    }

    // Chrome and other web browsers.
    if (kIsWeb) {
      return 'http://localhost:8080';
    }

    // Android emulator.
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }

    // macOS and other local development platforms.
    return 'http://localhost:8080';
  }
}