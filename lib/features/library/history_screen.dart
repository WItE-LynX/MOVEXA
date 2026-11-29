import 'package:flutter/material.dart';

import '../../core/content/content_type.dart';
import '../../core/library/library_models.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/settings_widgets.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../catalogue/data/mock_library.dart';
import '../detail/title_detail_screen.dart';

/// S08 - History.
///
/// Reached from the Home Watch List See All. Groups rows by local day,
/// respects incognito and clears only after confirmation.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  bool _initialised = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialised) return;
    _initialised = true;
    MockLibrary.ensureSeeded(AppSettingsScope.of(context));
  }

  Future<void> _clear(AppSettingsController settings) async {
    final bool confirmed = await showAppDialog(
      context,
      title: 'Clear history?',
      message: 'Every local history row is removed. This cannot be undone.',
      confirmLabel: 'Clear',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    settings.clearHistory();
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final List<HistoryEntry> history = settings.history;

    return Scaffold(
      key: const ValueKey<String>('history-screen'),
      backgroundColor: palette.bg,
      appBar: AppBar(
        title: const Text('History'),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('history-clear'),
            tooltip: 'Clear history',
            onPressed: history.isEmpty ? null : () => _clear(settings),
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          if (settings.incognito)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageInset,
                AppSpacing.x2,
                AppSpacing.pageInset,
                AppSpacing.x2,
              ),
              child: InfoBanner(
                message: 'Incognito is on. Existing rows stay until you clear '
                    'them, but new playback and reading are not recorded.',
              ),
            ),
          Expanded(
            child: LocalLoader(
              child: history.isEmpty
                  ? const AppEmptyView(
                      icon: Icons.history_rounded,
                      title: 'No history yet',
                      message: 'Playback and reading progress appear here. '
                          'Incognito stops new rows from being written.',
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageInset,
                        AppSpacing.x2,
                        AppSpacing.pageInset,
                        AppSpacing.x8,
                      ),
                      children: _buildGroups(context, settings, history),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildGroups(
    BuildContext context,
    AppSettingsController settings,
    List<HistoryEntry> history,
  ) {
    final AppPalette palette = AppPalette.of(context);
    final List<Widget> widgets = <Widget>[];
    String? lastDay;
    for (final HistoryEntry item in history) {
      final CatalogueEntry? entry = MockCatalogue.entryFor(item.titleId);
      if (entry == null) continue;
      if (settings.profileKidsMode && entry.title.adultRated) continue;
      final String day = _dayLabel(item.viewedAt);
      if (day != lastDay) {
        lastDay = day;
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.x3,
              bottom: AppSpacing.x2,
            ),
            child: Text(day, style: AppText.title),
          ),
        );
      }
      widgets.add(
        Dismissible(
          key: ValueKey<String>('history-${item.titleId}-${item.unit}'),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: AppSpacing.x4),
            color: palette.danger.withValues(alpha: 0.18),
            child: Icon(Icons.delete_outline_rounded, color: palette.danger),
          ),
          onDismissed: (_) => settings.removeHistory(item.titleId),
          child: LibraryRow(
            entry: entry,
            subtitle:
                '${entry.contentType.label} · ${item.unit} · ${_timeLabel(item.viewedAt)}',
            progress: item.progress,
            trailing: Icon(
              Icons.chevron_right_rounded,
              color: palette.textTertiary,
            ),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => TitleDetailScreen(entry: entry),
                ),
              );
            },
          ),
        ),
      );
    }
    return widgets;
  }

  String _dayLabel(DateTime value) {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime day = DateTime(value.year, value.month, value.day);
    final int diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return '${value.day.toString().padLeft(2, '0')}/'
        '${value.month.toString().padLeft(2, '0')}/${value.year}';
  }

  String _timeLabel(DateTime value) {
    final Duration age = DateTime.now().difference(value);
    if (age.inMinutes < 60) return '${age.inMinutes.clamp(1, 59)}m ago';
    if (age.inHours < 24) return '${age.inHours}h ago';
    return '${age.inDays}d ago';
  }
}
