import 'package:flutter/material.dart';

import '../../models/business.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import 'business_detail_screen.dart';

class BusinessListScreen extends StatefulWidget {
  final ApiService? apiService;

  const BusinessListScreen({super.key, this.apiService});

  @override
  State<BusinessListScreen> createState() => _BusinessListScreenState();
}

class _BusinessListScreenState extends State<BusinessListScreen> {
  late final ApiService _apiService;

  final TextEditingController _searchController = TextEditingController();

  final TextEditingController _cityController = TextEditingController();

  List<Business> _allBusinesses = [];
  List<Business> _filteredBusinesses = [];

  bool _isLoading = true;
  String? _error;

  String? _selectedCategory;

  final List<String> _categories = [
    'Food',
    'Shopping',
    'Services',
    'Professional Services',
    'Education',
  ];

  @override
  void initState() {
    super.initState();

    _apiService = widget.apiService ?? ApiService();

    _searchController.addListener(_applyFilters);
    _cityController.addListener(_applyFilters);

    _loadBusinesses();
  }

  @override
  void dispose() {
    _searchController.removeListener(_applyFilters);
    _cityController.removeListener(_applyFilters);

    _searchController.dispose();
    _cityController.dispose();

    super.dispose();
  }

  Future<void> _loadBusinesses() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final businesses = await _apiService.getBusinesses();

      if (!mounted) return;

      setState(() {
        _allBusinesses = businesses
            .where((business) => business.status == BusinessStatus.approved)
            .toList();

        _isLoading = false;
      });

