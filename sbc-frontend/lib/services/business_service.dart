import '../core/network/api_client.dart';
import '../models/business.dart';

class BusinessService {
  final ApiClient _apiClient;

  BusinessService({
    ApiClient? apiClient,
  }) : _apiClient = apiClient ?? ApiClient();

  // ---------------------------------------------------------
  // GET ALL BUSINESSES
  // ---------------------------------------------------------
  Future<List<Business>> getBusinesses() async {
    final data = await _apiClient.get('/api/businesses');

    final businesses = data as List;

    return businesses
        .map(
          (json) => Business.fromJson(
            json as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  // ---------------------------------------------------------
  // GET ONE BUSINESS
  // ---------------------------------------------------------
  Future<Business> getBusiness(String id) async {
    final data = await _apiClient.get('/api/businesses/$id');

    return Business.fromJson(
      data as Map<String, dynamic>,
    );
  }

  // ---------------------------------------------------------
  // SEARCH BUSINESSES
  // ---------------------------------------------------------
  Future<List<Business>> searchBusinesses({
    String? category,
    String? city,
  }) async {
    var path = '/api/businesses';

    final queryParameters = <String, String>{};

    if (category != null && category.isNotEmpty) {
      queryParameters['category'] = category;
    }

    if (city != null && city.isNotEmpty) {
      queryParameters['city'] = city;
    }

    if (queryParameters.isNotEmpty) {
      path += '?${Uri(
        queryParameters: queryParameters,
      ).query}';
    }

    final data = await _apiClient.get(path);

    final businesses = data as List;

    return businesses
        .map(
          (json) => Business.fromJson(
            json as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  // ---------------------------------------------------------
  // CREATE BUSINESS
  // ---------------------------------------------------------
  // IMPORTANT:
  // ownerId is NOT passed from Flutter.
  // Backend gets the authenticated user from Cognito JWT.
  // ---------------------------------------------------------
  Future<Business> createBusiness({
    required String name,
    required String category,
    String? description,
    required String city,
    required String province,
    String? phone,
    String? email,
    String? website,
  }) async {
    final data = await _apiClient.post(
      '/api/businesses',
      {
        'name': name,
        'category': category,
        'description': description,
        'city': city,
        'province': province,
        'phone': phone,
        'email': email,
        'website': website,
      },
    );

    return Business.fromJson(
      data as Map<String, dynamic>,
    );
  }

  // ---------------------------------------------------------
  // UPDATE BUSINESS
  // ---------------------------------------------------------
  // IMPORTANT:
  // ownerId is NOT sent.
  // Backend determines the authenticated user.
  // ---------------------------------------------------------
  Future<Business> updateBusiness({
    required String id,
    required String name,
    required String category,
    String? description,
    required String city,
    required String province,
    String? phone,
    String? email,
    String? website,
  }) async {
    final data = await _apiClient.put(
      '/api/businesses/$id',
      {
        'name': name,
        'category': category,
        'description': description,
        'city': city,
        'province': province,
        'phone': phone,
        'email': email,
        'website': website,
      },
    );

    return Business.fromJson(
      data as Map<String, dynamic>,
    );
  }

  // ---------------------------------------------------------
  // DELETE BUSINESS
  // ---------------------------------------------------------
  Future<void> deleteBusiness(String id) async {
    await _apiClient.delete(
      '/api/businesses/$id',
    );
  }


  // ---------------------------------------------------------
  // GET MY BUSINESS
  // ---------------------------------------------------------

  Future<List<Business>> getMyBusinesses() async {
    final data = await _apiClient.get('/api/businesses/my');

    final businesses = data as List;

    return businesses
        .map(
          (json) => Business.fromJson(
            json as Map<String, dynamic>,
          ),
        )
        .toList();
  }
}