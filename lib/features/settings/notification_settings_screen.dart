import 'package:flutter/material.dart';

import '../../core/services/service_gate.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/settings_widgets.dart';

/// S87 — local notification preferences.
///
/// P2-D25: nine local categories, Account & Security locked on, permission
/// banner is a "Not configured" gate and quiet hours are absent.
class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  void _set(
    BuildContext context,
    AppSettingsController settings,
    NotificationCategory category,
    bool value,
  ) {
    settings.setNotificationEnabled(category, value);
    _saved(context);
  }

  void _saved(BuildContext context) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(content: Text('Notification preference saved')),
    );
  }

  IconData _activityIcon(MyActivityNotification kind) {
    switch (kind) {
      case MyActivityNotification.repliesToMyComments:
        return Icons.reply_rounded;
      case MyActivityNotification.likesOnMyComments:
        return Icons.favorite_border_rounded;
      case MyActivityNotification.likesOnMyReplies:
        return Icons.thumb_up_alt_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    return SettingsPage(
      title: 'Notification settings',
      onReset: settings.resetNotifications,
      resetMessage:
          'Optional categories return off and Account & security stays on. No '
          'system permission is changed.',
      children: <Widget>[
        const InfoBanner(
          message: 'System notification permission is not requested in this '
              'build. In-app preferences are editable and saved locally; no '
              'notification is delivered.',
        ),
        const SettingsSectionLabel('System permission'),
        SettingsCard(
          children: <Widget>[
            SettingsTile(
              key: const ValueKey<String>('notification-permission'),
              icon: Icons.notifications_off_outlined,
              title: 'Notification permission',
              subtitle: 'Requested after the first meaningful action, once '
                  'delivery exists',
              trailing: const StatusPill(
                label: 'Not configured',
                configured: false,
              ),
              onTap: () => showAppDialog(
                context,
                title: 'Notification permission is not wired',
                message: 'This build does not request Android notification '
                    'permission and delivers no notification. When delivery '
                    'exists, the permission request opens the system settings '
                    'route after the first meaningful action.',
                confirmLabel: 'OK',
                cancelLabel: 'Close',
              ),
            ),
          ],
        ),
        const SettingsSectionLabel('Categories'),
        SettingsCard(
          children: <Widget>[
            for (int index = 0;
                index < NotificationCategory.values.length;
                index++) ...<Widget>[
              _CategoryTile(
                category: NotificationCategory.values[index],
                value: settings.isNotificationEnabled(
                  NotificationCategory.values[index],
                ),
                onChanged: NotificationCategory.values[index].locked
                    ? null
                    : (bool value) => _set(
                          context,
                          settings,
                          NotificationCategory.values[index],
                          value,
                        ),
              ),
              if (index < NotificationCategory.values.length - 1)
                Divider(height: 1, color: palette.divider),
            ],
          ],
        ),
        const SettingsSectionLabel(
          'My likes and comments',
          icon: Icons.favorite_border_rounded,
        ),
        SettingsCard(
          children: <Widget>[
            SwitchListTile(
              key: const ValueKey<String>('notification-myActivity'),
              value: settings.myActivityNotificationsEnabled,
              onChanged: (bool value) {
                settings.setMyActivityNotificationsEnabled(value);
                _saved(context);
              },
              title: Text(
                'My likes and comments',
                style: AppText.rowTitle,
              ),
              subtitle: Text(
                'Master switch for replies and likes on your activity',
                style: AppText.rowSubtitle,
              ),
              secondary: Icon(
                Icons.forum_outlined,
                color: palette.textSecondary,
              ),
            ),
            Divider(height: 1, color: palette.divider),
            for (int index = 0;
                index < MyActivityNotification.values.length;
                index++) ...<Widget>[
              SwitchListTile(
                key: ValueKey<String>(
                  'notification-myActivity-'
                  '${MyActivityNotification.values[index].name}',
                ),
                value: settings.myActivitySelection(
                  MyActivityNotification.values[index],
                ),
                onChanged: settings.myActivityNotificationsEnabled
                    ? (bool value) {
                        settings.setMyActivityNotificationEnabled(
                          MyActivityNotification.values[index],
                          value,
                        );
                        _saved(context);
                      }
                    : null,
                title: Text(
                  MyActivityNotification.values[index].label,
                  style: AppText.rowTitle,
                ),
                subtitle: Text(
                  MyActivityNotification.values[index].description,
                  style: AppText.rowSubtitle,
                ),
                secondary: Icon(
                  _activityIcon(MyActivityNotification.values[index]),
                  color: palette.textSecondary,
                ),
              ),
              if (index < MyActivityNotification.values.length - 1)
                Divider(height: 1, color: palette.divider),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.x4,
                AppSpacing.x2,
                AppSpacing.x4,
                AppSpacing.x3,
              ),
              child: Text(
                'The master switch gates all three rows. These preferences '
                'filter the local inbox now; push delivery and server events '
                'arrive with accounts.',
                style: AppText.caption.copyWith(
                  color: palette.textTertiary,
                ),
              ),
            ),
          ],
        ),
        const SettingsSectionLabel('Release alerts'),
        SettingsCard(
          children: const <Widget>[
            SettingsTile(
              icon: Icons.event_note_outlined,
              title: 'Per-series release alerts',
              subtitle: 'Managed from a series page · arrives with schedules',
              trailing: StatusPill(label: 'Later', configured: false),
            ),
          ],
        ),
        Text(
          'Quiet hours and notification badges are not offered until they are '
          'approved.',
          style: AppText.caption.copyWith(color: palette.textTertiary),
        ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.value,
    required this.onChanged,
  });

  final NotificationCategory category;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      key: ValueKey<String>('notification-${category.name}'),
      value: value,
      onChanged: onChanged,
      title: Text(category.label, style: AppText.rowTitle),
      subtitle: Text(
        category.locked
            ? 'Always on · ${category.description}'
            : category.description,
        style: AppText.rowSubtitle,
      ),
      secondary: Icon(
        _iconFor(category),
        color: AppPalette.of(context).textSecondary,
      ),
    );
  }

  IconData _iconFor(NotificationCategory category) {
    switch (category) {
      case NotificationCategory.newEpisodes:
        return Icons.live_tv_outlined;
      case NotificationCategory.recommendations:
        return Icons.auto_awesome_outlined;
      case NotificationCategory.downloads:
        return Icons.download_outlined;
      case NotificationCategory.comments:
        return Icons.comment_outlined;
      case NotificationCategory.marketing:
        return Icons.campaign_outlined;
      case NotificationCategory.accountSecurity:
        return Icons.shield_outlined;
    }
  }
}
