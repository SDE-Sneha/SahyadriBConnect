import '../core/network/api_client.dart';

class UserApiService {
  final ApiClient _apiClient = ApiClient();

  Future<Map<String, dynamic>> getCurrentUser() async {
    final data = await _apiClient.get('/api/users/me');

    return data as Map<String, dynamic>;
  }
}