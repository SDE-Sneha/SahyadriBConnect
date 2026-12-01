import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';

class HomeSearch extends StatelessWidget {
  const HomeSearch({super.key});

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: const Key('homeSearchField'),
      decoration: InputDecoration(
        hintText: 'Search businesses, services...',
        prefixIcon: const Icon(
          Icons.search,
          key: Key('homeSearchIcon'),
          color: AppColors.primary,
        ),
        suffixIcon: Container(
          margin: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.tune,
            key: Key('homeSearchFilterIcon'),
            color: Colors.white,
            size: 20,
          ),
        ),
      ),
    );
  }
}
