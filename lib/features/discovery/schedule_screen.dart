import 'package:flutter/material.dart';

import '../../core/content/content_type.dart';
import '../../core/settings/app_settings.dart';
import '../../core/settings/title_alerts.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/artwork.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/page_scaffold.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../catalogue/data/mock_library.dart';
import '../detail/title_detail_screen.dart';
import '../metadata/data/anilist_models.dart';
import '../metadata/data/metadata_service.dart';

/// S09 - Schedule.
///
/// Live airings come from AniList's AiringSchedule, converted to the device
/// timezone. When no metadata provider is configured (offline or widget tests)
/// the screen falls back to the local sample releases so the calendar still
/// demonstrates a day. Alerts persist through [TitleAlertStore] and are shared
/// with the Notify button on Detail.
class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  static const int _liveWindowDays = 14;

  late DateTime _month;
  late DateTime _selected;
  bool _myListOnly = false;
  bool _initialised = false;
  ContentType _type = ContentType.movieTv;

  List<AiringScheduleSlot> _live = const <AiringScheduleSlot>[];
  bool _liveLoading = false;
  bool _liveLoaded = false;
  int _livePage = 1;
  int _liveLastPageCount = 0;

  @override
  void initState() {
    super.initState();
    final DateTime now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _selected = DateTime(now.year, now.month, now.day);
    TitleAlertStore.instance.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialised) return;
    _initialised = true;
    _type = AppSettingsScope.of(context).contentType;
    MockLibrary.ensureSeeded(AppSettingsScope.of(context));
    _loadLive();
  }

  Future<void> _loadLive({bool more = false}) async {
    if (_liveLoading) return;
    // AniList only carries anime airings. Movies, series, manga and novels use
    // this content type's own release calendar so anime updates never leak in.
    if (_type != ContentType.anime || !MetadataService.instance.online) {
      setState(() {
        _liveLoaded = true;
        _liveLoading = false;
      });
      return;
    }
    setState(() {
      _liveLoading = true;
      if (!more) _liveLoaded = false;
    });
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final List<AiringScheduleSlot> slots =
        await MetadataService.instance.airingSchedule(
      since: today,
      until: today.add(const Duration(days: _liveWindowDays)),
      page: more ? _livePage + 1 : 1,
    );
    if (!mounted) return;
    setState(() {
      _liveLoading = false;
      _liveLoaded = true;
      _liveLastPageCount = slots.length;
      if (!more) {
        _live = slots;
        _livePage = 1;
        return;
      }
      final Set<String> seen = <String>{
        for (final AiringScheduleSlot slot in _live)
          '${slot.media.id}-${slot.episode}',
      };
      final List<AiringScheduleSlot> merged = <AiringScheduleSlot>[
        ..._live,
        for (final AiringScheduleSlot slot in slots)
          if (seen.add('${slot.media.id}-${slot.episode}')) slot,
      ]..sort(
          (AiringScheduleSlot a, AiringScheduleSlot b) =>
              a.airingAt.compareTo(b.airingAt),
        );
      _live = merged;
      _livePage += 1;
    });
  }

  Future<void> _toggleAlert(String id, String title) async {
    final bool next = await TitleAlertStore.instance.toggle(id);
    if (!mounted) return;
    setState(() {});
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            next
                ? 'Airing alert enabled for $title.'
                : 'Airing alert disabled.',
          ),
        ),
      );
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

  bool _hasRelease(DateTime day, AppSettingsController settings) {
    if (_live.any(
      (AiringScheduleSlot slot) =>
          _sameDay(slot.airTime, day) &&
          (!settings.profileKidsMode || !slot.isAdult),
    )) {
      return true;
    }
    if (_live.isNotEmpty) return false;
    return _mockReleases(settings).any(
      (MockRelease release) => _sameDay(release.day, day),
    );
  }

  List<MockRelease> _mockReleases(AppSettingsController settings) {
    final List<MockRelease> all =
        MockLibrary.releases().where((MockRelease release) {
      final CatalogueEntry? entry = MockCatalogue.entryFor(release.id);
      return entry == null || entry.contentType == _type;
    }).toList(growable: false);
    if (!settings.profileKidsMode) return all;
    return all.where((MockRelease release) {
      final CatalogueEntry? entry = MockCatalogue.entryFor(release.id);
      return entry == null || !entry.title.adultRated;
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final bool kids = settings.profileKidsMode;
    final bool liveMode = _live.isNotEmpty;
    final List<AiringScheduleSlot> liveDay = _live
        .where(
          (AiringScheduleSlot slot) =>
              _sameDay(slot.airTime, _selected) && (!kids || !slot.isAdult),
        )
        .where(
          (AiringScheduleSlot slot) =>
              !_myListOnly || settings.isSaved(slot.media.id),
        )
        .toList(growable: false);
    final List<MockRelease> mockDay = liveMode
        ? const <MockRelease>[]
        : _mockReleases(settings).where((MockRelease release) {
            if (!_sameDay(release.day, _selected)) return false;
            if (_myListOnly && !settings.isSaved(release.id)) return false;
            return true;
          }).toList(growable: false);
    final int total = liveMode ? liveDay.length : mockDay.length;

    return AppPageScaffold(
      key: const ValueKey<String>('schedule-screen'),
      title: 'Schedule',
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
      body: AppRefreshIndicator(
        onRefresh: _loadLive,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageInset,
            0,
            AppSpacing.pageInset,
            AppSpacing.x8,
          ),
          children: <Widget>[
            if (_type == ContentType.anime)
              _LiveStatusRow(
                loading: _liveLoading,
                liveCount: _live.length,
                liveLoaded: _liveLoaded,
                online: MetadataService.instance.online,
                onRefresh: _liveLoading ? null : _loadLive,
              )
            else
              _ReleaseCalendarStatusRow(type: _type),
            if (_liveLoading && !_liveLoaded)
              const Padding(
                padding: EdgeInsets.only(bottom: AppSpacing.x2),
                child: LinearProgressIndicator(minHeight: 2),
              ),
            const SizedBox(height: AppSpacing.x2),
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
                  label: '$total ${liveMode ? 'airings' : 'releases'}',
                  color: palette.accent,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.x2),
            if (total == 0)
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
                          ? 'No saved title airs on this day'
                          : liveMode
                              ? 'No airings on this day'
                              : 'No releases on this day',
                      style: AppText.headline,
                    ),
                    const SizedBox(height: AppSpacing.x1),
                    Text(
                      liveMode
                          ? 'Airings load for the next $_liveWindowDays days '
                              'from AniList. Pick another date or pull down to '
                              'refresh.'
                          : 'Pick another date, turn off My List, or connect '
                              'to load live airings.',
                      textAlign: TextAlign.center,
                      style: AppText.listSubtitle,
                    ),
                  ],
                ),
              )
            else if (liveMode)
              for (final AiringScheduleSlot slot in liveDay)
                _LiveReleaseRow(
                  key: ValueKey<String>(
                    'schedule-live-${slot.media.id}-${slot.episode}',
                  ),
                  slot: slot,
                  alerted: TitleAlertStore.instance.isOn(slot.media.id),
                  onAlert: () => _toggleAlert(slot.media.id, slot.media.title),
                  onOpen: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => TitleDetailScreen(
                          entry: CatalogueEntry(
                            contentType: ContentType.anime,
                            title: slot.media,
                          ),
                        ),
                      ),
                    );
                  },
                )
            else
              for (final MockRelease release in mockDay)
                _ReleaseRow(
                  key: ValueKey<String>(
                    'schedule-release-${release.id}-${release.time}',
                  ),
                  release: release,
                  alerted: TitleAlertStore.instance.isOn(release.id),
                  onAlert: () => _toggleAlert(
                    release.id,
                    release.entry?.title.title ?? release.id,
                  ),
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
            if (liveMode &&
                _liveLastPageCount > 0 &&
                _liveLastPageCount >= 50 &&
                _livePage < 4) ...<Widget>[
              const SizedBox(height: AppSpacing.x2),
              Center(
                child: TextButton.icon(
                  key: const ValueKey<String>('schedule-load-more'),
                  onPressed: _liveLoading ? null : () => _loadLive(more: true),
                  icon: const Icon(Icons.expand_more_rounded),
                  label: const Text('Load more airings'),
                ),
              ),
            ],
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
                    liveMode
                        ? 'Live airings from AniList. Times use the device '
                            'timezone.'
                        : _type == ContentType.anime
                            ? 'Offline sample schedule. Times use the device '
                                'timezone.'
                            : '${_type.label} release calendar. Times use the '
                                'device timezone.',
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

class _LiveStatusRow extends StatelessWidget {
  const _LiveStatusRow({
    required this.loading,
    required this.liveCount,
    required this.liveLoaded,
    required this.online,
    required this.onRefresh,
  });

  final bool loading;
  final int liveCount;
  final bool liveLoaded;
  final bool online;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final bool live = liveCount > 0;
    return Row(
      children: <Widget>[
        Icon(
          live ? Icons.sensors_rounded : Icons.sensors_off_rounded,
          size: AppSizes.iconSmall,
          color: live ? palette.success : palette.textTertiary,
        ),
        const SizedBox(width: AppSpacing.x2),
        Expanded(
          child: Text(
            loading && !liveLoaded
                ? 'Loading live airings…'
                : live
                    ? 'Live airings · $liveCount loaded'
                    : online
                        ? 'No live airings cached yet'
                        : 'Offline · local sample schedule',
            style: AppText.caption.copyWith(
              color: live ? palette.textSecondary : palette.textTertiary,
            ),
          ),
        ),
        IconButton(
          key: const ValueKey<String>('schedule-refresh'),
          tooltip: 'Refresh airings',
          visualDensity: VisualDensity.compact,
          onPressed: onRefresh,
          icon: loading
              ? const SizedBox(
                  width: AppSizes.iconSmall,
                  height: AppSizes.iconSmall,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }
}

class _ReleaseCalendarStatusRow extends StatelessWidget {
  const _ReleaseCalendarStatusRow({required this.type});

  final ContentType type;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Row(
      children: <Widget>[
        Icon(
          Icons.calendar_month_rounded,
          size: AppSizes.iconSmall,
          color: palette.accent,
        ),
        const SizedBox(width: AppSpacing.x2),
        Expanded(
          child: Text(
            '${type.label} release calendar · local sample',
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
        ),
      ],
    );
  }
}

class _LiveReleaseRow extends StatelessWidget {
  const _LiveReleaseRow({
    super.key,
    required this.slot,
    required this.alerted,
    required this.onAlert,
    required this.onOpen,
  });

  final AiringScheduleSlot slot;
  final bool alerted;
  final VoidCallback onAlert;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final DateTime time = slot.airTime;
    final String clock = '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
    final List<String> meta = <String>[
      'Episode ${slot.episode}',
      if (slot.media.format.trim().isNotEmpty) slot.media.format,
      _relativeLabel(time),
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.x2),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: palette.divider),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.card),
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.x2,
              vertical: AppSpacing.x2,
            ),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: 52,
                  height: 62,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.small),
                    child: Artwork(
                      artIndex: slot.media.id.hashCode.abs() % 12,
                      seed: slot.media.title,
                      imageUrl: slot.media.posterUrl,
                      imageCacheWidth: 160,
                      glyphSize: 18,
                      glyphOpacity: 0.2,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        slot.media.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.rowLabel,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        clock,
                        style: AppText.caption.copyWith(
                          color: palette.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        meta.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                          color: palette.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: ValueKey<String>('schedule-alert-${slot.media.id}'),
                  tooltip: alerted ? 'Disable alert' : 'Enable alert',
                  visualDensity: VisualDensity.compact,
                  onPressed: onAlert,
                  icon: Icon(
                    alerted
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_none_rounded,
                    color: alerted ? palette.accent : palette.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _relativeLabel(DateTime time) {
  final Duration diff = time.difference(DateTime.now());
  if (diff.isNegative) return 'aired';
  if (diff.inMinutes < 1) return 'airing now';
  if (diff.inMinutes < 60) return 'in ${diff.inMinutes}m';
  if (diff.inHours < 24) {
    final int minutes = diff.inMinutes % 60;
    return minutes == 0
        ? 'in ${diff.inHours}h'
        : 'in ${diff.inHours}h ${minutes}m';
  }
  return 'in ${diff.inDays}d';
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