      _applyFilters();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'Unable to load businesses.';
        _isLoading = false;
      });

      debugPrint('Failed to load businesses: $e');
    }
  }

  void _applyFilters() {
    final searchText = _searchController.text.trim().toLowerCase();

    final cityText = _cityController.text.trim().toLowerCase();

    final filtered = _allBusinesses.where((business) {
      final matchesSearch =
          searchText.isEmpty ||
          business.name.toLowerCase().contains(searchText) ||
          business.category.toLowerCase().contains(searchText) ||
          business.description.toLowerCase().contains(searchText) ||
          business.city.toLowerCase().contains(searchText);

      final matchesCategory =
          _selectedCategory == null ||
          business.category.toLowerCase() == _selectedCategory!.toLowerCase();

      final matchesCity =
          cityText.isEmpty || business.city.toLowerCase().contains(cityText);

      return matchesSearch && matchesCategory && matchesCity;
    }).toList();

    if (!mounted) return;

    setState(() {
      _filteredBusinesses = filtered;
    });
  }

  void _selectCategory(String? category) {
    setState(() {
      _selectedCategory = category;
    });

    _applyFilters();
  }

  void _clearFilters() {
    _searchController.clear();
    _cityController.clear();

    setState(() {
      _selectedCategory = null;
    });

    _applyFilters();
  }

  bool get _hasFilters {
    return _searchController.text.trim().isNotEmpty ||
        _cityController.text.trim().isNotEmpty ||
        _selectedCategory != null;
  }

  void _openBusiness(Business business) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BusinessDetailsScreen(business: business),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('businessListScreen'),
      backgroundColor: AppColors.background,

      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Explore Businesses',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SafeArea(
        child: Column(
          children: [
            _buildSearchArea(),

            Expanded(child: _buildBusinessResults()),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchArea() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search field
          TextField(
            key: const Key('businessListSearchField'),
            controller: _searchController,
            textInputAction: TextInputAction.search,

            decoration: InputDecoration(
              hintText: 'Search businesses...',

              prefixIcon: const Icon(Icons.search),

              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      key: const Key('businessListClearSearchButton'),
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                      },
                    )
                  : null,

              filled: true,
              fillColor: AppColors.card,

              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.border),
              ),

              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.border),
              ),

              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.primary),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // City filter
          TextField(
            key: const Key('businessListCityField'),
            controller: _cityController,

            decoration: InputDecoration(
              hintText: 'Filter by city',

              prefixIcon: const Icon(Icons.location_on_outlined),

              suffixIcon: _cityController.text.isNotEmpty
                  ? IconButton(
                      key: const Key('businessListClearCityButton'),
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _cityController.clear();
                      },
                    )
                  : null,

              filled: true,
              fillColor: AppColors.card,

              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.border),
              ),

              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.border),
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Categories
          SizedBox(
            height: 42,

            child: ListView(
              key: const Key('businessListCategories'),
              scrollDirection: Axis.horizontal,

              children: [
                _CategoryChip(
                  key: const Key('businessListCategoryAll'),
                  label: 'All',
                  selected: _selectedCategory == null,
                  onTap: () => _selectCategory(null),
                ),

                ..._categories.map(
                  (category) => _CategoryChip(
                    key: ValueKey('businessListCategory_$category'),
                    label: category,
                    selected: _selectedCategory == category,
                    onTap: () => _selectCategory(category),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Clear filters
          if (_hasFilters)
            Align(
              alignment: Alignment.centerRight,

              child: TextButton.icon(
                key: const Key('businessListClearFiltersButton'),
                onPressed: _clearFilters,

                icon: const Icon(Icons.clear_all, size: 18),

                label: const Text('Clear filters'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBusinessResults() {
    // Loading state
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          key: Key('businessListLoadingIndicator'),
        ),
      );
    }

    // Error state
    if (_error != null) {
      return Center(
        key: const Key('businessListErrorState'),

        child: Padding(
          padding: const EdgeInsets.all(24),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              const Icon(
                Icons.cloud_off_outlined,
                size: 48,
                color: AppColors.textSecondary,
              ),

              const SizedBox(height: 12),

              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
              ),

              const SizedBox(height: 16),

              ElevatedButton.icon(
                key: const Key('businessListRetryButton'),
                onPressed: _loadBusinesses,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    // Empty state
    if (_filteredBusinesses.isEmpty) {
      return RefreshIndicator(
        key: const Key('businessListEmptyState'),
        onRefresh: _loadBusinesses,

        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),

          children: const [
            SizedBox(height: 100),

            Icon(Icons.search_off, size: 56, color: AppColors.textSecondary),

            SizedBox(height: 16),

            Center(
              child: Text(
                'No businesses found',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),

            SizedBox(height: 8),

            Center(
              child: Text(
                'Try a different search or filter.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      );
    }

    // Business results
    return RefreshIndicator(
      onRefresh: _loadBusinesses,

      child: ListView.builder(
        key: const Key('businessResultsList'),

        padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),

        itemCount: _filteredBusinesses.length,

        itemBuilder: (context, index) {
          final business = _filteredBusinesses[index];

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),

            child: _BusinessResultCard(
              key: ValueKey('businessResultCard_${business.id}'),
              business: business,
              onTap: () => _openBusiness(business),
            ),
          );
        },
      ),
    );
  }
}

class _BusinessResultCard extends StatelessWidget {
  final Business business;
  final VoidCallback onTap;

  const _BusinessResultCard({
    super.key,
    required this.business,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: AppColors.card,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.border),
      ),

      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),

        child: Padding(
          padding: const EdgeInsets.all(16),

          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,

                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                ),

                child: const Icon(
                  Icons.storefront_outlined,
                  color: AppColors.primary,
                  size: 28,
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      business.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,

                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      business.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,

                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 15,
                          color: AppColors.textSecondary,
                        ),

                        const SizedBox(width: 3),

                        Expanded(
                          child: Text(
                            '${business.city}, ${business.province}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,

                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),

      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),

        selectedColor: AppColors.primary.withValues(alpha: 0.15),

        backgroundColor: AppColors.card,

        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),

        labelStyle: TextStyle(
          color: selected ? AppColors.primary : AppColors.textSecondary,

          fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
    );
  }
}
