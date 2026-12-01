import 'package:flutter/material.dart';

import '../../../models/business.dart';
import '../../../theme/app_theme.dart';

class BusinessCard extends StatelessWidget {
  final Business business;
  final VoidCallback? onTap;

  const BusinessCard({super.key, required this.business, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      key: const Key('businessCardContainer'),
      elevation: 0,
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.border),
      ),
      child: ListTile(
        key: const Key('businessCardTile'),
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.storefront_outlined,
            key: Key('businessCardStorefrontIcon'),
            color: AppColors.primary,
          ),
        ),
        title: Text(
          business.name,
          key: const Key('businessCardName'),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${business.category} • ${business.city}',
            key: const Key('businessCardSubtitle'),
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          key: const Key('businessCardChevron'),
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}
