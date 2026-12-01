import 'dart:convert';

import 'package:flutter/material.dart';

import '../../services/mcp_service.dart';

class McpDemoScreen extends StatefulWidget {
  final McpService? mcpService;

  const McpDemoScreen({super.key, this.mcpService});

  @override
  State<McpDemoScreen> createState() => _McpDemoScreenState();
}

class _McpDemoScreenState extends State<McpDemoScreen> {
  late final McpService _mcpService;

  final TextEditingController _businessIdController = TextEditingController(
    text: 'B001',
  );

  final List<String> _categories = const [
    'Food',
    'Education',
    'Technology',
    'Professional Services',
  ];

  final List<String> _cities = const [
    'Surrey',
    'Langley',
    'Burnaby',
    'Vancouver',
  ];

  List<String> _tools = [];

  Map<String, dynamic>? _business;

  List<dynamic> _searchResults = [];

  String? _selectedCategory;
  String? _selectedCity;

  bool _loading = false;
  bool _connected = false;

  String? _error;

  // ================================================================
  // LIFECYCLE
  // ================================================================

  @override
  void initState() {
    super.initState();

    _mcpService = widget.mcpService ?? McpService();
  }

  @override
  void dispose() {
    _businessIdController.dispose();

    super.dispose();
  }

  // ================================================================
  // CONNECT TO MCP SERVER
  // ================================================================

  Future<void> _connectToMcp() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _mcpService.initialize();

      final tools = await _mcpService.listTools();

      if (!mounted) return;

