class BConnectUser {
  final String id;
  final String cognitoSub;
  final String? name;
  final String? email;
  final String? city;
  final String role;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const BConnectUser({
    required this.id,
    required this.cognitoSub,
    this.name,
    this.email,
    this.city,
    required this.role,
    this.createdAt,
    this.updatedAt,
  });

  factory BConnectUser.fromJson(
    Map<String, dynamic> json,
  ) {
    return BConnectUser(
      id: json['id'] as String,
      cognitoSub: json['cognitoSub'] as String,
      name: json['name'] as String?,
      email: json['email'] as String?,
      city: json['city'] as String?,
      role: json['role'] as String? ?? 'USER',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(
              json['createdAt'] as String,
            )
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(
              json['updatedAt'] as String,
            )
          : null,
    );
  }
}