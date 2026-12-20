import 'package:flutter/material.dart';

import '../../core/notifications/push_service.dart';
import '../../core/services/service_gate.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/settings_widgets.dart';

/// S87 — local notification preferences plus the free FCM permission.
///
/// P2-D25 kept nine local categories, Account & Security locked on and no
/// system permission. Google login now brings Firebase with it, so the
/// permission row reflects the real Android state and can request it.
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

  String _permissionBanner(PushPermissionStatus status) {
    switch (status) {
      case PushPermissionStatus.unavailable:
        return 'Push delivery is not configured in this build. Local '
            'preferences still save, but no notification is delivered.';
      case PushPermissionStatus.notRequested:
        return 'Allow Android notifications to receive release, download and '
            'account alerts. Nothing is requested until you tap below.';
      case PushPermissionStatus.granted:
        return 'Android notifications are allowed. Background messages appear '
            'in the system tray; messages received in-app appear as a banner.';
      case PushPermissionStatus.denied:
        return 'Android notifications are denied. Tap the permission row to '
            'ask again, or enable MOVEXA in system settings.';
      case PushPermissionStatus.deniedPermanently:
        return 'Android notifications are blocked. Enable MOVEXA notifications '
            'from system settings to receive alerts.';
    }
  }

  ({String label, String subtitle, IconData icon, bool configured})
      _permissionCopy(PushPermissionStatus status) {
    switch (status) {
      case PushPermissionStatus.unavailable:
        return (
          label: 'Not configured',
          subtitle: 'Firebase push is unavailable in this build',
          icon: Icons.notifications_off_outlined,
          configured: false,
        );
      case PushPermissionStatus.notRequested:
        return (
          label: 'Not enabled',
          subtitle: 'Tap to allow Android notifications',
          icon: Icons.notifications_none_outlined,
          configured: false,
        );
      case PushPermissionStatus.granted:
        return (
          label: 'Enabled',
          subtitle: 'Release, download and account alerts can arrive',
          icon: Icons.notifications_active_outlined,
          configured: true,
        );
      case PushPermissionStatus.denied:
        return (
          label: 'Denied',
          subtitle: 'Tap to ask Android again',
          icon: Icons.notifications_off_outlined,
          configured: false,
        );
      case PushPermissionStatus.deniedPermanently:
        return (
          label: 'Blocked',
          subtitle: 'Enable MOVEXA notifications in Android settings',
          icon: Icons.notifications_off_outlined,
          configured: false,
        );
    }
  }

  Future<void> _managePermission(
    BuildContext context,
    PushPermissionStatus status,
  ) async {
    switch (status) {
      case PushPermissionStatus.unavailable:
        await showAppDialog(
          context,
          title: 'Push is not configured',
          message: 'This build could not start Firebase Messaging. Add '
              'android/app/google-services.json and rebuild.',
          confirmLabel: 'OK',
          cancelLabel: 'Close',
        );
        return;
      case PushPermissionStatus.granted:
        await showAppDialog(
          context,
          title: 'Notifications are enabled',
          message: 'MOVEXA can show release, download and account alerts. You '
              'can turn them off in Android settings at any time.',
          confirmLabel: 'OK',
          cancelLabel: 'Close',
        );
        return;
      case PushPermissionStatus.deniedPermanently:
        final bool open = await showAppDialog(
          context,
          title: 'Notifications are blocked',
          message: 'Android will not show another prompt. Open system settings '
              'and allow notifications for MOVEXA.',
          confirmLabel: 'Open settings',
          cancelLabel: 'Close',
        );
        if (open) {
          await MovexaPush.instance.openSystemSettings();
        }
        return;
      case PushPermissionStatus.notRequested:
      case PushPermissionStatus.denied:
        final PushPermissionStatus next =
            await MovexaPush.instance.requestPermission();
        if (!context.mounted) return;
        if (next == PushPermissionStatus.deniedPermanently) {
          await _managePermission(context, next);
          return;
        }
        final String message = switch (next) {
          PushPermissionStatus.granted => 'Notifications are enabled.',
          PushPermissionStatus.denied =>
            'Notifications are still denied. Tap the row again or enable '
                'MOVEXA in Android settings.',
          PushPermissionStatus.notRequested =>
            'Android did not show the permission prompt.',
          PushPermissionStatus.unavailable =>
            'Push is not configured in this build.',
          PushPermissionStatus.deniedPermanently => '',
        };
        final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(SnackBar(content: Text(message)));
    }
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
        ValueListenableBuilder<PushPermissionStatus>(
          valueListenable: MovexaPush.instance.permission,
          builder: (BuildContext context, PushPermissionStatus status, _) {
            return InfoBanner(message: _permissionBanner(status));
          },
        ),
        const SettingsSectionLabel('System permission'),
        SettingsCard(
          children: <Widget>[
            ValueListenableBuilder<PushPermissionStatus>(
              valueListenable: MovexaPush.instance.permission,
              builder: (BuildContext context, PushPermissionStatus status, _) {
                final ({
                  String label,
                  String subtitle,
                  IconData icon,
                  bool configured,
                }) copy = _permissionCopy(status);
                return SettingsTile(
                  key: const ValueKey<String>('notification-permission'),
                  icon: copy.icon,
                  title: 'Notification permission',
                  subtitle: copy.subtitle,
                  trailing: StatusPill(
                    label: copy.label,
                    configured: copy.configured,
                  ),
                  onTap: () => _managePermission(context, status),
                );
              },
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
                'filter push messages received while MOVEXA is open; Android '
                'paints background notifications from the system tray.',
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
