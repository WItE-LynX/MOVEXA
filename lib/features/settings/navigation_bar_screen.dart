import 'package:flutter/material.dart';

import '../../core/navigation/app_route.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';
import '../../core/ui/shell_dock.dart';

/// S43 — navigation bar information and preview.
///
/// The Phase 2.2 reference fixes four dock tabs plus a separate round
/// section-switcher button. This screen is a preview; tabs cannot be hidden or
/// reordered.
class NavigationBarScreen extends StatelessWidget {
  const NavigationBarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return SettingsPage(
      title: 'Navigation bar',
      children: <Widget>[
        const InfoBanner(
          message: 'The dock has four protected tabs: Home, My List, Sources '
              'and Profile. A separate round button opens the six-section '
              'switcher. Tabs cannot be hidden or reordered in v1, so this '
              'screen is a preview rather than an editor.',
        ),
        const SettingsSectionLabel('Preview'),
        Container(
          key: const ValueKey<String>('dock-preview'),
          padding: const EdgeInsets.all(AppSpacing.x4),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: palette.divider),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: AppSizes.dockWidth +
                    AppSizes.dockMenuGap +
                    AppSizes.dockMenu,
                height: AppSizes.dockHeight,
                child: ShellDock(
                  selectedId: 'home',
                  onSelect: (DockTabInfo tab) {},
                  onMenu: () {},
                  interactive: false,
                ),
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
            const SettingsTile(
              icon: Icons.menu_rounded,
              title: 'Section switcher',
              subtitle: 'Anime, Movies & Series, Manga, Novels, Songs, Visuals',
            ),
          ],
        ),
        const SettingsSectionLabel('Style'),
        SettingsCard(
          children: const <Widget>[
            SettingsTile(
              icon: Icons.blur_on_rounded,
              title: 'Liquid glass',
              subtitle: 'Blurred translucent dock, top-bar actions and popup',
            ),
            SettingsTile(
              icon: Icons.straighten_rounded,
              title: 'Dock geometry',
              subtitle: '261 × 62 dp pill + 45 dp menu · 24 dp icons',
            ),
            SettingsTile(
              icon: Icons.touch_app_outlined,
              title: 'Active tab',
              subtitle: 'Violet icon and white label · no active pill',
            ),
          ],
        ),
      ],
    );
  }
}
