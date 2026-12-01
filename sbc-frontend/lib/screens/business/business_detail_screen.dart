import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/business.dart';
import '../../theme/app_theme.dart';

class BusinessDetailsScreen extends StatelessWidget {
  final Business business;

  const BusinessDetailsScreen({super.key, required this.business});

  Future<void> _callBusiness() async {
    if (business.phone.isEmpty) return;

    final uri = Uri(scheme: 'tel', path: business.phone);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _emailBusiness() async {
    if (business.email.isEmpty) return;

    final uri = Uri(scheme: 'mailto', path: business.email);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _openWebsite() async {
    if (business.website.isEmpty) return;

    var url = business.website.trim();

    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'https://$url';
    }

    final uri = Uri.parse(url);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('businessDetailScreen'),
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text('Business Details'),
      ),
      body: SingleChildScrollView(
        key: const Key('businessDetailScrollView'),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Business header
            Container(
              key: const Key('businessDetailHeader'),
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.storefront_outlined,
                      size: 38,
                      color: AppColors.primary,
                    ),
                  ),

                  const SizedBox(height: 16),

                  Text(
                    business.name,
                    key: const Key('businessDetailName'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    business.category,
                    key: const Key('businessDetailCategory'),
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    '${business.city}, ${business.province}',
                    key: const Key('businessDetailLocation'),
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // About
            const Text(
              'About',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),

            const SizedBox(height: 10),

            Text(
              business.description.isEmpty
                  ? 'No description available.'
                  : business.description,
              key: const Key('businessDetailDescription'),
              style: const TextStyle(
                fontSize: 15,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),

            const SizedBox(height: 28),

            // Contact
            const Text(
              'Contact',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),

            const SizedBox(height: 12),

            _ContactItem(
              key: const Key('businessDetailPhone'),
              icon: Icons.phone_outlined,
              title: 'Phone',
              value: business.phone,
            ),

            _ContactItem(
              key: const Key('businessDetailEmail'),
              icon: Icons.email_outlined,
              title: 'Email',
              value: business.email,
            ),

            _ContactItem(
              key: const Key('businessDetailWebsite'),
              icon: Icons.language,
              title: 'Website',
              value: business.website,
            ),

            const SizedBox(height: 20),

            // Call + Website
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    key: const Key('businessDetailCallButton'),
                    onPressed: business.phone.isEmpty ? null : _callBusiness,
                    icon: const Icon(Icons.phone),
                    label: const Text('Call'),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('businessDetailWebsiteButton'),
                    onPressed: business.website.isEmpty ? null : _openWebsite,
                    icon: const Icon(Icons.language),
                    label: const Text('Website'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Email
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const Key('businessDetailEmailButton'),
                onPressed: business.email.isEmpty ? null : _emailBusiness,
                icon: const Icon(Icons.email_outlined),
                label: const Text('Email'),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _ContactItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _ContactItem({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 22),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),

                const SizedBox(height: 2),

                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
