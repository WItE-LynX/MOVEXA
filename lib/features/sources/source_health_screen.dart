import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/navigation/app_navigator.dart';
import '../../core/navigation/app_route.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/page_scaffold.dart';
import 'source_library.dart';
import 'source_models.dart';
import 'source_widgets.dart';

/// S28 - Source health.
///
/// The test is a local simulation: results are deterministic preview states
/// and no source endpoint is contacted. Uninstalling a dead or timed-out source
/// updates the same local library the rest of the source screens use.
class SourceHealthScreen extends StatefulWidget {
  const SourceHealthScreen({super.key});

  @override
  State<SourceHealthScreen> createState() => _SourceHealthScreenState();
}

class _SourceHealthScreenState extends State<SourceHealthScreen> {
  late SourceLibrary _library;
  List<SourceEntry> _sources = const <SourceEntry>[];
  final Map<String, SourceHealthStatus> _results =
      <String, SourceHealthStatus>{};
  Timer? _timer;
  int _index = 0;
  bool _testing = false;
  bool _scheduled = false;
  String _knownIds = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _library = SourceLibrary(AppSettingsScope.of(context));
    final List<SourceEntry> next = _library.installedSources;
    final String nextIds =
        next.map((SourceEntry source) => source.id).join(',');
    if (nextIds == _knownIds) return;
    final bool hadSources = _knownIds.isNotEmpty;
    final Set<String> nextSet =
        next.map((SourceEntry source) => source.id).toSet();
    _knownIds = nextIds;
    _sources = next;
    _results.removeWhere((String id, _) => !nextSet.contains(id));
    _index = _index.clamp(0, _sources.length).toInt();
    if (!_testing && (!hadSources || next.isNotEmpty)) {
      _testing = true;
      _scheduleTest();
    }
  }

  void _scheduleTest() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (mounted) _runTest();
    });
  }

  void _runTest() {
    _timer?.cancel();
    if (_sources.isEmpty) {
      setState(() {
        _testing = false;
        _results.clear();
        _index = 0;
      });
      return;
    }
    setState(() {
      _testing = true;
      _results.clear();
      _index = 0;
    });
    _timer = Timer.periodic(const Duration(milliseconds: 80), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_index >= _sources.length) {
        timer.cancel();
        setState(() => _testing = false);
        return;
      }
      final SourceEntry source = _sources[_index];
      _results[source.id] = _library.healthFor(source);
      _index++;
      setState(() {
        if (_index >= _sources.length) _testing = false;
      });
      if (_index >= _sources.length) timer.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _uninstall(SourceEntry source) {
    _library.setSourceInstalled(source, false);
    _results.remove(source.id);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Uninstalled ${source.name}')));
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final int healthy = _results.values
        .where((SourceHealthStatus status) =>
            status.state == SourceHealthState.healthy)
        .length;
    final int dead = _results.values
        .where((SourceHealthStatus status) =>
            status.state == SourceHealthState.dead)
        .length;
    final int timedOut = _results.values
        .where((SourceHealthStatus status) =>
            status.state == SourceHealthState.timedOut)
        .length;

    return AppPageScaffold(
      title: 'Source health',
      actions: <Widget>[
        IconButton(
          key: const ValueKey<String>('source-health-run'),
          tooltip: 'Run source test',
          onPressed: _sources.isEmpty ? null : _runTest,
          icon: const Icon(Icons.science_outlined),
        ),
        IconButton(
          key: const ValueKey<String>('source-health-refresh'),
          tooltip: 'Refresh source test',
          onPressed: _sources.isEmpty ? null : _runTest,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      bodyKey: const ValueKey<String>('source-health-scroll'),
      body: _sources.isEmpty
          ? SourceEmptyState(
              icon: Icons.health_and_safety_outlined,
              title: 'Nothing to test',
              message: 'Install sources in a provider, then run a health test.',
              actionLabel: 'Open providers',
              onAction: () =>
                  AppNavigator.push(context, AppRoute.s15ProvidersHub),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageInset,
                AppSpacing.x1,
                AppSpacing.pageInset,
                AppSpacing.x8,
              ),
              children: <Widget>[
                Text(
                  _testing
                      ? 'Testing ${_sources.length} sources...'
                      : '${_sources.length} sources tested · $healthy healthy · '
                          '$dead dead · $timedOut timed out',
                  key: const ValueKey<String>('source-health-summary'),
                  style: AppText.rowSubtitle.copyWith(
                    color: _testing ? palette.accent : palette.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.x3),
                Container(
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: palette.divider),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: <Widget>[
                      for (int index = 0;
                          index < _sources.length;
                          index++) ...<Widget>[
                        if (index > 0)
                          Divider(
                            height: 1,
                            thickness: 1,
                            color: palette.divider,
                          ),
                        _HealthRow(
                          source: _sources[index],
                          status: _results[_sources[index].id],
                          canUninstall: _library
                              .ecosystemById(
                                _repositoryEcosystemId(_sources[index]),
                              )
                              .canUninstall,
                          onUninstall: () => _uninstall(_sources[index]),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.x4),
                Text(
                  'This test is simulated locally in this build. No source '
                  'endpoint is contacted and no remote code runs.',
                  textAlign: TextAlign.center,
                  style: AppText.caption.copyWith(
                    color: palette.textTertiary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
    );
  }

  String _repositoryEcosystemId(SourceEntry source) {
    final SourceRepo? repo = _library.repoById(source.repoId);
    for (final SourceEcosystem ecosystem in _library.ecosystems) {
      if (ecosystem.repos.any((SourceRepo item) => item.id == repo?.id) ||
          _library
              .customRepos(ecosystem.id)
              .any((SourceRepo item) => item.id == repo?.id)) {
        return ecosystem.id;
      }
    }
    return 'movexa';
  }
}

class _HealthRow extends StatelessWidget {
  const _HealthRow({
    required this.source,
    required this.status,
    required this.canUninstall,
    required this.onUninstall,
  });

  final SourceEntry source;
  final SourceHealthStatus? status;
  final bool canUninstall;
  final VoidCallback onUninstall;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final SourceHealthState? state = status?.state;
    final Color tone = switch (state) {
      SourceHealthState.healthy => palette.success,
      SourceHealthState.dead => palette.danger,
      SourceHealthState.timedOut => palette.warning,
      null => palette.textTertiary,
    };
    final IconData icon = switch (state) {
      SourceHealthState.healthy => Icons.check_circle_rounded,
      SourceHealthState.dead => Icons.cancel_rounded,
      SourceHealthState.timedOut => Icons.hourglass_bottom_rounded,
      null => Icons.sync_rounded,
    };
    final String label = switch (state) {
      SourceHealthState.healthy =>
        'Search OK${status!.results > 0 ? ' · ${status!.results} results' : ''}',
      SourceHealthState.dead => 'Dead',
      SourceHealthState.timedOut => 'Timed out',
      null => 'Testing...',
    };
    return Padding(
      key: ValueKey<String>('health-row-${source.id}'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.x4,
        AppSpacing.x3,
        AppSpacing.x3,
        AppSpacing.x3,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  source.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.rowTitle,
                ),
                const SizedBox(height: 2),
                Row(
                  children: <Widget>[
                    if (state == null)
                      SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.8,
                          color: tone,
                        ),
                      )
                    else
                      Icon(icon, size: 15, color: tone),
                    const SizedBox(width: AppSpacing.x1),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                          color: tone,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (canUninstall &&
              (state == SourceHealthState.dead ||
                  state == SourceHealthState.timedOut))
            TextButton(
              key: ValueKey<String>('health-uninstall-${source.id}'),
              onPressed: onUninstall,
              style: TextButton.styleFrom(
                foregroundColor: tone,
                visualDensity: VisualDensity.compact,
              ),
              child: const Text('Uninstall'),
            ),
        ],
      ),
    );
  }
}
