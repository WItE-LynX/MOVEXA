import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/page_scaffold.dart';
import 'source_capabilities.dart';
import 'source_library.dart';
import 'source_models.dart';
import 'source_widgets.dart';

/// S27 - Source Priority.
///
/// Auto Resolve tries installed sources in this order and stops at the first
/// one that has the title. The order and the try-limit are stored locally.
class SourcePriorityScreen extends StatefulWidget {
  const SourcePriorityScreen({super.key});

  @override
  State<SourcePriorityScreen> createState() => _SourcePriorityScreenState();
}

class _SourcePriorityScreenState extends State<SourcePriorityScreen> {
  late SourceLibrary _library;
  List<SourceEntry> _sources = const <SourceEntry>[];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _library = SourceLibrary(AppSettingsScope.of(context));
    final List<SourceEntry> next = _library.resolveSources;
    final List<String> currentIds =
        _sources.map((SourceEntry source) => source.id).toList();
    final List<String> nextIds =
        next.map((SourceEntry source) => source.id).toList();
    if (currentIds.join(',') != nextIds.join(',')) {
      _sources = next;
    }
  }

  void _reorder(int oldIndex, int newIndex) {
    if (_library.smartPriority) return;
    setState(() {
      final SourceEntry source = _sources.removeAt(oldIndex);
      _sources.insert(newIndex, source);
      _library.setPriority(_sources);
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    if (_sources.isEmpty) {
      return AppPageScaffold(
        title: 'Source Priority',
        body: SourceEmptyState(
          icon: Icons.sort_rounded,
          title: 'No installed sources',
          message: 'Install sources in a provider, then come back to set the '
              'Auto Resolve order.',
        ),
      );
    }
    final int limit = _library.priorityLimit;
    final bool smart = _library.smartPriority;
    return AppPageScaffold(
      title: 'Source Priority',
      bodyKey: const ValueKey<String>('source-priority-scroll'),
      body: ReorderableListView.builder(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x2,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        buildDefaultDragHandles: false,
        itemCount: _sources.length,
        onReorderItem: _reorder,
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _SmartPriorityCard(
              smart: smart,
              onChanged: (bool value) {
                setState(() {
                  _library.setSmartPriority(value);
                  _sources = _library.resolveSources;
                });
              },
            ),
            const SizedBox(height: AppSpacing.x3),
            _PriorityLimitCard(
              limit: limit,
              onChanged: (int value) {
                setState(() => _library.setPriorityLimit(value));
              },
            ),
            const SizedBox(height: AppSpacing.x4),
          ],
        ),
        footer: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.x4),
          child: Text(
            smart
                ? 'Smart priority puts the source with the most observed audio '
                    'and subtitle languages first. Play a source once so '
                    'MOVEXA can measure it.'
                : 'Auto Resolve tries them in order and stops at the first one '
                    'that has the title. Fewer means Play starts sooner when '
                    'nothing has it.',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(
              color: palette.textTertiary,
              height: 1.4,
            ),
          ),
        ),
        itemBuilder: (BuildContext context, int index) {
          final SourceEntry source = _sources[index];
          final bool belowLimit = index >= limit;
          return Column(
            key: ValueKey<String>('priority-${source.id}'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _PriorityRow(
                source: source,
                index: index,
                library: _library,
                dimmed: belowLimit,
                smart: smart,
              ),
              if (index == limit - 1 && _sources.length > limit)
                _ThresholdLine(
                  key: const ValueKey<String>('priority-threshold'),
                  smart: smart,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SmartPriorityCard extends StatelessWidget {
  const _SmartPriorityCard({required this.smart, required this.onChanged});

  final bool smart;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      key: const ValueKey<String>('priority-smart-card'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.x4,
        AppSpacing.x4,
        AppSpacing.x4,
        AppSpacing.x3,
      ),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color:
              smart ? palette.accent.withValues(alpha: 0.35) : palette.divider,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.auto_awesome_rounded,
                size: 20,
                color: smart ? palette.accent : palette.textSecondary,
              ),
              const SizedBox(width: AppSpacing.x2),
              Expanded(
                child: Text('Smart priority', style: AppText.rowTitle),
              ),
              Switch(
                key: const ValueKey<String>('priority-smart-switch'),
                value: smart,
                onChanged: onChanged,
              ),
            ],
          ),
          Text(
            'Rank installed sources by the audio and subtitle languages they '
            'were seen offering. Sources with the most language choices move '
            'to the top and Auto Resolve tries them first. Unmeasured sources '
            'keep their manual position.',
            style: AppText.caption.copyWith(
              color: palette.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _PriorityLimitCard extends StatelessWidget {
  const _PriorityLimitCard({required this.limit, required this.onChanged});

  final int limit;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.x4,
        AppSpacing.x4,
        AppSpacing.x4,
        AppSpacing.x3,
      ),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: palette.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text.rich(
            TextSpan(
              text: 'Try the top ',
              style: AppText.rowTitle.copyWith(fontSize: 18),
              children: <InlineSpan>[
                TextSpan(
                  text: '$limit',
                  style: AppText.rowTitle.copyWith(
                    fontSize: 18,
                    color: palette.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const TextSpan(text: ' sources'),
              ],
            ),
            key: const ValueKey<String>('priority-limit-label'),
          ),
          const SizedBox(height: AppSpacing.x1),
          Slider(
            key: const ValueKey<String>('priority-slider'),
            value: limit.toDouble(),
            min: 3,
            max: 20,
            divisions: 17,
            label: '$limit',
            onChanged: (double value) => onChanged(value.round()),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x2),
            child: Row(
              children: <Widget>[
                Text(
                  '3',
                  style: AppText.caption.copyWith(
                    color: palette.textTertiary,
                  ),
                ),
                const Spacer(),
                Text(
                  '20',
                  style: AppText.caption.copyWith(
                    color: palette.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.x2),
          Text(
            'Auto Resolve tries them in order and stops at the first one that '
            'has the title. Fewer means Play starts sooner when nothing has it.',
            style: AppText.caption.copyWith(
              color: palette.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _PriorityRow extends StatelessWidget {
  const _PriorityRow({
    required this.source,
    required this.index,
    required this.library,
    required this.dimmed,
    required this.smart,
  });

  final SourceEntry source;
  final int index;
  final SourceLibrary library;
  final bool dimmed;
  final bool smart;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final SourceRepo? repo = library.repoById(source.repoId);
    final String repoName = repo?.name ?? source.repoId;
    final SourceCapability capability = library.capabilities.read(source);
    final bool best = smart && index == 0 && capability.measured;
    return Opacity(
      opacity: dimmed ? 0.55 : 1,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.x2),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.x2,
          AppSpacing.x3,
          AppSpacing.x3,
          AppSpacing.x3,
        ),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(
            color:
                best ? palette.accent.withValues(alpha: 0.45) : palette.divider,
          ),
        ),
        child: Row(
          children: <Widget>[
            SizedBox(
              width: 30,
              child: Text(
                '${index + 1}',
                textAlign: TextAlign.center,
                style: AppText.rowTitle.copyWith(
                  color: best ? palette.accent : palette.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (smart)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.x1,
                  vertical: AppSpacing.x2,
                ),
                child: Icon(
                  best
                      ? Icons.workspace_premium_rounded
                      : Icons.auto_awesome_rounded,
                  size: 20,
                  color: best ? palette.accent : palette.textTertiary,
                ),
              )
            else
              ReorderableDragStartListener(
                index: index,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.x1,
                    vertical: AppSpacing.x2,
                  ),
                  child: Icon(
                    Icons.drag_indicator_rounded,
                    size: 20,
                    color: palette.textTertiary,
                  ),
                ),
              ),
            const SizedBox(width: AppSpacing.x2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          source.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.rowTitle,
                        ),
                      ),
                      if (best) ...<Widget>[
                        const SizedBox(width: AppSpacing.x2),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: palette.accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Best languages',
                            style: AppText.caption.copyWith(
                              color: palette.accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 1),
                  Text(
                    repoName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      color: palette.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _capabilityLine(capability),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      color: capability.measured
                          ? palette.textSecondary
                          : palette.textTertiary,
                    ),
                  ),
                  if (source.plays > 0) ...<Widget>[
                    const SizedBox(height: 1),
                    Text(
                      'played ${source.plays} ${source.plays == 1 ? 'time' : 'times'}',
                      style: AppText.caption.copyWith(
                        color: palette.textTertiary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _capabilityLine(SourceCapability capability) {
    if (!capability.measured) return 'Not measured yet · play once to rank';
    final List<String> parts = <String>[
      if (capability.audioLanguages.isNotEmpty)
        '${capability.audioLanguages.length} audio',
      if (capability.subtitleLanguages.isNotEmpty)
        '${capability.subtitleLanguages.length} subtitle',
      if (capability.dubEpisodes > 0) 'dub',
      if (capability.subEpisodes > 0) '${capability.subEpisodes} sub eps',
    ];
    return parts.isEmpty ? 'Measured' : parts.join(' · ');
  }
}

class _ThresholdLine extends StatelessWidget {
  const _ThresholdLine({super.key, required this.smart});

  final bool smart;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x2,
        vertical: AppSpacing.x2,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Divider(
              color: palette.accent.withValues(alpha: 0.35),
              thickness: 1,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x2),
            child: Text(
              smart
                  ? 'Auto Resolve stops here · turn Smart priority off to drag'
                  : 'Auto Resolve stops here · drag one up to use it',
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(
                color: palette.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Divider(
              color: palette.accent.withValues(alpha: 0.35),
              thickness: 1,
            ),
          ),
        ],
      ),
    );
  }
}
