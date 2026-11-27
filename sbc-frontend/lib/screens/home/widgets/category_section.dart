
import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import 'category_item.dart';

class CategorySection extends StatelessWidget {
  final VoidCallback onSeeAll;

  const CategorySection({
    super.key,
    required this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment:
              MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Categories',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            TextButton(
              onPressed: onSeeAll,
              child: const Text('See all'),
            ),
          ],
        ),

        const SizedBox(height: 14),

        SizedBox(
          height: 105,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: const [
              CategoryItem(
                icon: Icons.restaurant_outlined,
                title: 'Food',
              ),
              CategoryItem(
                icon: Icons.shopping_bag_outlined,
                title: 'Shopping',
              ),
              CategoryItem(
                icon: Icons.home_repair_service_outlined,
                title: 'Services',
              ),
              CategoryItem(
                icon: Icons.business_center_outlined,
                title: 'Professional',
              ),
              CategoryItem(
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