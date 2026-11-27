import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/bconnect_user.dart';
import '../models/business.dart';
import 'auth_service.dart';

class ApiService {
  final AuthService _authService = AuthService();

  // Android emulator -> Mac host
  static const String baseUrl = 'http://10.0.2.2:8080';

  Future<BConnectUser> getCurrentUser() async {
    final accessToken = await _authService.getAccessToken();

    final response = await http.get(
      Uri.parse('$baseUrl/api/users/me'),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      return BConnectUser.fromJson(json);
    }

    throw Exception(
      'Failed to get current user. '
      'Status: ${response.statusCode}, '
      'Body: ${response.body}',
    );
  }

  Future<List<Business>> getBusinesses({
    String? category,
    String? city,
  }) async {
    final queryParameters = <String, String>{};

    if (category != null && category.isNotEmpty) {
      queryParameters['category'] = category;
    }

    if (city != null && city.isNotEmpty) {
      queryParameters['city'] = city;
    }

    final uri = Uri.parse('$baseUrl/api/businesses').replace(
      queryParameters:
          queryParameters.isEmpty ? null : queryParameters,
    );

    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);

      return (json as List)
          .map(
            (item) =>
                Business.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    }

    throw Exception(
      'Failed to get businesses. '
      'Status: ${response.statusCode}, '
      'Body: ${response.body}',
    );
  }

  Future<Business> getBusiness(String id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/businesses/$id'),
      headers: {
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final json =
          jsonDecode(response.body) as Map<String, dynamic>;

      return Business.fromJson(json);
    }

    throw Exception(
      'Failed to get business. '
      'Status: ${response.statusCode}, '
      'Body: ${response.body}',
    );
  }
  Future<Business> createBusiness({
    required String name,
    required String category,
    required String description,
    required String city,
    required String province,
    required String phone,
    required String email,
    required String website,
  }) async {
    final accessToken = await _authService.getAccessToken();

    final response = await http.post(
      Uri.parse('$baseUrl/api/businesses'),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'name': name,
        'category': category,
        'description': description,
        'city': city,
        'province': province,
        'phone': phone,
        'email': email,
        'website': website,
      }),
    );

    if (response.statusCode == 200 ||
        response.statusCode == 201) {
      final json =
          jsonDecode(response.body) as Map<String, dynamic>;

      return Business.fromJson(json);
    }

    throw Exception(
      'Failed to create business. '
      'Status: ${response.statusCode}, '
      'Body: ${response.body}',
    );
  }

  Future<List<Business>> getMyBusinesses() async {
    final accessToken = await _authService.getAccessToken();

    final response = await http.get(
      Uri.parse('$baseUrl/api/businesses/my'),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);

      return (json as List)
          .map(
            (item) =>
                Business.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    }

    throw Exception(
      'Failed to get my businesses. '
      'Status: ${response.statusCode}, '
      'Body: ${response.body}',
    );
  }
}