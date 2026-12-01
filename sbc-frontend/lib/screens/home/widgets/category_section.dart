import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import 'category_item.dart';

class CategorySection extends StatelessWidget {
  final VoidCallback onSeeAll;

  const CategorySection({super.key, required this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('categorySection'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'Categories',
                key: Key('categorySectionTitle'),
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ),

            TextButton(
              key: const Key('categorySeeAllButton'),
              onPressed: onSeeAll,
              child: const Text('See all'),
            ),
          ],
        ),

        const SizedBox(height: 14),

        SizedBox(
          height: 105,
          child: ListView(
            key: const Key('categoryList'),
            scrollDirection: Axis.horizontal,
            children: const [
              CategoryItem(
                key: Key('categoryFood'),
                icon: Icons.restaurant_outlined,
                title: 'Food',
              ),
              CategoryItem(
                key: Key('categoryShopping'),
                icon: Icons.shopping_bag_outlined,
                title: 'Shopping',
              ),
              CategoryItem(
                key: Key('categoryServices'),
                icon: Icons.home_repair_service_outlined,
                title: 'Services',
              ),
              CategoryItem(
                key: Key('categoryProfessional'),
                icon: Icons.business_center_outlined,
                title: 'Professional',
              ),
              CategoryItem(
                key: Key('categoryEducation'),
                icon: Icons.school_outlined,
                title: 'Education',
              ),
            ],
          ),
        ),
      ],
    );
  }
}
