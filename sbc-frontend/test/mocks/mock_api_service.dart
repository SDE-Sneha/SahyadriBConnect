import 'package:sahyadri_bconnect/models/business.dart';
import 'package:sahyadri_bconnect/models/bconnect_user.dart';
import 'package:sahyadri_bconnect/services/api_service.dart';

class MockApiService implements ApiService {
  final Future<List<Business>> Function() onGetBusinesses;

  final Future<BConnectUser> Function()? onGetCurrentUser;

  int getBusinessesCallCount = 0;
  int getCurrentUserCallCount = 0;

  String? lastRequestedCategory;
  String? lastRequestedCity;

  MockApiService({required this.onGetBusinesses, this.onGetCurrentUser});

  // ================================================================
  // GET BUSINESSES
  // ================================================================

  @override
  Future<List<Business>> getBusinesses({String? category, String? city}) {
    getBusinessesCallCount++;

    lastRequestedCategory = category;
    lastRequestedCity = city;

    return onGetBusinesses();
  }

  // ================================================================
  // GET CURRENT USER
  // ================================================================

  @override
  Future<BConnectUser> getCurrentUser() async {
    getCurrentUserCallCount++;

    final callback = onGetCurrentUser;

    if (callback == null) {
      throw StateError('onGetCurrentUser has not been configured.');
    }

    return await callback();
  }

  // ================================================================
  // UNSUPPORTED METHODS
  // ================================================================

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return super.noSuchMethod(invocation);
  }
}
