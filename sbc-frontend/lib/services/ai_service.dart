import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class AiService {
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:8080';
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }

    return 'http://localhost:8080';
  }

  Future<String> chat(String message) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/ai/chat'),
      headers: {
        'Content-Type': 'text/plain',
      },
      body: message,
    );

    if (response.statusCode != 200) {
      throw Exception(
        'AI request failed: '
        '${response.statusCode} ${response.body}',
      );
    }

    return response.body;
  }
}