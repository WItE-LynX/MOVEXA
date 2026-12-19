import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/navigation/app_navigator.dart';
import '../../core/navigation/app_route.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/title_resolver.dart';
import '../detail/title_detail_screen.dart';
import 'data/mock_notifications.dart';

/// S14 - Notifications.
///
/// A local fixture inbox: no push permission, delivery channel, server row or
/// network request exists. Tapping a row routes to the closest real local
/// destination and persisted read/dismissed state keeps the list honest.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, this.demoInbox = !kReleaseMode});

  /// Debug/profile fixture inbox. Release builds show the designed empty state
  /// until accounts and server events exist.
  final bool demoInbox;

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final List<MockNotification> all =
        demoInbox ? mockNotifications() : const <MockNotification>[];
    final List<MockNotification> visible = all.where((MockNotification item) {
      if (settings.isNotificationDismissed(item.id)) return false;
      final MyActivityNotification? social = item.socialKind;
      if (social != null && !settings.isMyActivityNotificationEnabled(social)) {
        return false;
      }
      if (settings.showsAdultContent) return true;
      final String? titleId = item.titleId;
      if (titleId == null) return true;
      final CatalogueEntry? entry = resolveCatalogueEntry(settings, titleId);
      return entry == null || !entry.title.adultRated;
    }).toList(growable: false);
    final List<String> visibleIds =
        visible.map((MockNotification item) => item.id).toList(growable: false);
    final int unread = visible
        .where((MockNotification item) => !settings.isNotificationRead(item.id))
        .length;

    return AppPageScaffold(
      key: const ValueKey<String>('notifications-screen'),
      title: 'Notifications',
      actions: <Widget>[
        IconButton(
          key: const ValueKey<String>('notifications-mark-all'),
          tooltip: 'Mark all read',
          onPressed: unread == 0
              ? null
              : () => settings.markAllNotificationsRead(visibleIds),
          icon: const Icon(Icons.done_all_rounded),
        ),
        PopupMenuButton<_InboxAction>(
          key: const ValueKey<String>('notifications-menu'),
          tooltip: 'Inbox options',
          onSelected: (_InboxAction action) {
            if (action == _InboxAction.clear) {
              _clear(context, settings, visibleIds);
            }
          },
          itemBuilder: (BuildContext context) => <PopupMenuEntry<_InboxAction>>[
            const PopupMenuItem<_InboxAction>(
              value: _InboxAction.clear,
              child: Text('Clear inbox'),
            ),
          ],
        ),
      ],
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageInset,
              AppSpacing.x2,
              AppSpacing.pageInset,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                InfoBanner(
                  message: demoInbox
                      ? 'This inbox is local fixture data. No push '
                          'permission is requested, nothing is delivered, and '
                          'no notification leaves this device.'
                      : 'Notification delivery starts with accounts. This '
                          'release build has no push channel, server events or '
                          'fake inbox rows.',
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    key: const ValueKey<String>('notifications-settings'),
                    onPressed: () => AppNavigator.push(
                      context,
                      AppRoute.s87Notifications,
                    ),
                    icon: const Icon(Icons.tune_rounded, size: 18),
                    label: const Text('Notification settings'),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: LocalLoader(
              child: visible.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.only(bottom: AppSpacing.x8),
                      children: <Widget>[
                        AppEmptyView(
                          icon: Icons.notifications_none_rounded,
                          title: 'No notifications',
                          message: demoInbox
                              ? 'The local inbox is empty. Push delivery is '
                                  'not part of this build; samples can be '
                                  'restored at any time.'
                              : 'Push delivery, replies and likes arrive with '
                                  'accounts. This build has no fake events.',
                          actionLabel:
                              demoInbox ? 'Restore local samples' : null,
                          onAction: demoInbox
                              ? () => settings.restoreNotificationSamples(
                                    all.map((MockNotification item) => item.id),
                                  )
                              : null,
                        ),
                      ],
                    )
                  : _NotificationList(
                      notifications: visible,
                      settings: settings,
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.pageInset,
                        AppSpacing.x2,
                        AppSpacing.pageInset,
                        AppSpacing.x8,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _clear(
    BuildContext context,
    AppSettingsController settings,
    List<String> ids,
  ) async {
    if (ids.isEmpty) return;
    final bool confirmed = await showAppDialog(
      context,
      title: 'Clear notifications?',
      message: 'The local fixture rows are hidden until you restore samples. '
          'Notification preferences and your library are unchanged.',
      confirmLabel: 'Clear',
      destructive: true,
    );
    if (!confirmed) return;
    settings.clearNotificationInbox(ids);
  }
}

enum _InboxAction { clear }

class _NotificationList extends StatelessWidget {
  const _NotificationList({
    required this.notifications,
    required this.settings,
    required this.padding,
  });

  final List<MockNotification> notifications;
  final AppSettingsController settings;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final List<Widget> rows = <Widget>[];
    String? lastDay;
    for (final MockNotification item in notifications) {
      final String day = notificationDayLabel(item.at);
      if (day != lastDay) {
        lastDay = day;
        rows.add(
          Padding(
            padding: EdgeInsets.only(
              top: rows.isEmpty ? 0 : AppSpacing.x4,
              bottom: AppSpacing.x2,
            ),
            child: Text(day, style: AppText.title),
          ),
        );
      }
      rows.add(
        _NotificationTile(
          key: ValueKey<String>('notification-${item.id}'),
          notification: item,
          read: settings.isNotificationRead(item.id),
          onTap: () => _open(context, settings, item),
        ),
      );
    }
    return ListView(
      key: const ValueKey<String>('notifications-list'),
      padding: padding,
      children: rows,
    );
  }

  void _open(
    BuildContext context,
    AppSettingsController settings,
    MockNotification item,
  ) {
    settings.markNotificationRead(item.id);
    switch (item.destination) {
      case NotificationDestination.title:
        final String? titleId = item.titleId;
        final CatalogueEntry? entry =
            titleId == null ? null : resolveCatalogueEntry(settings, titleId);
        if (entry == null) {
          _deferred(
            context,
            title: 'Title unavailable',
            message: 'This local sample points at a title that is not in the '
                'catalogue.',
          );
          return;
        }
        AppNavigator.pushScreen(context, TitleDetailScreen(entry: entry));
        return;
      case NotificationDestination.downloads:
        AppNavigator.push(context, AppRoute.s07Downloads);
        return;
      case NotificationDestination.notificationSettings:
        AppNavigator.push(context, AppRoute.s87Notifications);
        return;
      case NotificationDestination.privacyCentre:
        AppNavigator.push(context, AppRoute.s80PrivacyCentre);
        return;
      case NotificationDestination.account:
        _deferred(
          context,
          title: 'Account sign-in is not configured',
          message: 'Login, Google sign-in and account notifications are '
              'deferred. Your library, lists and history stay on this device.',
        );
        return;
      case NotificationDestination.comments:
        _deferred(
          context,
          title: 'Comments are deferred',
          message: 'Chat and comments need an account and moderation backend, '
              'so this build stores no social data.',
        );
        return;
      case NotificationDestination.marketing:
        _deferred(
          context,
          title: 'Marketing is opt-in',
          message: 'Marketing notifications are off by default. This build '
              'never requests permission or sends a message.',
        );
        return;
    }
  }

  void _deferred(
    BuildContext context, {
    required String title,
    required String message,
  }) {
    showAppDialog(
      context,
      title: title,
      message: message,
      confirmLabel: 'OK',
      cancelLabel: 'Close',
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    super.key,
    required this.notification,
    required this.read,
    required this.onTap,
  });

  final MockNotification notification;
  final bool read;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppShapes shapes = AppShapes.of(context);
    final Color tint = _tint(palette);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.x3),
      child: Material(
        color: read ? palette.surface : palette.surface2,
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(AppRadius.card * shapes.radiusScale),
          side: BorderSide(
            color: read ? palette.divider : tint.withValues(alpha: 0.34),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.x4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: tint.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.small),
                  ),
                  child: Icon(_icon(), size: 20, color: tint),
                ),
                const SizedBox(width: AppSpacing.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              notification.category.label.toUpperCase(),
                              style: AppText.overline.copyWith(
                                color: tint,
                                letterSpacing: 0.9,
                              ),
                            ),
                          ),
                          if (!read)
                            Container(
                              key: ValueKey<String>(
                                'notification-unread-${notification.id}',
                              ),
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: tint,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        notification.title,
                        style: AppText.rowTitle.copyWith(
                          fontWeight: read ? FontWeight.w600 : FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        notification.body,
                        style: AppText.rowSubtitle.copyWith(height: 1.35),
                      ),
                      const SizedBox(height: AppSpacing.x2),
                      Text(
                        notificationTimeLabel(notification.at),
                        style: AppText.caption.copyWith(
                          color: palette.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _icon() {
    switch (notification.category) {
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

  Color _tint(AppPalette palette) {
    switch (notification.category) {
      case NotificationCategory.newEpisodes:
        return palette.accent;
      case NotificationCategory.recommendations:
        return palette.warning;
      case NotificationCategory.downloads:
        return palette.success;
      case NotificationCategory.comments:
        return palette.textSecondary;
      case NotificationCategory.marketing:
        return palette.textTertiary;
      case NotificationCategory.accountSecurity:
        return palette.accent;
    }
  }
}
