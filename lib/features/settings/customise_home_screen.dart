import 'package:flutter/material.dart';

import '../../core/content/content_type.dart';
import '../../core/content/rail_catalogue.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';

/// CR-04 — Customise Home.
///
/// Lists every rail in the active catalogue for one content type. The type
/// selector changes only this editor; it does not switch the app's active type.
/// Order and visibility persist per type.
class CustomiseHomeScreen extends StatefulWidget {
  const CustomiseHomeScreen({super.key});

  @override
  State<CustomiseHomeScreen> createState() => _CustomiseHomeScreenState();
}

class _CustomiseHomeScreenState extends State<CustomiseHomeScreen> {
  ContentType? _type;

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final ContentType type = _type ?? settings.contentType;
    final Map<String, RailDefinition> byId = <String, RailDefinition>{
      for (final RailDefinition rail in homeRailsFor(type)) rail.id: rail,
    };
    final List<SettingsOrderItem> items = settings
        .homeRowsOrderFor(type)
        .map((String id) => byId[id])
        .whereType<RailDefinition>()
        .map(
          (RailDefinition rail) => SettingsOrderItem(
            id: rail.id,
            title: rail.title,
            subtitle: rail.subtitle,
            icon: rail.icon,
          ),
        )
        .toList(growable: false);

    void reject() {
      final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(content: Text('Keep at least one Home rail visible.')),
      );
    }

    return SettingsPage(
      title: 'Customise Home',
      onReset: () => settings.resetHomeRowsFor(type),
      resetMessage:
          'The ${type.label} rails return to their default order and become '
          'visible. Other content types keep their own arrangement.',
      children: <Widget>[
        InfoBanner(
          message: '${homeRailsFor(type).length} rails are available for '
              '${type.label}. Reorder or hide any rail; at least one stays '
              'visible. Changes apply the next time that type is active.',
        ),
        const SettingsSectionLabel('Content type'),
        SettingsCard(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(AppSpacing.x4),
              child: SettingsSegmented<ContentType>(
                key: const ValueKey<String>('customise-home-type'),
                options: <SettingsSegmentedOption<ContentType>>[
                  for (final ContentType option in ContentType.values)
                    SettingsSegmentedOption<ContentType>(
                      option,
                      option.shortLabel,
                    ),
                ],
                value: type,
                onChanged: (ContentType value) => setState(() => _type = value),
              ),
            ),
          ],
        ),
        const SettingsSectionLabel('Fixed rows'),
        SettingsCard(
          children: <Widget>[
            const SettingsTile(
              icon: Icons.slideshow_rounded,
              title: 'Hero carousel',
              subtitle: 'Always first · cannot be hidden',
              trailing: Icon(Icons.lock_outline_rounded),
            ),
            SettingsTile(
              icon: type.isReading
                  ? Icons.menu_book_rounded
                  : Icons.play_circle_outline_rounded,
              title: type.continueLabel,
              subtitle: 'Shown only when a title is 5–95 % complete',
              trailing: const Icon(Icons.lock_outline_rounded),
            ),
            if (type == ContentType.movieTv)
              const SettingsTile(
                icon: Icons.live_tv_outlined,
                title: 'Streaming services',
                subtitle: 'Movies & Series only · local provider catalogues',
                trailing: Icon(Icons.lock_outline_rounded),
              ),
          ],
        ),
        SettingsSectionLabel('${type.label} rails'),
        SettingsOrderList(
          items: items,
          hidden: settings.homeRowsHiddenFor(type),
          onToggle: (String id) {
            final bool changed = settings.toggleHomeRowHiddenFor(type, id);
            if (!changed) reject();
            return changed;
          },
          onMove: (int index, int delta) =>
              settings.moveHomeRowFor(type, index, delta),
        ),
        Text(
          'Home uses fictional local data in this build. Rail order is stored '
          'per content type and applied immediately on the Home tab.',
          style: AppText.caption.copyWith(color: palette.textTertiary),
        ),
      ],
    );
  }
}
