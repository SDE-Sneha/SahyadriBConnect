class McpFixtures {
  McpFixtures._();

  // ================================================================
  // AVAILABLE MCP TOOLS
  // ================================================================

  static const List<Map<String, dynamic>> availableTools = [
    {'name': 'get_business', 'description': 'Retrieve a business by ID'},
    {'name': 'search_businesses', 'description': 'Search by category and city'},
    {'name': 'get_businesses_by_category', 'description': 'Search by category'},
    {'name': 'get_businesses_by_city', 'description': 'Search by city'},
  ];

  // ================================================================
  // BUSINESS FIXTURES
  // ================================================================

  static Map<String, dynamic> createBusiness({
    String id = 'B001',
    String name = 'Sahyadri Restaurant',
    String category = 'Food',
    String city = 'Langley',
    String province = 'BC',
    String status = 'APPROVED',
  }) {
    return {
      'id': id,
      'name': name,
      'category': category,
      'city': city,
      'province': province,
      'status': status,
    };
  }

  static final Map<String, dynamic> approvedBusiness = createBusiness();

  static final Map<String, dynamic> educationBusiness = createBusiness(
    id: 'B002',
    name: 'Test Education Centre',
    category: 'Education',
    city: 'Surrey',
  );

  static final Map<String, dynamic> technologyBusiness = createBusiness(
    id: 'B003',
    name: 'Test Technology Services',
    category: 'Technology',
    city: 'Langley',
  );

  // ================================================================
  // SEARCH RESULTS
  // ================================================================

  static List<Map<String, dynamic>> get searchResults => [
    approvedBusiness,
    educationBusiness,
    technologyBusiness,
  ];

  static List<Map<String, dynamic>> get foodBusinesses => [approvedBusiness];

  static List<Map<String, dynamic>> get langleyBusinesses => [
    approvedBusiness,
    technologyBusiness,
  ];

  static List<Map<String, dynamic>> get emptyResults => [];

  // ================================================================
  // RESPONSE FORMATS
  // ================================================================

  static Map<String, dynamic> get businessesResponse => {
    'businesses': searchResults,
  };

  static Map<String, dynamic> get resultsResponse => {'results': searchResults};

  static const Map<String, dynamic> invalidResponse = {
    'unexpected': 'Invalid response structure',
  };
}
