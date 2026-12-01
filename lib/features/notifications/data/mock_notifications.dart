import '../../../core/settings/app_settings.dart';

/// Where a local notification sample leads when tapped.
enum NotificationDestination {
  title,
  downloads,
  notificationSettings,
  privacyCentre,
  account,
  comments,
  marketing,
}

/// One local-only notification fixture.
///
/// No push token, server row or network request exists behind these rows.
class MockNotification {
  const MockNotification({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required this.at,
    required this.destination,
    this.titleId,
  });

  final String id;
  final NotificationCategory category;
  final String title;
  final String body;
  final DateTime at;
  final NotificationDestination destination;
  final String? titleId;
}

/// A deterministic local inbox relative to the current clock. The samples
/// cover every approved category except chat, which is deferred.
List<MockNotification> mockNotifications() {
  final DateTime now = DateTime.now();
  return <MockNotification>[
    MockNotification(
      id: 'notif-astra-7',
      category: NotificationCategory.newEpisodes,
      title: 'Astra Vale · Episode 7 is out',
      body: 'The map redraws at dawn. Continue from your saved position.',
      at: now.subtract(const Duration(hours: 2)),
      destination: NotificationDestination.title,
      titleId: 'astra-vale',
    ),
    MockNotification(
      id: 'notif-glass-recommendation',
      category: NotificationCategory.recommendations,
      title: 'Because you watched Neon Koi',
      body: 'Glass Horizon is a slow-burn sci-fi mystery from the same shelf.',
      at: now.subtract(const Duration(hours: 5)),
      destination: NotificationDestination.title,
      titleId: 'glass-horizon',
    ),
    MockNotification(
      id: 'notif-privacy-check',
      category: NotificationCategory.accountSecurity,
      title: 'Privacy check-up',
      body: 'Review what stays on this device and what is never uploaded.',
      at: now.subtract(const Duration(hours: 9)),
      destination: NotificationDestination.privacyCentre,
    ),
    MockNotification(
      id: 'notif-download-paused',
      category: NotificationCategory.downloads,
      title: 'Download paused',
      body: 'Ink & Iron chapter 12 paused locally. Resume when you are ready.',
      at: now.subtract(const Duration(days: 1, hours: 2)),
      destination: NotificationDestination.downloads,
    ),
    MockNotification(
      id: 'notif-neon-4',
      category: NotificationCategory.newEpisodes,
      title: 'Neon Koi · Episode 4 is out',
      body: 'A stolen melody resurfaces in the rain. Episode 4 is ready.',
      at: now.subtract(const Duration(days: 1, hours: 6)),
      destination: NotificationDestination.title,
      titleId: 'neon-koi',
    ),
    MockNotification(
      id: 'notif-comments',
      category: NotificationCategory.comments,
      title: 'Comments are not available',
      body: 'Social features stay deferred. No comment or profile data exists '
          'on this device.',
      at: now.subtract(const Duration(days: 2)),
      destination: NotificationDestination.comments,
    ),
    MockNotification(
      id: 'notif-marketing',
      category: NotificationCategory.marketing,
      title: 'A quieter MOVEXA',
      body: 'Marketing is opt-in and off by default. This sample explains the '
          'category; nothing is sent.',
      at: now.subtract(const Duration(days: 3)),
      destination: NotificationDestination.marketing,
    ),
    MockNotification(
      id: 'notif-account',
      category: NotificationCategory.accountSecurity,
      title: 'No account is signed in',
      body: 'Login is not configured in this build. Your library and lists '
          'stay local.',
      at: now.subtract(const Duration(days: 4)),
      destination: NotificationDestination.account,
    ),
    MockNotification(
      id: 'notif-moonlit-recommendation',
      category: NotificationCategory.recommendations,
      title: 'Moonlit Diner for tonight',
      body: 'A quiet late-night watch picked from your recent history.',
      at: now.subtract(const Duration(days: 6)),
      destination: NotificationDestination.title,
      titleId: 'moonlit-diner',
    ),
    MockNotification(
      id: 'notif-static-finale',
      category: NotificationCategory.newEpisodes,
      title: 'Static Bloom · Season finale',
      body: 'The town that vanished returns for one last broadcast.',
      at: now.subtract(const Duration(days: 9)),
      destination: NotificationDestination.title,
      titleId: 'static-bloom',
    ),
  ];
}

/// Group label used by the S14 list. The grouping follows the local calendar
/// so a sample never appears under the wrong day.
String notificationDayLabel(DateTime value, {DateTime? now}) {
  final DateTime current = now ?? DateTime.now();
  final DateTime today = DateTime(current.year, current.month, current.day);
  final DateTime day = DateTime(value.year, value.month, value.day);
  final int diff = today.difference(day).inDays;
  if (diff <= 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (diff < 7) return 'This week';
  return 'Earlier';
}

String notificationTimeLabel(DateTime value, {DateTime? now}) {
  final DateTime current = now ?? DateTime.now();
  final Duration age = current.difference(value);
  if (age.inMinutes < 60) return '${age.inMinutes.clamp(1, 59)}m ago';
  if (age.inHours < 24) return '${age.inHours}h ago';
  if (age.inDays < 7) return '${age.inDays}d ago';
  return '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}';
}
