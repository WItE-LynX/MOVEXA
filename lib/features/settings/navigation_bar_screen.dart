import 'package:flutter/material.dart';

import '../../core/navigation/app_route.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';

class NavigationBarScreen extends StatelessWidget {
  const NavigationBarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final Map<String, DockTabInfo> tabs = <String, DockTabInfo>{
      for (final DockTabInfo tab in dockTabInfos) tab.id: tab,
    };
    final List<SettingsOrderItem> items = settings.dockOrder
        .map(
          (String id) => SettingsOrderItem(
            id: id,
            title: tabs[id]?.label ?? id,
            subtitle: 'Dock tab',
          ),
        )
        .toList(growable: false);

    void reject(String message) {
      final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }

    return SettingsPage(
      title: 'Navigation bar',
      children: <Widget>[
        const InfoBanner(
          message: 'Choose which tabs appear in the MOVEXA dock and their '
              'order. At least two tabs stay visible, and Home and Settings '
              'cannot both be hidden.',
        ),
        const SettingsSectionLabel('Live preview'),
        Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.x4),
          padding: const EdgeInsets.all(AppSpacing.x4),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: palette.divider),
          ),
          child: Column(
            children: <Widget>[
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 367),
                  child: Container(
                    height: AppSpacing.dockHeight,
                    decoration: BoxDecoration(
                      color: palette.surface2,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(color: palette.divider),
                    ),
                    child: Row(
                      children: <Widget>[
                        for (final String id in settings.visibleDockOrder)
                          Expanded(
                            child: Center(
                              child: Container(
                                width: 58,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: id == 'home'
                                      ? palette.accent
                                      : AppColors.transparent,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                ),
                                child: Center(
                                  child: Image.asset(
                                    tabs[id]?.asset ??
                                        'assets/icons/house.png',
                                    width: 21,
                                    height: 21,
                                    color: id == 'home'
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
              const SizedBox(height: AppSpacing.x3),
              Text(
                '${settings.visibleDockOrder.length} visible tabs · Home is '
                'shown selected for preview only',
                style: AppText.caption.copyWith(color: palette.textSecondary),
              ),
            ],
          ),
        ),
        const SettingsSectionLabel('Tabs'),
        SettingsOrderList(
          items: items,
          hidden: settings.dockHidden,
          onToggle: (String id) {
            final bool changed = settings.toggleDockHidden(id);
            if (!changed) {
              reject(
                'Keep at least two tabs, including one of Home or Settings.',
              );
            }
            return changed;
          },
          onMove: settings.moveDockTab,
          onReset: settings.resetDock,
        ),
        Text(
          'The dock is a custom pill surface, not a Material NavigationBar. '
          'Order and visibility are saved on this device.',
          style: AppText.caption.copyWith(color: palette.textTertiary),
        ),
      ],
    );
  }
}
