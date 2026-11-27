import 'package:flutter/material.dart';

import '../../core/services/service_gate.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/settings_widgets.dart';

class AppFaceScreen extends StatelessWidget {
  const AppFaceScreen({super.key});

  Future<void> _choose(
    BuildContext context,
    AppSettingsController settings,
    AppFace face,
  ) async {
    if (settings.appFace == face) return;
    final bool classic = face == AppFace.classic;
    final bool confirmed = await showAppDialog(
      context,
      title: classic ? 'Use the Classic icon?' : 'Use the ${face.label} icon?',
      message: classic
          ? 'The Classic launcher icon is the original MOVEXA mark. The '
              'in-app preview changes now. Native launcher switching is not '
              'part of this build, so the app will not restart.'
          : 'The ${face.label} launcher icon will be selected. The in-app '
              'preview changes now. Native launcher switching is not part of '
              'this build, so the app will not restart.',
      confirmLabel: 'Use ${face.label}',
    );
    if (!confirmed) return;
    settings.setAppFace(face);
    if (!context.mounted) return;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          '${face.label} selected. Native icon switching arrives in a later '
          'phase.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    return SettingsPage(
      title: 'App face',
      onReset: settings.resetAppFace,
      resetMessage:
          'The default launcher preview returns. Native icon switching is not '
          'wired in this build.',
      children: <Widget>[
        const InfoBanner(
          message: 'Choose the launcher icon preview. All three MOVEXA icon '
              'variants are bundled. The native alias switch is deferred, so '
              'Android will not change the home-screen icon in this build.',
        ),
        const SettingsSectionLabel('Launcher icon'),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (final AppFace face in AppFace.values) ...<Widget>[
              Expanded(
                child: _FaceCard(
                  face: face,
                  selected: settings.appFace == face,
                  onTap: () => _choose(context, settings, face),
                ),
              ),
              if (face != AppFace.values.last)
                const SizedBox(width: AppSpacing.x3),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.x4),
        const SettingsSectionLabel('Splash & banner'),
        SettingsCard(
          children: <Widget>[
            SettingsTile(
              icon: Icons.wallpaper_rounded,
              title: 'Launch screen',
              subtitle: 'Bundled launch background · follows the system theme',
              trailing: const StatusPill(
                label: 'Bundled',
                configured: true,
              ),
            ),
            SettingsTile(
              icon: Icons.tv_rounded,
              title: 'TV banner',
              subtitle: 'A MOVEXA banner is generated from the icon art',
              trailing: const StatusPill(
                label: 'Bundled',
                configured: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x4),
        const SettingsSectionLabel('Previews'),
        Container(
          padding: const EdgeInsets.all(AppSpacing.x4),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: palette.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Splash preview', style: AppText.rowLabel),
              const SizedBox(height: AppSpacing.x2),
              Container(
                height: AppSizes.profileTile,
                decoration: BoxDecoration(
                  color: palette.bg,
                  borderRadius: BorderRadius.circular(AppRadius.small),
                  border: Border.all(color: palette.divider),
                ),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.small),
                        child: Image.asset(
                          settings.appFace.asset,
                          width: AppSpacing.x8,
                          height: AppSpacing.x8,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.x3),
                      Text(
                        'MOVEXA',
                        style: AppText.barTitle.copyWith(letterSpacing: 3),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.x3),
              Text('Banner preview', style: AppText.rowLabel),
              const SizedBox(height: AppSpacing.x2),
              Container(
                height: AppSizes.settingsRowHeight,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: palette.surface2,
                  borderRadius: BorderRadius.circular(AppRadius.small),
                  border: Border.all(color: palette.divider),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.x4,
                ),
                alignment: Alignment.centerLeft,
                child: Text(
                  'MOVEXA · static banner placeholder',
                  style: AppText.caption.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        Text(
          'The old product banner is not bundled. Native icon-channel '
          'handling is recorded as a later-phase item.',
          style: AppText.caption.copyWith(color: palette.textTertiary),
        ),
      ],
    );
  }
}

class _FaceCard extends StatelessWidget {
  const _FaceCard({
    required this.face,
    required this.selected,
    required this.onTap,
  });

  final AppFace face;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: '${face.label} app icon',
      child: Material(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.card),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.x3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(
                color: selected ? palette.accent : palette.divider,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.poster),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Image.asset(
                      face.asset,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.x2),
                Text(
                  face.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.rowSubtitle,
                ),
                const SizedBox(height: 2),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      size: 15,
                      color:
                          selected ? palette.accent : palette.textTertiary,
                    ),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        selected ? 'Selected' : 'Choose',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                          color: selected
                              ? palette.accent
                              : palette.textSecondary,
                          fontSize: AppText.overline.fontSize!,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
