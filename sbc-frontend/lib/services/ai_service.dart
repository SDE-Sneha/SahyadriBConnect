import 'package:http/http.dart' as http;

import '../config/backend_config.dart';

class AiService {
  static String get baseUrl => BackendConfig.baseUrl;

  Future<String> chat(String message) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/ai/chat'),
      headers: {'Content-Type': 'text/plain'},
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
