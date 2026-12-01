import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';

class HomeHeader extends StatelessWidget {
  final VoidCallback onProfileTap;

  const HomeHeader({super.key, required this.onProfileTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      key: const Key('homeHeader'),
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'Namaskar !',
                key: Key('homeHeaderWelcomeText'),
                style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
              ),
              SizedBox(height: 4),
              Text(
                'Discover Local Businesses',
                key: Key('homeHeaderTitle'),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),

        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.10),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            key: const Key('homeHeaderProfileButton'),
            icon: const Icon(Icons.person_outline, color: AppColors.primary),
            onPressed: onProfileTap,
          ),
        ),
      ],
    );
  }
}
