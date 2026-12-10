import 'package:flutter/material.dart';

import '../../../core/ui/page_scaffold.dart';

/// Shared Home rail header. CR-32 promotes the old local widget to
/// [AppSectionHeader] so rails, page sections and settings all use one rhythm.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    required this.onSeeAll,
    this.seeAllKey,
    this.centered = false,
  });

  final String title;
  final VoidCallback onSeeAll;
  final Key? seeAllKey;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    return AppSectionHeader(
      title: title,
      actionLabel: 'See All',
      onAction: onSeeAll,
      actionKey: seeAllKey,
      centerTitle: centered,
    );
  }
}
