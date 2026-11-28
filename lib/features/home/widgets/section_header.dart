import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Shared Home rail header: compact 16 sp title and violet See All action.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    required this.onSeeAll,
    this.seeAllKey,
  });

  final String title;
  final VoidCallback onSeeAll;
  final Key? seeAllKey;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageInset,
        0,
        AppSpacing.x4,
        0,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.railTitle,
            ),
          ),
          TextButton(
            key: seeAllKey,
            onPressed: onSeeAll,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.accent,
              minimumSize: const Size(44, 30),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('See All', style: AppText.seeAll),
          ),
        ],
      ),
    );
  }
}
