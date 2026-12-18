import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/page_scaffold.dart';
import 'source_library.dart';
import 'source_models.dart';
import 'source_widgets.dart';

/// Stremio Addons - the addon manager shown from the Providers hub.
///
/// Addons are stored as local repositories. Installing one creates three local
/// preview catalogues; no addon URL is fetched and no remote code runs.
class StremioAddonsScreen extends StatefulWidget {
  const StremioAddonsScreen({super.key, this.ecosystemId = 'stremio'});

  final String ecosystemId;

  @override
  State<StremioAddonsScreen> createState() => _StremioAddonsScreenState();
}

enum _AddonFilter { all, catalogues, metadata, streams, subtitles }

class _StremioAddonsScreenState extends State<StremioAddonsScreen> {
  final TextEditingController _url = TextEditingController();
  final Set<String> _expanded = <String>{};
  late SourceLibrary _library;
  _AddonFilter _filter = _AddonFilter.all;
  String _value = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _library = SourceLibrary(AppSettingsScope.of(context));
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  bool _validUrl(String input) {
    final String trimmed = input.trim();
    if (!trimmed.startsWith('https://') && !trimmed.startsWith('http://')) {
      return false;
    }
    final Uri? uri = Uri.tryParse(trimmed);
    return uri != null && uri.host.contains('.') && trimmed.length > 10;
  }

  void _toast(String message) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _installAddon() {
    if (!_validUrl(_value)) return;
    final SourceRepo repo = _library.addCustomRepo(
      widget.ecosystemId,
      url: _value.trim(),
      kind: SourceKind.streaming,
    );
    _library.setRepoInstalled(repo, true);
    _url.clear();
    setState(() => _value = '');
    _toast('Addon added locally · no remote fetch');
  }

  Future<void> _editAddon(SourceRepo repo) async {
    final String? url = await showSourceRepoDialog(
      context,
      title: 'Edit addon URL',
      message: 'Updating the URL keeps the addon on this device. This build '
          'does not fetch the new address.',
      hint: 'Addon URL',
      initialValue: repo.url,
    );
    if (url == null || !mounted) return;
    _library.updateCustomRepoUrl(widget.ecosystemId, repo, url);
    _toast('Addon URL updated locally');
  }

