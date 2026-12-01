import 'package:flutter/material.dart';

import '../../../models/business.dart';
import '../../../services/api_service.dart';
import '../../../theme/app_theme.dart';
import '../../business/business_detail_screen.dart';
import 'business_card.dart';

class PopularBusinesses extends StatefulWidget {
  final ApiService? apiService;

  const PopularBusinesses({super.key, this.apiService});

  @override
  State<PopularBusinesses> createState() => _PopularBusinessesState();
}

class _PopularBusinessesState extends State<PopularBusinesses> {
  late final ApiService _apiService;

  List<Business> _businesses = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();

    _apiService = widget.apiService ?? ApiService();

    _loadBusinesses();
  }

  Future<void> _loadBusinesses() async {
    try {
      debugPrint('Loading businesses...');

      final businesses = await _apiService.getBusinesses();

      debugPrint('Businesses received: ${businesses.length}');

      if (!mounted) return;

      setState(() {
        _businesses = businesses
            .where((business) => business.status == BusinessStatus.approved)
            .take(5)
            .toList();

        _isLoading = false;
      });

      debugPrint('Approved businesses: ${_businesses.length}');
    } catch (e) {
      debugPrint('ERROR loading businesses: $e');

      if (!mounted) return;

      setState(() {
        _error = 'Unable to load businesses';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('popularBusinesses'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Popular Businesses',
          key: Key('popularBusinessesTitle'),
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),

        const SizedBox(height: 12),

        if (_isLoading)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Center(
              child: CircularProgressIndicator(
                key: Key('popularBusinessesLoadingIndicator'),
              ),
            ),
          )
        else if (_error != null)
          Container(
            key: const Key('popularBusinessesErrorState'),
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(_error!, style: const TextStyle(color: Colors.red)),
          )
        else if (_businesses.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Text(
              'No approved businesses found.',
              key: Key('popularBusinessesEmptyState'),
              style: TextStyle(color: AppColors.textSecondary),
            ),
          )
        else
          ..._businesses.map(
            (business) => Padding(
              key: ValueKey('popularBusinessRow_${business.id}'),
              padding: const EdgeInsets.only(bottom: 12),
              child: BusinessCard(
                key: ValueKey('businessCard_${business.id}'),
                business: business,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BusinessDetailsScreen(business: business),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}