      setState(() {
        _connected = true;

        _tools = tools
            .map((tool) => tool['name']?.toString() ?? '')
            .where((name) => name.isNotEmpty)
            .toList();

        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'MCP connection failed: $e';
        _loading = false;
        _connected = false;
      });
    }
  }

  // ================================================================
  // GET BUSINESS BY ID
  // ================================================================

  Future<void> _getBusiness() async {
    final id = _businessIdController.text.trim();

    if (id.isEmpty) {
      setState(() {
        _error = 'Please enter a business ID.';
      });

      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _business = null;
      _searchResults = [];
    });

    try {
      if (!_connected) {
        await _mcpService.initialize();

        _connected = true;
      }

      final result = await _mcpService.getBusiness(id);

      if (!mounted) return;

      setState(() {
        _business = result;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'Get business failed: $e';
        _loading = false;
      });
    }
  }

  // ================================================================
  // SEARCH BUSINESSES BY CATEGORY AND CITY
  // ================================================================

  Future<void> _searchBusinesses() async {
    if (_selectedCategory == null || _selectedCity == null) {
      setState(() {
        _error = 'Please select both category and city.';
      });

      return;
    }

    await _callSearchTool('search_businesses', {
      'category': _selectedCategory,
      'city': _selectedCity,
    });
  }

  // ================================================================
  // SEARCH BUSINESSES BY CATEGORY
  // ================================================================

  Future<void> _getBusinessesByCategory() async {
    if (_selectedCategory == null) {
      setState(() {
        _error = 'Please select a category.';
      });

      return;
    }

    await _callSearchTool('get_businesses_by_category', {
      'category': _selectedCategory,
    });
  }

  // ================================================================
  // SEARCH BUSINESSES BY CITY
  // ================================================================

  Future<void> _getBusinessesByCity() async {
    if (_selectedCity == null) {
      setState(() {
        _error = 'Please select a city.';
      });

      return;
    }

    await _callSearchTool('get_businesses_by_city', {'city': _selectedCity});
  }

  // ================================================================
  // GENERIC MCP SEARCH TOOL EXECUTION
  // ================================================================

  Future<void> _callSearchTool(
    String toolName,
    Map<String, dynamic> arguments,
  ) async {
    setState(() {
      _loading = true;
      _error = null;
      _business = null;
      _searchResults = [];
    });

    try {
      if (!_connected) {
        await _mcpService.initialize();

        _connected = true;
      }

      final result = await _mcpService.callTool(toolName, arguments);

      if (!mounted) return;

      setState(() {
        _searchResults = _extractList(result);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = '$toolName failed: $e';
        _loading = false;
      });
    }
  }

  // ================================================================
  // EXTRACT SEARCH RESULTS
  // ================================================================

  List<dynamic> _extractList(dynamic result) {
    if (result is List) {
      return result;
    }

    if (result is Map) {
      final map = Map<String, dynamic>.from(result);

      if (map['businesses'] is List) {
        return map['businesses'] as List;
      }

      if (map['results'] is List) {
        return map['results'] as List;
      }

      if (map['content'] is List) {
        for (final item in map['content'] as List) {
          if (item is Map && item['text'] != null) {
            try {
              final decoded = _decodeJson(item['text'].toString());

              if (decoded is List) {
                return decoded;
              }

              if (decoded is Map) {
                if (decoded['businesses'] is List) {
                  return decoded['businesses'] as List;
                }

                if (decoded['results'] is List) {
                  return decoded['results'] as List;
                }
              }
            } catch (_) {}
          }
        }
      }
    }

    return [];
  }

  // ================================================================
  // JSON DECODING
  // ================================================================

  dynamic _decodeJson(String text) {
    try {
      return jsonDecode(text);
    } catch (_) {
      return null;
    }
  }

  // ================================================================
  // MCP HEADER
  // ================================================================

  Widget _buildHeader() {
    return Card(
      key: const Key('mcpHeader'),

      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Text(
              'MCP Demo',
              key: Key('mcpTitle'),

              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Text(
              _connected ? 'Connected to MCP server' : 'Not connected',

              key: const Key('mcpConnectionStatus'),
            ),

            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,

              child: ElevatedButton.icon(
                key: const Key('mcpConnectButton'),

                onPressed: _loading ? null : _connectToMcp,

                icon: const Icon(Icons.link),

                label: const Text('Connect to MCP'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================================================================
  // AVAILABLE MCP TOOLS
  // ================================================================

  Widget _buildToolsSection() {
    return Card(
      key: const Key('mcpToolsSection'),

      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Text(
              'Available MCP Tools',
              key: Key('mcpToolsTitle'),

              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            if (_tools.isEmpty)
              const Text(
                'Connect to MCP to list tools.',
                key: Key('mcpEmptyToolsMessage'),
              )
            else
              for (final tool in _tools)
                Padding(
                  key: ValueKey('mcpTool_$tool'),

                  padding: const EdgeInsets.only(bottom: 8),

                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_outline),

                      const SizedBox(width: 8),

                      Expanded(child: Text(tool)),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }

  // ================================================================
  // GET BUSINESS SECTION
  // ================================================================

  Widget _buildGetBusinessSection() {
    return Card(
      key: const Key('mcpGetBusinessSection'),

      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Text(
              'Get Business',

              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            TextField(
              key: const Key('mcpBusinessIdField'),

              controller: _businessIdController,

              decoration: const InputDecoration(
                labelText: 'Business ID',
                hintText: 'Example: B001',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,

              child: ElevatedButton(
                key: const Key('mcpGetBusinessButton'),

                onPressed: _loading ? null : _getBusiness,

                child: const Text('Call get_business'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================================================================
  // COMBINED SEARCH SECTION
  // ================================================================

  Widget _buildSearchSection() {
    return Card(
      key: const Key('mcpSearchSection'),

      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Text(
              'Search Businesses',

              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            // CATEGORY DROPDOWN
            DropdownButtonFormField<String>(
              key: const Key('mcpSearchCategoryDropdown'),

              initialValue: _selectedCategory,

              isExpanded: true,

              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),

              items: _categories
                  .map(
                    (category) => DropdownMenuItem(
                      value: category,
                      child: Text(category),
                    ),
                  )
                  .toList(),

              onChanged: (value) {
                setState(() {
                  _selectedCategory = value;
                });
              },
            ),

            const SizedBox(height: 12),

            // CITY DROPDOWN
            DropdownButtonFormField<String>(
              key: const Key('mcpSearchCityDropdown'),

              initialValue: _selectedCity,

              isExpanded: true,

              decoration: const InputDecoration(
                labelText: 'City',
                border: OutlineInputBorder(),
              ),

              items: _cities
                  .map(
                    (city) => DropdownMenuItem(value: city, child: Text(city)),
                  )
                  .toList(),

              onChanged: (value) {
                setState(() {
                  _selectedCity = value;
                });
              },
            ),

            const SizedBox(height: 12),

            // SEARCH BUTTON
            SizedBox(
              width: double.infinity,

              child: ElevatedButton(
                key: const Key('mcpSearchButton'),

                onPressed: _loading ? null : _searchBusinesses,

                child: const Text('Call search_businesses'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================================================================
  // SEARCH BY CATEGORY SECTION
  // ================================================================

  Widget _buildCategorySection() {
    return Card(
      key: const Key('mcpCategorySection'),

      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Text(
              'Search by Category',

              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            DropdownButtonFormField<String>(
              key: const Key('mcpCategoryDropdown'),

              initialValue: _selectedCategory,

              isExpanded: true,

              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),

              items: _categories
                  .map(
                    (category) => DropdownMenuItem(
                      value: category,
                      child: Text(category),
                    ),
                  )
                  .toList(),

              onChanged: (value) {
                setState(() {
                  _selectedCategory = value;
                });
              },
            ),

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,

              child: ElevatedButton(
                key: const Key('mcpCategorySearchButton'),

                onPressed: _loading ? null : _getBusinessesByCategory,

                child: const Text('Call get_businesses_by_category'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================================================================
  // SEARCH BY CITY SECTION
  // ================================================================

  Widget _buildCitySection() {
    return Card(
      key: const Key('mcpCitySection'),

      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Text(
              'Search by City',

              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            DropdownButtonFormField<String>(
              key: const Key('mcpCityDropdown'),

              initialValue: _selectedCity,

              isExpanded: true,

              decoration: const InputDecoration(
                labelText: 'City',
                border: OutlineInputBorder(),
              ),

              items: _cities
                  .map(
                    (city) => DropdownMenuItem(value: city, child: Text(city)),
                  )
                  .toList(),

              onChanged: (value) {
                setState(() {
                  _selectedCity = value;
                });
              },
            ),

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,

              child: ElevatedButton(
                key: const Key('mcpCitySearchButton'),

                onPressed: _loading ? null : _getBusinessesByCity,

                child: const Text('Call get_businesses_by_city'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================================================================
  // SINGLE BUSINESS RESULT CARD
  // ================================================================

  Widget _buildBusinessCard() {
    final business = _business!;

    return Card(
      key: const Key('mcpBusinessCard'),

      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Text(
              'Business',

              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            Text(
              business['name']?.toString() ?? '',

              key: const Key('mcpBusinessName'),

              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Text(
              '${business['category'] ?? ''} • '
              '${business['city'] ?? ''}',

              key: const Key('mcpBusinessSubtitle'),
            ),

            const SizedBox(height: 8),

            if (business['status'] != null)
              Text(
                business['status'].toString(),

                key: const Key('mcpBusinessStatus'),
              ),
          ],
        ),
      ),
    );
  }

  // ================================================================
  // SEARCH RESULTS
  // ================================================================

  Widget _buildSearchResults() {
    return Card(
      key: const Key('mcpSearchResults'),

      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              'Search Results '
              '(${_searchResults.length})',

              key: const Key('mcpSearchResultsTitle'),

              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            for (final item in _searchResults)
              if (item is Map)
                ListTile(
                  contentPadding: EdgeInsets.zero,

                  leading: const CircleAvatar(child: Icon(Icons.store)),

                  title: Text(item['name']?.toString() ?? ''),

                  subtitle: Text(
                    '${item['category'] ?? ''} • '
                    '${item['city'] ?? ''}',
                  ),

                  trailing: Text(item['status']?.toString() ?? ''),
                ),
          ],
        ),
      ),
    );
  }

  // ================================================================
  // ERROR STATE
  // ================================================================

  Widget _buildError() {
    return Card(
      key: const Key('mcpErrorState'),

      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Text(
          _error!,

          key: const Key('mcpErrorMessage'),

          style: const TextStyle(color: Colors.red),
        ),
      ),
    );
  }

  // ================================================================
  // MAIN SCREEN
  // ================================================================

  @override
  Widget build(BuildContext context) {
    return ScrollConfiguration(
      behavior: const ScrollBehavior().copyWith(overscroll: false),

      child: Scaffold(
        key: const Key('mcpDemoScreen'),

        appBar: AppBar(
          title: const Text(
            'Sahyadri BConnect MCP',

            key: Key('mcpAppBarTitle'),
          ),
        ),

        body: SingleChildScrollView(
          key: const Key('mcpScrollView'),

          physics: const ClampingScrollPhysics(),

          padding: const EdgeInsets.all(20),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,

            children: [
              // MCP HEADER

              _buildHeader(),

              const SizedBox(height: 24),

              // AVAILABLE TOOLS
              _buildToolsSection(),

              const SizedBox(height: 24),

              // GET BUSINESS
              _buildGetBusinessSection(),

              const SizedBox(height: 24),

              // COMBINED SEARCH
              _buildSearchSection(),

              const SizedBox(height: 24),

              // SEARCH BY CATEGORY
              _buildCategorySection(),

              const SizedBox(height: 24),

              // SEARCH BY CITY
              _buildCitySection(),

              const SizedBox(height: 24),

              // LOADING STATE
              if (_loading)
                const Center(
                  child: CircularProgressIndicator(
                    key: Key('mcpLoadingIndicator'),
                  ),
                ),

              // ERROR STATE
              if (_error != null) _buildError(),

              // SINGLE BUSINESS RESULT
              if (_business != null) _buildBusinessCard(),

              // SEARCH RESULTS
              if (_searchResults.isNotEmpty) _buildSearchResults(),
            ],
          ),
        ),
      ),
    );
  }
}
