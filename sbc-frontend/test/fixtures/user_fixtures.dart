import 'package:sahyadri_bconnect/models/bconnect_user.dart';

class UserFixtures {
  UserFixtures._();

  // ================================================================
  // USER FACTORY
  // ================================================================

  static BConnectUser create({
    String id = 'U001',
    String cognitoSub = 'test-cognito-sub-001',
    String? name = 'Test User',
    String? email = 'test@example.com',
    String? city = 'Langley',
    String role = 'USER',
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BConnectUser(
      id: id,
      cognitoSub: cognitoSub,
      name: name,
      email: email,
      city: city,
      role: role,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  // ================================================================
  // REGULAR USER
  // ================================================================

  static final BConnectUser regularUser = create();

  // ================================================================
  // ADMIN USER
  // ================================================================

  static final BConnectUser adminUser = create(
    id: 'U002',
    cognitoSub: 'test-cognito-sub-002',
    name: 'Test Admin',
    email: 'admin@example.com',
    role: 'ADMIN',
  );

  // ================================================================
  // USER WITHOUT OPTIONAL FIELDS
  // ================================================================

  static final BConnectUser userWithoutOptionalFields = create(
    id: 'U003',
    cognitoSub: 'test-cognito-sub-003',
    name: null,
    email: null,
    city: null,
  );

  // ================================================================
  // COGNITO USER ATTRIBUTES
  // ================================================================

  static const Map<String, String> cognitoAttributes = {
    'sub': 'test-cognito-sub-001',
    'name': 'Test Cognito User',
    'email': 'test@example.com',
  };

  // ================================================================
  // EMPTY COGNITO ATTRIBUTES
  // ================================================================

  static const Map<String, String> emptyCognitoAttributes = {};
}
