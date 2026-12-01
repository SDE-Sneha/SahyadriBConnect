import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';

class AiSearchCard extends StatelessWidget {
  final VoidCallback onTap;

  const AiSearchCard({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      key: const Key('aiSearchCard'),
      elevation: 0,
      color: AppColors.primaryDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.auto_awesome,
                key: Key('aiSearchIcon'),
                color: Colors.white,
                size: 26,
              ),
            ),

            const SizedBox(width: 16),

            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ask BConnect AI',
                    key: Key('aiSearchTitle'),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  SizedBox(height: 5),

                  Text(
                    'Find businesses using natural language',
                    key: Key('aiSearchDescription'),
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),

            IconButton(
              key: const Key('aiSearchButton'),
              onPressed: onTap,
              icon: const Icon(
                Icons.arrow_forward,
                key: Key('aiSearchArrowIcon'),
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