  Future<void> _removeAddon(SourceRepo repo) async {
    final bool confirmed = await showAppDialog(
      context,
      title: 'Remove addon?',
      message: '${repo.name} and its local preview catalogues are removed '
          'from this device.',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    _library.setRepoInstalled(repo, false);
    _library.removeCustomRepo(widget.ecosystemId, repo);
    _toast('Addon removed');
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final List<SourceRepo> addons = _library.customRepos(widget.ecosystemId);
    final int active =
        addons.where((SourceRepo repo) => _library.repoInstalled(repo)).length;
    final int catalogues = addons
        .where((SourceRepo repo) => _library.repoInstalled(repo))
        .fold<int>(
            0, (int total, SourceRepo repo) => total + repo.sources.length);
    final List<SourceRepo> visible = _filtered(addons);

    return AppPageScaffold(
      title: 'Stremio Addons',
      bodyKey: const ValueKey<String>('stremio-scroll'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x2,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: <Widget>[
          Text(
            'Overview',
            style: AppText.sectionOverline.copyWith(
              color: palette.textTertiary,
            ),
          ),
          const SizedBox(height: AppSpacing.x2),
          _OverviewCard(
            addons: addons.length,
            active: active,
            catalogues: catalogues,
          ),
          const SizedBox(height: AppSpacing.x5),
          Text(
            'Add Addon',
            style: AppText.sectionOverline.copyWith(
              color: palette.textTertiary,
            ),
          ),
          const SizedBox(height: AppSpacing.x2),
          Container(
            padding: const EdgeInsets.all(AppSpacing.x4),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: palette.divider),
            ),
            child: Column(
              children: <Widget>[
                TextField(
                  key: const ValueKey<String>('stremio-addon-url'),
                  controller: _url,
                  keyboardType: TextInputType.url,
                  onChanged: (String value) => setState(() => _value = value),
                  style: AppText.body.copyWith(color: palette.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Addon URL',
                    hintStyle:
                        AppText.body.copyWith(color: palette.textTertiary),
                    filled: true,
                    fillColor: palette.surface2,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.x4,
                      vertical: AppSpacing.x4,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.field),
                      borderSide: BorderSide(color: palette.divider),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.field),
                      borderSide: BorderSide(color: palette.divider),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.field),
                      borderSide: BorderSide(color: palette.accent),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.x3),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const ValueKey<String>('stremio-install-addon'),
                    onPressed: _validUrl(_value) ? _installAddon : null,
                    child: const Text('Install Addon'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.x5),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Installed Addons',
                  style: AppText.sectionOverline.copyWith(
                    color: palette.textTertiary,
                  ),
                ),
              ),
              Text(
                '${addons.length}',
                style: AppText.caption.copyWith(
                  color: palette.textTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x2),
          _AddonFilterChips(
            selected: _filter,
            onChanged: (_AddonFilter filter) =>
                setState(() => _filter = filter),
          ),
          const SizedBox(height: AppSpacing.x3),
          if (visible.isEmpty)
            SourceEmptyState(
              icon: _filter == _AddonFilter.all
                  ? Icons.extension_off_rounded
                  : Icons.filter_alt_off_rounded,
              title: _filter == _AddonFilter.all
                  ? 'No addons installed'
                  : 'No ${_filter.label.toLowerCase()} addons',
              message: _filter == _AddonFilter.all
                  ? 'Paste an addon URL above to add one. Addons stay on this '
                      'device.'
                  : 'Try another filter. Local preview addons are catalogues.',
            )
          else
            for (final SourceRepo repo in visible) ...<Widget>[
              _AddonCard(
                repo: repo,
                library: _library,
                expanded: _expanded.contains(repo.id),
                onToggleExpanded: () => setState(() {
                  if (!_expanded.remove(repo.id)) _expanded.add(repo.id);
                }),
                onEnabled: (bool value) {
                  _library.setRepoInstalled(repo, value);
                  _toast(value ? 'Addon enabled' : 'Addon disabled');
                },
                onEdit: () => _editAddon(repo),
                onDelete: () => _removeAddon(repo),
                onMoveUp: () => setState(
                  () => _library.moveCustomRepo(
                    widget.ecosystemId,
                    repo,
                    -1,
                  ),
                ),
                onMoveDown: () => setState(
                  () => _library.moveCustomRepo(
                    widget.ecosystemId,
                    repo,
                    1,
                  ),
                ),
                onHomeRows: (bool value) =>
                    _library.setRepoHomeRows(repo, value),
              ),
              const SizedBox(height: AppSpacing.x3),
            ],
          const SizedBox(height: AppSpacing.x2),
          Text(
            'Addons supply catalogues, metadata, links and subtitles. '
            'Configured URLs are stored only on this device and are not '
            'fetched in this build.',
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

  List<SourceRepo> _filtered(List<SourceRepo> addons) {
    if (_filter == _AddonFilter.all || _filter == _AddonFilter.catalogues) {
      return addons;
    }
    return const <SourceRepo>[];
  }
}

extension on _AddonFilter {
  String get label {
    switch (this) {
      case _AddonFilter.all:
        return 'All';
      case _AddonFilter.catalogues:
        return 'Catalogues';
      case _AddonFilter.metadata:
        return 'Metadata';
      case _AddonFilter.streams:
        return 'Streams';
      case _AddonFilter.subtitles:
        return 'Subtitles';
    }
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.addons,
    required this.active,
    required this.catalogues,
  });

  final int addons;
  final int active;
  final int catalogues;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: palette.divider),
      ),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.x4),
      child: Row(
        children: <Widget>[
          _OverviewCell(value: '$addons', label: 'Addons'),
          _OverviewDivider(color: palette.divider),
          _OverviewCell(value: '$active', label: 'Active'),
          _OverviewDivider(color: palette.divider),
          _OverviewCell(value: '$catalogues', label: 'Catalogues'),
        ],
      ),
    );
  }
}

