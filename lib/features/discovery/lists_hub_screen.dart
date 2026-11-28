import 'package:flutter/material.dart';

import '../../core/navigation/app_navigator.dart';
import '../../core/navigation/app_route.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/settings_widgets.dart';
import '../library/downloads_screen.dart';
import '../library/history_screen.dart';
import '../library/recycle_bin_screen.dart';
import 'genres_screen.dart';
import 'schedule_screen.dart';

/// S13 - Lists hub.
///
/// Shared watchlists are deferred by D-TOK-16 and are not shown. Songs and
/// Visuals were removed from v1 by D-TOK-31.
class ListsHubScreen extends StatelessWidget {
  const ListsHubScreen({super.key});

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Scaffold(
      key: const ValueKey<String>('lists-hub-screen'),
      backgroundColor: palette.bg,
      appBar: AppBar(title: const Text('Schedule & lists')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x4,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: <Widget>[
          const SettingsSectionLabel('Discover'),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                key: const ValueKey<String>('lists-schedule'),
                icon: Icons.calendar_month_rounded,
                title: 'Schedule',
                subtitle: 'Local release calendar and per-series alerts',
                onTap: () => _push(context, const ScheduleScreen()),
              ),
              SettingsTile(
                key: const ValueKey<String>('lists-genres'),
                icon: Icons.sell_outlined,
                title: 'Genres',
                subtitle: 'Browse the active content section',
                onTap: () => _push(context, const GenresScreen()),
              ),
              SettingsTile(
                key: const ValueKey<String>('lists-history'),
                icon: Icons.history_rounded,
                title: 'History',
                subtitle: 'Local viewing and reading progress',
                onTap: () => _push(context, const HistoryScreen()),
              ),
            ],
          ),
          const SettingsSectionLabel('Library'),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                key: const ValueKey<String>('lists-my-list'),
                icon: Icons.bookmark_border_rounded,
                title: 'My List',
                subtitle: 'All saved items and per-type lists',
                onTap: () => AppNavigator.push(context, AppRoute.s06MyList),
              ),
              SettingsTile(
                key: const ValueKey<String>('lists-downloads'),
                icon: Icons.download_outlined,
                title: 'Downloads',
                subtitle: 'Local download shell',
                onTap: () => _push(context, const DownloadsScreen()),
              ),
              SettingsTile(
                key: const ValueKey<String>('lists-recycle'),
                icon: Icons.delete_outline_rounded,
                title: 'Recycle Bin',
                subtitle: 'Restore deleted library items',
                onTap: () => _push(context, const RecycleBinScreen()),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
