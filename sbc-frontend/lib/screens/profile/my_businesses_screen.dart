import 'package:flutter/material.dart';

import '../../models/business.dart';
import '../../services/api_service.dart';
import '../../services/business_service.dart';
import '../business/business_detail_screen.dart';
import '../business/edit_business_screen.dart';

class MyBusinessesScreen extends StatefulWidget {
  const MyBusinessesScreen({super.key});

  @override
  State<MyBusinessesScreen> createState() => _MyBusinessesScreenState();
}

class _MyBusinessesScreenState extends State<MyBusinessesScreen> {
  final ApiService _apiService = ApiService();
  final BusinessService _businessService = BusinessService();

  List<Business> _businesses = [];
  final Set<String> _deletingBusinessIds = {};

  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadBusinesses();
  }

  Future<void> _loadBusinesses() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final businesses = await _apiService.getMyBusinesses();

      if (!mounted) return;

      setState(() {
        _businesses = businesses;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteBusiness(Business business) async {
    // Prevent duplicate delete requests.
    if (_deletingBusinessIds.contains(business.id)) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          key: const Key('myBusinessDeleteDialog'),
          title: const Text('Delete Business?'),
          content: Text(
            'Are you sure you want to delete "${business.name}"? '
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              key: const Key('myBusinessDeleteCancelButton'),
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const Key('myBusinessDeleteConfirmButton'),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    // Check again after the confirmation dialog closes.
    if (_deletingBusinessIds.contains(business.id)) {
      return;
    }

    setState(() {
      _deletingBusinessIds.add(business.id);
    });

    try {
      await _businessService.deleteBusiness(business.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          key: Key('myBusinessDeleteSuccessSnackBar'),
          content: Text('Business deleted successfully'),
        ),
      );

      await _loadBusinesses();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          key: const Key('myBusinessDeleteErrorSnackBar'),
          content: Text('Unable to delete business: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _deletingBusinessIds.remove(business.id);
        });
      }
    }
  }

  Color _statusColor(BusinessStatus status) {
    switch (status) {
      case BusinessStatus.approved:
        return Colors.green;
      case BusinessStatus.pending:
        return Colors.orange;
      case BusinessStatus.rejected:
        return Colors.red;
      case BusinessStatus.suspended:
        return Colors.grey;
    }
  }

  String _statusText(BusinessStatus status) {
    switch (status) {
      case BusinessStatus.approved:
        return 'APPROVED';
      case BusinessStatus.pending:
        return 'PENDING';
      case BusinessStatus.rejected:
        return 'REJECTED';
      case BusinessStatus.suspended:
        return 'SUSPENDED';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('myBusinessesScreen'),
      appBar: AppBar(title: const Text('My Businesses')),
      body: RefreshIndicator(
        key: const Key('myBusinessesRefreshIndicator'),
        onRefresh: _loadBusinesses,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          key: Key('myBusinessesLoadingIndicator'),
        ),
      );
    }

    if (_error != null) {
      return ListView(
        key: const Key('myBusinessesErrorState'),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 120),
          Icon(Icons.error_outline, size: 56, color: Colors.red.shade300),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              'Unable to load your businesses',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(_error!, textAlign: TextAlign.center),
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: ElevatedButton(
              key: const Key('myBusinessesRetryButton'),
              onPressed: _loadBusinesses,
              child: const Text('Try Again'),
            ),
          ),
        ],
      );
    }

    if (_businesses.isEmpty) {
      return ListView(
        key: const Key('myBusinessesEmptyState'),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 140),
          Icon(
            Icons.storefront_outlined,
            size: 70,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 20),
          const Center(
            child: Text(
              'No businesses yet',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Businesses you submit will appear here.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      key: const Key('myBusinessesList'),
      padding: const EdgeInsets.all(16),
      itemCount: _businesses.length,
      itemBuilder: (context, index) {
        final business = _businesses[index];

        return _BusinessOwnerCard(
          key: ValueKey('myBusinessCard_${business.id}'),
          business: business,
          statusColor: _statusColor(business.status),
          statusText: _statusText(business.status),
          isDeleting: _deletingBusinessIds.contains(business.id),

          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BusinessDetailsScreen(business: business),
              ),
            );
          },

          onEdit: () async {
            final updatedBusiness = await Navigator.push<Business>(
              context,
              MaterialPageRoute(
                builder: (_) => EditBusinessScreen(business: business),
              ),
            );

            if (updatedBusiness != null && mounted) {
              await _loadBusinesses();
            }
          },

          onDelete: () {
            _deleteBusiness(business);
          },
        );
      },
    );
  }
}

class _BusinessOwnerCard extends StatelessWidget {
  final Business business;
  final Color statusColor;
  final String statusText;
  final bool isDeleting;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _BusinessOwnerCard({
    super.key,
    required this.business,
    required this.statusColor,
    required this.statusText,
    required this.isDeleting,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 1,
      child: InkWell(
        onTap: isDeleting ? null : onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      business.name,
                      key: ValueKey('myBusinessName_${business.id}'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  _StatusChip(
                    key: ValueKey('myBusinessStatus_${business.id}'),
                    text: statusText,
                    color: statusColor,
                  ),
                ],
              ),

              const SizedBox(height: 8),

              Text(
                business.category,
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontWeight: FontWeight.w500,
                ),
              ),

              const SizedBox(height: 6),

              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 18,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${business.city}, ${business.province}',
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                ],
              ),

              if (business.description.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  business.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ],

              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    key: ValueKey('myBusinessEditButton_${business.id}'),
                    onPressed: isDeleting ? null : onEdit,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                  ),

                  const SizedBox(width: 8),

                  TextButton.icon(
                    key: ValueKey('myBusinessDeleteButton_${business.id}'),
                    onPressed: isDeleting ? null : onDelete,
                    icon: isDeleting
                        ? SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              key: ValueKey(
                                'myBusinessDeletingIndicator_${business.id}',
                              ),
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.delete_outline),
                    label: Text(isDeleting ? 'Deleting...' : 'Delete'),
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String text;
  final Color color;

  const _StatusChip({super.key, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