class _OverviewCell extends StatelessWidget {
  const _OverviewCell({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Expanded(
      child: Column(
        children: <Widget>[
          Text(value, style: AppText.statCount),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _OverviewDivider extends StatelessWidget {
  const _OverviewDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 36, color: color);
  }
}

class _AddonFilterChips extends StatelessWidget {
  const _AddonFilterChips({required this.selected, required this.onChanged});

  final _AddonFilter selected;
  final ValueChanged<_AddonFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          for (final _AddonFilter filter in _AddonFilter.values) ...<Widget>[
            InkWell(
              key: ValueKey<String>('stremio-filter-${filter.name}'),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              onTap: () => onChanged(filter),
              child: AnimatedContainer(
                duration: AppDurations.fast,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.x4,
                  vertical: AppSpacing.x2,
                ),
                decoration: BoxDecoration(
                  color: selected == filter
                      ? palette.accent.withValues(alpha: 0.18)
                      : palette.surface,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: selected == filter
                        ? palette.accent.withValues(alpha: 0.45)
                        : palette.divider,
                  ),
                ),
                child: Text(
                  filter.label,
                  style: AppText.chipLabel.copyWith(
                    color: selected == filter
                        ? palette.accent
                        : palette.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            if (filter != _AddonFilter.subtitles)
              const SizedBox(width: AppSpacing.x2),
          ],
        ],
      ),
    );
  }
}

class _AddonCard extends StatelessWidget {
  const _AddonCard({
    required this.repo,
    required this.library,
    required this.expanded,
    required this.onToggleExpanded,
    required this.onEnabled,
    required this.onEdit,
    required this.onDelete,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onHomeRows,
  });

  final SourceRepo repo;
  final SourceLibrary library;
  final bool expanded;
  final VoidCallback onToggleExpanded;
  final ValueChanged<bool> onEnabled;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final ValueChanged<bool> onHomeRows;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final bool active = library.repoInstalled(repo);
    final int resources = repo.sources.length;
    final int catalogues = repo.sources.length;
    return Container(
      key: ValueKey<String>('stremio-addon-${repo.id}'),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: palette.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.x4,
              AppSpacing.x4,
              AppSpacing.x3,
              AppSpacing.x2,
            ),
            child: Row(
              children: <Widget>[
                SourceAvatar(
                  name: repo.name,
                  icon: Icons.extension_rounded,
                  size: 44,
                ),
                const SizedBox(width: AppSpacing.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        repo.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.rowTitle.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        'Version 1.0.0',
                        style: AppText.caption.copyWith(
                          color: palette.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                Transform.scale(
                  scale: 0.85,
                  child: Switch(
                    key: ValueKey<String>('stremio-addon-toggle-${repo.id}'),
                    value: active,
                    onChanged: onEnabled,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.x4,
              0,
              AppSpacing.x2,
              AppSpacing.x2,
            ),
            child: Row(
              children: <Widget>[
                _AddonAction(
                  icon: Icons.arrow_upward_rounded,
                  tooltip: 'Move up',
                  onPressed: onMoveUp,
                ),
                _AddonAction(
                  icon: Icons.arrow_downward_rounded,
                  tooltip: 'Move down',
                  onPressed: onMoveDown,
                ),
                const SizedBox(width: AppSpacing.x2),
                _AddonAction(
                  icon: Icons.edit_outlined,
                  tooltip: 'Edit addon URL',
                  onPressed: onEdit,
                ),
                _AddonAction(
                  icon: Icons.delete_outline_rounded,
                  tooltip: 'Remove addon',
                  onPressed: onDelete,
                ),
              ],
            ),
          ),
          Divider(height: 1, color: palette.divider),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.x4,
              AppSpacing.x3,
              AppSpacing.x4,
              AppSpacing.x2,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: AppSpacing.x2,
                  runSpacing: AppSpacing.x2,
                  children: <Widget>[
                    if (active) const SourcePill(label: 'Active'),
                    SourcePill(
                      label: '$resources resources',
                      color: palette.textSecondary,
                      filled: false,
                    ),
                    SourcePill(
                      label: '$catalogues catalogues',
                      color: palette.textSecondary,
                      filled: false,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.x3),
                Text(
                  '$catalogues catalogues · metadata',
                  style: AppText.rowSubtitle.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.x1),
                Text(
                  'Local preview addon · stored on this device',
                  style: AppText.caption.copyWith(
                    color: palette.textTertiary,
                  ),
                ),
                const SizedBox(height: AppSpacing.x3),
                InkWell(
                  key: ValueKey<String>('stremio-home-rows-${repo.id}'),
                  borderRadius: BorderRadius.circular(AppRadius.small),
                  onTap: onToggleExpanded,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: AppSpacing.x1),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text('Home rows', style: AppText.rowTitle),
                              const SizedBox(height: 1),
                              Text(
                                'Hide rows while keeping metadata available',
                                style: AppText.caption.copyWith(
                                  color: palette.textTertiary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          expanded
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                          color: palette.textTertiary,
                        ),
                      ],
                    ),
                  ),
                ),
                if (expanded)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Show Home rows', style: AppText.rowTitle),
                    value: library.repoHomeRows(repo),
                    onChanged: onHomeRows,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AddonAction extends StatelessWidget {
  const _AddonAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      icon: Icon(icon, size: 20, color: palette.textTertiary),
    );
  }
}
