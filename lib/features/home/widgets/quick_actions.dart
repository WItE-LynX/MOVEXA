import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class QuickActionItem {
  const QuickActionItem({
    required this.label,
    required this.subtitle,
    required this.onTap,
    this.icon,
    this.asset,
  });

  final String label;
  final String subtitle;
  final VoidCallback onTap;
  final IconData? icon;
  final String? asset;
}

class QuickActions extends StatelessWidget {
  const QuickActions({super.key, required this.items});

  final List<QuickActionItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final List<Widget> rows = <Widget>[];
    for (int index = 0; index < items.length; index += 2) {
      final QuickActionItem first = items[index];
      final QuickActionItem? second =
          index + 1 < items.length ? items[index + 1] : null;
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(child: _QuickActionCard(item: first)),
              const SizedBox(width: AppSpacing.x3),
              Expanded(
                child: second == null
                    ? const SizedBox.shrink()
                    : _QuickActionCard(item: second),
              ),
            ],
          ),
        ),
      );
      if (index + 2 < items.length) {
        rows.add(const SizedBox(height: AppSpacing.x3));
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageInset,
        0,
        AppSpacing.pageInset,
        AppSpacing.x5,
      ),
      child: Column(children: rows),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({required this.item});

  final QuickActionItem item;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Semantics(
      button: true,
      label: '${item.label}. ${item.subtitle}',
      child: Material(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.card),
          onTap: item.onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.x4),
            child: Row(
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: palette.accent.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(AppRadius.small),
                  ),
                  alignment: Alignment.center,
                  child: item.asset != null
                      ? Image.asset(
                          item.asset!,
                          width: 20,
                          height: 20,
                          color: palette.accent,
                        )
                      : Icon(
                          item.icon,
                          size: 20,
                          color: palette.accent,
                        ),
                ),
                const SizedBox(width: AppSpacing.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        item.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.headline.copyWith(fontSize: 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                          color: palette.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
