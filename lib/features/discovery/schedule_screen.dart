import 'package:flutter/material.dart';

import '../../core/content/content_type.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/content_widgets.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../catalogue/data/mock_library.dart';
import '../detail/title_detail_screen.dart';

/// S09 - Schedule.
///
/// A local month calendar plus a day list. Alerts are local opt-ins; no
/// notification permission or network refresh is used in Phase 3.
class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  late DateTime _selected = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );
  bool _myListOnly = false;
  bool _initialised = false;
  final Set<String> _alerts = <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialised) return;
    _initialised = true;
    MockLibrary.ensureSeeded(AppSettingsScope.of(context));
  }

  List<MockRelease> _releases(AppSettingsController settings) {
    final List<MockRelease> all = MockLibrary.releases();
    if (!settings.profileKidsMode) return all;
    return all.where((MockRelease release) {
      final CatalogueEntry? entry = MockCatalogue.entryFor(release.id);
      return entry == null || !entry.title.adultRated;
    }).toList(growable: false);
  }

  bool _hasRelease(DateTime day, AppSettingsController settings) {
    return _releases(settings).any((release) => _sameDay(release.day, day));
  }

  bool _sameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  void _changeMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      _selected = DateTime(_month.year, _month.month, 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final List<MockRelease> releases = _releases(settings).where((release) {
      if (!_sameDay(release.day, _selected)) return false;
      if (_myListOnly && !settings.isSaved(release.id)) return false;
      return true;
    }).toList(growable: false);

    return Scaffold(
      key: const ValueKey<String>('schedule-screen'),
      backgroundColor: palette.bg,
      appBar: AppBar(
        title: const Text('Schedule'),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.x4),
            child: Center(
              child: FilterChip(
                key: const ValueKey<String>('schedule-mylist'),
                selected: _myListOnly,
                onSelected: (bool value) => setState(() => _myListOnly = value),
                label: const Text('My List'),
                avatar: const Icon(Icons.bookmark_border_rounded, size: 16),
              ),
            ),
          ),
        ],
      ),
      body: LocalLoader(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageInset,
            0,
            AppSpacing.pageInset,
            AppSpacing.x8,
          ),
          children: <Widget>[
            _MonthHeader(
              month: _month,
              onPrevious: () => _changeMonth(-1),
              onNext: () => _changeMonth(1),
            ),
            const SizedBox(height: AppSpacing.x2),
            _WeekdayHeader(palette: palette),
            const SizedBox(height: AppSpacing.x1),
            _MonthGrid(
              month: _month,
              selected: _selected,
              hasRelease: (DateTime day) => _hasRelease(day, settings),
              onSelected: (DateTime day) => setState(() => _selected = day),
            ),
            const SizedBox(height: AppSpacing.x4),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    _selectedLabel(_selected),
                    style: AppText.title,
                  ),
                ),
                MetaPill(
                  label: '${releases.length} releases',
                  color: palette.accent,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.x2),
            if (releases.isEmpty)
              Container(
                padding: const EdgeInsets.all(AppSpacing.x5),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: palette.divider),
                ),
                child: Column(
                  children: <Widget>[
                    Icon(
                      Icons.event_busy_outlined,
                      size: AppSizes.statusIcon,
                      color: palette.textTertiary,
                    ),
                    const SizedBox(height: AppSpacing.x2),
                    Text(
                      _myListOnly
                          ? 'No saved series release on this day'
                          : 'No releases on this day',
                      style: AppText.headline,
                    ),
                    const SizedBox(height: AppSpacing.x1),
                    Text(
                      'Pick another date or turn off the My List filter.',
                      textAlign: TextAlign.center,
                      style: AppText.listSubtitle,
                    ),
                  ],
                ),
              )
            else
              for (final MockRelease release in releases)
                _ReleaseRow(
                  key: ValueKey<String>(
                    'schedule-release-${release.id}-${release.time}',
                  ),
                  release: release,
                  alerted: _alerts.contains(release.id),
                  onAlert: () {
                    setState(() {
                      if (!_alerts.remove(release.id)) {
                        _alerts.add(release.id);
                      }
                    });
                    final ScaffoldMessengerState messenger =
                        ScaffoldMessenger.of(context);
                    messenger.hideCurrentSnackBar();
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          _alerts.contains(release.id)
                              ? 'Local alert enabled for ${release.entry?.title.title ?? release.id}.'
                              : 'Local alert disabled.',
                        ),
                      ),
                    );
                  },
                  onOpen: release.entry == null
                      ? null
                      : () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  TitleDetailScreen(entry: release.entry!),
                            ),
                          );
                        },
                ),
            const SizedBox(height: AppSpacing.x4),
            Row(
              children: <Widget>[
                Icon(
                  Icons.schedule_rounded,
                  size: AppSizes.iconSmall,
                  color: palette.textTertiary,
                ),
                const SizedBox(width: AppSpacing.x2),
                Expanded(
                  child: Text(
                    'Metadata refreshed locally this session. Release times '
                    'use the device timezone.',
                    style: AppText.caption.copyWith(
                      color: palette.textTertiary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _selectedLabel(DateTime value) {
    final DateTime now = DateTime.now();
    if (_sameDay(value, now)) return 'Today';
    final DateTime tomorrow = now.add(const Duration(days: 1));
    if (_sameDay(value, tomorrow)) return 'Tomorrow';
    return '${value.day} ${_monthName(value.month)}';
  }
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({
    required this.month,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime month;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        IconButton(
          tooltip: 'Previous month',
          onPressed: onPrevious,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: Text(
            '${_monthName(month.month)} ${month.year}',
            textAlign: TextAlign.center,
            style: AppText.title,
          ),
        ),
        IconButton(
          tooltip: 'Next month',
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}

class _WeekdayHeader extends StatelessWidget {
  const _WeekdayHeader({required this.palette});

  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (final String label in const <String>[
          'M',
          'T',
          'W',
          'T',
          'F',
          'S',
          'S',
        ])
          Expanded(
            child: Center(
              child: Text(
                label,
                style: AppText.pill.copyWith(color: palette.textTertiary),
              ),
            ),
          ),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.selected,
    required this.hasRelease,
    required this.onSelected,
  });

  final DateTime month;
  final DateTime selected;
  final bool Function(DateTime day) hasRelease;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final int days = DateUtils.getDaysInMonth(month.year, month.month);
    final int firstWeekday = DateTime(month.year, month.month, 1).weekday;
    final List<Widget> cells = <Widget>[
      for (int index = 1; index < firstWeekday; index++)
        const SizedBox.shrink(),
      for (int day = 1; day <= days; day++)
        _DayCell(
          key: ValueKey<String>('schedule-day-$day'),
          day: day,
          selected: selected.year == month.year &&
              selected.month == month.month &&
              selected.day == day,
          release: hasRelease(DateTime(month.year, month.month, day)),
          palette: palette,
          onTap: () => onSelected(DateTime(month.year, month.month, day)),
        ),
    ];
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 7,
      childAspectRatio: 1,
      mainAxisSpacing: AppSpacing.x1,
      crossAxisSpacing: AppSpacing.x1,
      children: cells,
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    super.key,
    required this.day,
    required this.selected,
    required this.release,
    required this.palette,
    required this.onTap,
  });

  final int day;
  final bool selected;
  final bool release;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.small),
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? palette.accent : AppColors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.small),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(
              '$day',
              style: AppText.listSubtitle.copyWith(
                color: selected ? palette.onAccent : palette.textPrimary,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
            const SizedBox(height: 2),
            Container(
              width: AppSizes.calendarDot,
              height: AppSizes.calendarDot,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: release
                    ? (selected ? palette.onAccent : palette.accent)
                    : AppColors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReleaseRow extends StatelessWidget {
  const _ReleaseRow({
    super.key,
    required this.release,
    required this.alerted,
    required this.onAlert,
    required this.onOpen,
  });

  final MockRelease release;
  final bool alerted;
  final VoidCallback onAlert;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final CatalogueEntry? entry = release.entry;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.x2),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: palette.divider),
      ),
      child: ListTile(
        onTap: onOpen,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x3,
          vertical: 2,
        ),
        leading: SizedBox(
          width: 48,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(release.time, style: AppText.listTitle),
              Text(
                release.delayed ? 'Delayed' : 'Local',
                style: AppText.pill.copyWith(
                  color: release.delayed ? palette.warning : palette.success,
                ),
              ),
            ],
          ),
        ),
        title: Text(
          entry?.title.title ?? release.id,
          style: AppText.rowLabel,
        ),
        subtitle: Text(
          '${release.label} · ${entry?.contentType.label ?? 'Unknown'}',
          style: AppText.listSubtitle,
        ),
        trailing: IconButton(
          key: ValueKey<String>('schedule-alert-${release.id}'),
          tooltip: alerted ? 'Disable alert' : 'Enable alert',
          onPressed: onAlert,
          icon: Icon(
            alerted
                ? Icons.notifications_active_rounded
                : Icons.notifications_none_rounded,
            color: alerted ? palette.accent : palette.textTertiary,
          ),
        ),
      ),
    );
  }
}

const List<String> _months = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String _monthName(int month) => _months[month - 1];
