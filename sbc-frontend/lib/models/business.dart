enum BusinessStatus {
  approved,
  pending,
  rejected,
  suspended,
}

class Business {
  final String id;
  final String name;
  final String category;
  final String description;
  final String city;
  final String province;
  final String phone;
  final String email;
  final String website;
  final BusinessStatus status;

  const Business({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.city,
    required this.province,
    required this.phone,
    required this.email,
    required this.website,
    required this.status,
  });

  factory Business.fromJson(Map<String, dynamic> json) {
    final status = (json['status'] as String?)?.toUpperCase();

    return Business(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      category: json['category'] ?? '',
      description: json['description'] ?? '',
      city: json['city'] ?? '',
      province: json['province'] ?? '',
      phone: json['phone'] ?? '',
      email: json['email'] ?? '',
      website: json['website'] ?? '',
      status: BusinessStatus.values.firstWhere(
        (value) => value.name.toUpperCase() == status,
        orElse: () => BusinessStatus.pending,
      ),
    );
  }
}