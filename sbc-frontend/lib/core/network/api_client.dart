import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../services/auth_service.dart';

class ApiClient {
  final AuthService _authService = AuthService();

  // Android emulator -> Mac localhost
  static const String baseUrl = 'http://10.0.2.2:8080';

  Future<Map<String, String>> _headers() async {
    final token = await _authService.getIdToken();

    if (token == null) {
      throw Exception('User is not signed in');
    }

    // print('===== COGNITO ID TOKEN =====');
    // print(token);
    // print('============================');

    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  Future<dynamic> get(String path) async {
    final response = await http.get(
      Uri.parse('$baseUrl$path'),
      headers: await _headers(),
    );

    return _handleResponse(response);
  }

  Future<dynamic> post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl$path'),
      headers: await _headers(),
      body: jsonEncode(body),
    );

    return _handleResponse(response);
  }

  Future<dynamic> put(
    String path,
    Map<String, dynamic> body,
  ) async {
    final response = await http.put(
      Uri.parse('$baseUrl$path'),
      headers: await _headers(),
      body: jsonEncode(body),
    );

    return _handleResponse(response);
  }

  Future<void> delete(String path) async {
    final response = await http.delete(
      Uri.parse('$baseUrl$path'),
      headers: await _headers(),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'API request failed: '
        '${response.statusCode} ${response.body}',
      );
    }
  }

  dynamic _handleResponse(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'API request failed: '
        '${response.statusCode} ${response.body}',
      );
    }

    if (response.body.isEmpty) {
      return {};
    }

    return jsonDecode(response.body);
  }
}