import 'package:flutter/material.dart';

import '../../core/navigation/app_route.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';

/// S43 — navigation bar information and preview.
///
/// P2-D09 fixes the five dock tabs. This screen has no owned state, so it has
/// no Reset (P2-D27).
class NavigationBarScreen extends StatelessWidget {
  const NavigationBarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return SettingsPage(
      title: 'Navigation bar',
      children: <Widget>[
        const InfoBanner(
          message: 'The dock has five protected tabs: Home, Search, My List, '
              'Profile and Settings. Tabs cannot be hidden or reordered in '
              'v1, so this screen is a preview rather than an editor.',
        ),
        const SettingsSectionLabel('Preview'),
        Container(
          padding: const EdgeInsets.all(AppSpacing.x4),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: palette.divider),
          ),
          child: Center(
            child: Container(
              key: const ValueKey<String>('dock-preview'),
              width: AppSizes.dockWidth,
              height: AppSizes.dockHeight,
              decoration: BoxDecoration(
                color: palette.surface2,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: palette.divider),
              ),
              child: Row(
                children: <Widget>[
                  for (final DockTabInfo tab in dockTabInfos)
                    Expanded(
                      child: Center(
                        child: Container(
                          width: AppSizes.dockItemWidth,
                          height: AppSizes.dockActiveHeight,
                          decoration: BoxDecoration(
                            color: tab.id == 'home'
                                ? palette.accent
                                : AppColors.transparent,
                            borderRadius: BorderRadius.circular(
                              AppRadius.pill,
                            ),
                          ),
                          child: Center(
                            child: tab.icon != null
                                ? Icon(
                                    tab.icon,
                                    size: AppSizes.dockIcon,
                                    color: tab.id == 'home'
                                        ? palette.onAccent
                                        : palette.textSecondary,
                                  )
                                : Image.asset(
                                    tab.asset!,
                                    width: AppSizes.dockIcon,
                                    height: AppSizes.dockIcon,
                                    color: tab.id == 'home'
                                        ? palette.onAccent
                                        : palette.textSecondary,
                                  ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.x2),
        Text(
          'Home is shown selected for preview only.',
          textAlign: TextAlign.center,
          style: AppText.caption.copyWith(color: palette.textTertiary),
        ),
        const SettingsSectionLabel('Protected tabs'),
        SettingsCard(
          children: <Widget>[
            for (final DockTabInfo tab in dockTabInfos)
              SettingsTile(
                key: ValueKey<String>('nav-tab-${tab.id}'),
                icon: tab.icon ?? Icons.circle_outlined,
                title: tab.label,
                subtitle: 'Always visible · protected destination',
                trailing: SettingsTrailing(
                  chevron: false,
                  child: Icon(
                    Icons.lock_outline_rounded,
                    size: AppSizes.smallChevron,
                    color: palette.textTertiary,
                  ),
                ),
              ),
          ],
        ),
        const SettingsSectionLabel('Style'),
        SettingsCard(
          children: const <Widget>[
            SettingsTile(
              icon: Icons.blur_on_rounded,
              title: 'Solid surface',
              subtitle: 'Glass blur is not approved; the dock uses surface fill',
            ),
            SettingsTile(
              icon: Icons.straighten_rounded,
              title: 'Dock geometry',
              subtitle: '367 × 54.9 dp · pill radius · 24 dp icons',
            ),
          ],
        ),
      ],
    );
  }
}
