import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';

class CustomiseHomeScreen extends StatelessWidget {
  const CustomiseHomeScreen({super.key});

  static const List<SettingsOrderItem> _rows = <SettingsOrderItem>[
    SettingsOrderItem(
      id: 'continue',
      title: 'Continue Watching',
      subtitle: 'Resume progress for video, manga and novels',
      icon: Icons.play_circle_outline_rounded,
    ),
    SettingsOrderItem(
      id: 'trending',
      title: 'Trending Now',
      subtitle: 'What is popular today',
      icon: Icons.trending_up_rounded,
    ),
    SettingsOrderItem(
      id: 'popular',
      title: 'Popular This Week',
      subtitle: 'Weekly favourites',
      icon: Icons.local_fire_department_outlined,
    ),
    SettingsOrderItem(
      id: 'recent',
      title: 'Recently Released',
      subtitle: 'New episodes and chapters',
      icon: Icons.new_releases_outlined,
    ),
    SettingsOrderItem(
      id: 'topRated',
      title: 'Top Rated',
      subtitle: 'Highest-rated titles in the catalogue',
      icon: Icons.star_outline_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final Map<String, SettingsOrderItem> byId = <String, SettingsOrderItem>{
      for (final SettingsOrderItem item in _rows) item.id: item,
    };
    final List<SettingsOrderItem> items = settings.homeRowsOrder
        .map((String id) => byId[id])
        .whereType<SettingsOrderItem>()
        .toList(growable: false);

    void reject() {
      final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(content: Text('Keep at least one Home row visible.')),
      );
    }

    return SettingsPage(
      title: 'Customise Home',
      onReset: settings.resetHomeRows,
      resetMessage:
          'The five recommendation rows return to their default order and '
          'become visible. The hero and Watch List are unchanged.',
      children: <Widget>[
        const InfoBanner(
          message: 'The hero and Home Watch List are fixed. Reorder or hide '
              'the five recommendation rows below; changes apply immediately.',
        ),
        const SettingsSectionLabel('Fixed rows'),
        SettingsCard(
          children: const <Widget>[
            SettingsTile(
              icon: Icons.slideshow_rounded,
              title: 'Hero carousel',
              subtitle: 'Always first · cannot be hidden',
              trailing: Icon(Icons.lock_outline_rounded),
            ),
            SettingsTile(
              icon: Icons.bookmark_border_rounded,
              title: 'Watch List',
              subtitle: 'Always below the hero · See All opens History',
              trailing: Icon(Icons.lock_outline_rounded),
            ),
          ],
        ),
        const SettingsSectionLabel('Recommendation rows'),
        SettingsOrderList(
          items: items,
          hidden: settings.homeRowsHidden,
          onToggle: (String id) {
            final bool changed = settings.toggleHomeRowHidden(id);
            if (!changed) reject();
            return changed;
          },
          onMove: settings.moveHomeRow,
        ),
        Text(
          'Home uses fictional local data in this build. Row order is applied '
          'immediately on the Home tab.',
          style: AppText.caption.copyWith(color: palette.textTertiary),
        ),
      ],
    );
  }
}
