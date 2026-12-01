import 'package:sahyadri_bconnect/models/business.dart';

class BusinessFixtures {
  BusinessFixtures._();

  static Business create({
    String id = 'B001',
    String name = 'Test Business',
    String category = 'Food',
    String description = 'Test business description',
    String city = 'Langley',
    String province = 'BC',
    String phone = '604-555-0100',
    String email = 'test@example.com',
    String website = 'https://example.com',
    BusinessStatus status = BusinessStatus.approved,
  }) {
    return Business(
      id: id,
      name: name,
      category: category,
      description: description,
      city: city,
      province: province,
      phone: phone,
      email: email,
      website: website,
      status: status,
    );
  }

  static final Business approvedBusiness = create(
    id: 'B001',
    name: 'Sahyadri Restaurant',
    category: 'Food',
    city: 'Langley',
  );

  static final Business pendingBusiness = create(
    id: 'B002',
    name: 'Pending Business',
    status: BusinessStatus.pending,
  );

  static final Business rejectedBusiness = create(
    id: 'B003',
    name: 'Rejected Business',
    status: BusinessStatus.rejected,
  );

  static final Business suspendedBusiness = create(
    id: 'B004',
    name: 'Suspended Business',
    status: BusinessStatus.suspended,
  );

  static List<Business> approvedBusinesses(int count) {
    return List.generate(
      count,
      (index) => create(
        id: 'APP-${index + 1}',
        name: 'Approved Business ${index + 1}',
      ),
    );
  }

  static List<Business> mixedStatusBusinesses() {
    return [
      approvedBusiness,
      pendingBusiness,
      rejectedBusiness,
      suspendedBusiness,
    ];
  }
}
