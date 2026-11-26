import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../ui/settings_widgets.dart';
import 'app_navigator.dart';
import 'app_route.dart';

/// Safe placeholder for a screen that belongs to a later phase.
///
/// It never pretends the feature exists. It exposes the proven outgoing routes
/// and the dialogs owned by the screen so the full navigation map stays
/// walkable during Phase 1.
class RouteStubScreen extends StatelessWidget {
  const RouteStubScreen({
    super.key,
    required this.route,
    this.isTab = false,
  });

  final AppRoute route;
  final bool isTab;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppRouteInfo info = route.info;
    return Scaffold(
      appBar: AppBar(title: Text(info.title)),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.pageInset,
            AppSpacing.x4,
            AppSpacing.pageInset,
            isTab ? 120 : AppSpacing.x8,
          ),
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.x3,
                    vertical: AppSpacing.x1,
                  ),
                  decoration: BoxDecoration(
                    color: palette.accent.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: palette.accent.withValues(alpha: 0.36),
                    ),
                  ),
                  child: Text(
                    info.id,
                    style: AppText.caption.copyWith(
                      color: palette.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.x3),
                Expanded(
                  child: Text(
                    'Route placeholder',
                    style: AppText.caption.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.x4),
            Text('Coming in a later phase', style: AppText.largeTitle),
            const SizedBox(height: AppSpacing.x2),
            Text(
              'This screen is part of the complete MOVEXA route tree. It is '
              'intentionally inert in Phase 1 so the shell can be verified '
              'without inventing feature behaviour.',
              style: AppText.body,
            ),
            const SizedBox(height: AppSpacing.x6),
            if (info.edges.isNotEmpty) ...<Widget>[
              const SettingsSectionLabel('Proven outgoing routes'),
              SettingsCard(
                children: <Widget>[
                  for (final AppRoute edge in info.edges)
                    SettingsTile(
                      icon: edge == route
                          ? Icons.replay_rounded
                          : Icons.arrow_outward_rounded,
                      title: '${edge.id} · ${edge.title}',
                      subtitle: edge == route
                          ? 'Self edge proven by the navigation map'
                          : 'Open route',
                      onTap: () => AppNavigator.push(context, edge),
                    ),
                ],
              ),
            ],
            if (info.dialogs.isNotEmpty) ...<Widget>[
              const SettingsSectionLabel('Owned overlays'),
              SettingsCard(
                children: <Widget>[
                  for (final String dialog in info.dialogs)
                    SettingsTile(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: dialog,
                      subtitle: 'Owned by this screen; built in a later phase',
                    ),
                ],
              ),
            ],
            if (info.edges.isEmpty && info.dialogs.isEmpty)
              InfoBanner(
                message: 'No outgoing screen edges or owned overlays are '
                    'proven for ${info.id}. Back returns to the opener.',
              ),
          ],
        ),
      ),
    );
  }
}
