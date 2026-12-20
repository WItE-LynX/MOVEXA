import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';

class TapZonesScreen extends StatelessWidget {
  const TapZonesScreen({super.key});

  static const Map<TapAction, String> _labels = <TapAction, String>{
    TapAction.previousPage: 'Previous page',
    TapAction.nextPage: 'Next page',
    TapAction.previousChapter: 'Previous chapter',
    TapAction.nextChapter: 'Next chapter',
    TapAction.toggleControls: 'Toggle controls',
    TapAction.none: 'Do nothing',
  };

  static String labelFor(TapAction action) => _labels[action]!;

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final bool conflict = settings.tapLeft == settings.tapCenter ||
        settings.tapCenter == settings.tapRight ||
        settings.tapLeft == settings.tapRight;
    return SettingsPage(
      title: 'Tap zones',
      onReset: settings.resetTapZones,
      resetMessage:
          'Left returns to previous page, centre to toggle controls and right '
          'to next page.',
      children: <Widget>[
        const InfoBanner(
          message: 'Choose what a tap does in each third of the manga reader. '
              'The diagram shows the current layout.',
        ),
        if (conflict)
          const InfoBanner(
            message: 'Two zones share the same action. Each zone still has an '
                'action; change one if you want distinct tap behaviour.',
          ),
        const SettingsSectionLabel('Diagram'),
        Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.x4),
          height: 132,
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: palette.divider),
          ),
          child: Row(
            children: <Widget>[
              _ZoneSlice(
                label: 'Left',
                action: labelFor(settings.tapLeft),
                icon: Icons.chevron_left_rounded,
                showStartBorder: false,
              ),
              _ZoneSlice(
                label: 'Centre',
                action: labelFor(settings.tapCenter),
                icon: Icons.touch_app_outlined,
                accent: true,
              ),
              _ZoneSlice(
                label: 'Right',
                action: labelFor(settings.tapRight),
                icon: Icons.chevron_right_rounded,
                showStartBorder: false,
              ),
            ],
          ),
        ),
        const SettingsSectionLabel('Actions'),
        _TapZoneCard(
          title: 'Left third',
          subtitle: 'Default: previous page',
          zone: TapZone.left,
          value: settings.tapLeft,
          onChanged: settings.setTapAction,
        ),
        _TapZoneCard(
          title: 'Centre third',
          subtitle: 'Default: toggle controls',
          zone: TapZone.center,
          value: settings.tapCenter,
          onChanged: settings.setTapAction,
        ),
        _TapZoneCard(
          title: 'Right third',
          subtitle: 'Default: next page',
          zone: TapZone.right,
          value: settings.tapRight,
          onChanged: settings.setTapAction,
        ),
        Text(
          'Zones swap under right-to-left reading. A tap in the manga reader '
          'runs the action shown above.',
          style: AppText.caption.copyWith(color: palette.textTertiary),
        ),
      ],
    );
  }
}

class _TapZoneCard extends StatelessWidget {
  const _TapZoneCard({
    required this.title,
    required this.subtitle,
    required this.zone,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final TapZone zone;
  final TapAction value;
  final void Function(TapZone zone, TapAction action) onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return SettingsCard(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.all(AppSpacing.x4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: AppText.rowLabel),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppText.caption.copyWith(
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.x3),
              Wrap(
                spacing: AppSpacing.x2,
                runSpacing: AppSpacing.x2,
                children: <Widget>[
                  for (final TapAction action in TapAction.values)
                    ChoiceChip(
                      key: ValueKey<String>('tap-${zone.name}-${action.name}'),
                      label: Text(TapZonesScreen.labelFor(action)),
                      selected: action == value,
                      showCheckmark: false,
                      onSelected: (_) => onChanged(zone, action),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ZoneSlice extends StatelessWidget {
  const _ZoneSlice({
    required this.label,
    required this.action,
    required this.icon,
    this.accent = false,
    this.showStartBorder = true,
  });

  final String label;
  final String action;
  final IconData icon;
  final bool accent;
  final bool showStartBorder;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.x2),
        decoration: BoxDecoration(
          color: accent
              ? palette.accent.withValues(alpha: 0.1)
              : AppColors.transparent,
          border: Border(
            left: showStartBorder
                ? BorderSide(color: palette.divider)
                : BorderSide.none,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              icon,
              color: accent ? palette.accent : palette.textSecondary,
            ),
            const SizedBox(height: AppSpacing.x1),
            Text(
              label,
              style: AppText.caption.copyWith(
                color: accent ? palette.accent : palette.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              action,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(
                color: palette.textSecondary,
                fontSize: AppText.caption.fontSize!,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
