import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'source_library.dart';
import 'source_models.dart';
import 'source_widgets.dart';

/// The source picked in [showSourcePickerSheet]. A null [sourceId] means
/// Auto Resolve.
class SourcePickerResult {
  const SourcePickerResult.auto() : sourceId = null;

  const SourcePickerResult.source(this.sourceId);

  final String? sourceId;

  bool get isAuto => sourceId == null;
}

/// Per-title source picker, styled like Zangetsu's “Search sources” sheet.
///
/// Auto Resolve stays at the top, then globally pinned sources, then every
/// installed, runnable source for the title's kind. The ecosystem tabs mirror
/// the reference (All / CloudStream / Mihon / …). The choice is local to this
/// title; it never changes the app-wide active source.
Future<SourcePickerResult?> showSourcePickerSheet(
  BuildContext context, {
  required List<SourceEntry> sources,
  String? pinnedSourceId,
  bool includeAuto = true,
  String title = 'Choose source',
  String? emptyMessage,
  SourceLibrary? library,
}) {
  final AppPalette palette = AppPalette.of(context);
  return showModalBottomSheet<SourcePickerResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: palette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius:
          BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
    ),
    builder: (BuildContext context) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.82,
            child: _SourcePickerSheet(
              title: title,
              sources: sources,
              pinnedSourceId: pinnedSourceId,
              includeAuto: includeAuto,
              emptyMessage: emptyMessage,
              library: library,
            ),
          ),
        ),
      );
    },
  );
}

class _SourcePickerSheet extends StatefulWidget {
  const _SourcePickerSheet({
    required this.title,
    required this.sources,
    required this.pinnedSourceId,
    required this.includeAuto,
    required this.emptyMessage,
    required this.library,
  });

  final String title;
  final List<SourceEntry> sources;
  final String? pinnedSourceId;
  final bool includeAuto;
  final String? emptyMessage;
  final SourceLibrary? library;

  @override
  State<_SourcePickerSheet> createState() => _SourcePickerSheetState();
}

class _SourcePickerSheetState extends State<_SourcePickerSheet> {
  final TextEditingController _query = TextEditingController();
  String _search = '';
  String? _ecosystemId;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  List<SourceEcosystem> get _ecosystems {
    final SourceLibrary? library = widget.library;
    if (library == null) return const <SourceEcosystem>[];
    final Map<String, SourceEcosystem> found = <String, SourceEcosystem>{};
    for (final SourceEntry source in widget.sources) {
      final SourceEcosystem? ecosystem = library.ecosystemForSource(source);
      if (ecosystem != null) found[ecosystem.id] = ecosystem;
    }
    return <SourceEcosystem>[
      for (final SourceEcosystem ecosystem in kSourceEcosystems)
        if (found.containsKey(ecosystem.id)) ecosystem,
    ];
  }

  bool _matches(SourceEntry source, String query) {
    if (query.isEmpty) return true;
    final SourceLibrary? library = widget.library;
    final String repoName =
        library?.repoById(source.repoId)?.name.toLowerCase() ?? '';
    return source.name.toLowerCase().contains(query) ||
        (source.internalName ?? '').toLowerCase().contains(query) ||
        (source.description ?? '').toLowerCase().contains(query) ||
        repoName.contains(query);
  }

  List<SourceEntry> get _visible {
    final String query = _search.trim().toLowerCase();
    return widget.sources.where((SourceEntry source) {
      if (!_matches(source, query)) return false;
      if (_ecosystemId == null) return true;
      return widget.library?.ecosystemForSource(source)?.id == _ecosystemId;
    }).toList(growable: false);
  }

  bool _isPinned(SourceEntry source) {
    return widget.library?.sourcePinned(source) ?? false;
  }

  void _togglePin(SourceEntry source) {
    final SourceLibrary? library = widget.library;
    if (library == null) return;
    setState(
        () => library.setSourcePinned(source, !library.sourcePinned(source)));
  }

  void _selectAuto() {
    Navigator.of(context).pop(const SourcePickerResult.auto());
  }

  void _select(SourceEntry source) {
    Navigator.of(context).pop(SourcePickerResult.source(source.id));
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final List<SourceEcosystem> ecosystems = _ecosystems;
    final List<SourceEntry> visible = _visible;
    final List<SourceEntry> pinned = <SourceEntry>[
      for (final SourceEntry source in visible)
        if (_isPinned(source)) source,
    ];
    final List<SourceEntry> others = <SourceEntry>[
      for (final SourceEntry source in visible)
        if (!_isPinned(source)) source,
    ];
    final String empty = widget.emptyMessage ??
        'No installed source can be searched yet. Add a CloudStream '
            'or Mihon extension in Sources first.';

    return Semantics(
      label: widget.title,
      child: Column(
        key: const ValueKey<String>('source-picker-sheet'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const SizedBox(height: AppSpacing.x2),
          Center(
            child: Container(
              width: AppSizes.sheetGrabberWidth,
              height: AppSizes.sheetGrabberHeight,
              decoration: BoxDecoration(
                color: palette.textTertiary.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.x3),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x4),
            child: _PickerSearchField(
              controller: _query,
              onChanged: (String value) => setState(() => _search = value),
              onClear: () {
                _query.clear();
                setState(() => _search = '');
              },
              showClear: _search.isNotEmpty,
            ),
          ),
          if (ecosystems.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.x2),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x4),
              child: Row(
                children: <Widget>[
                  _EcosystemTab(
                    key: const ValueKey<String>('source-picker-tab-all'),
                    label: 'All',
                    selected: _ecosystemId == null,
                    onTap: () => setState(() => _ecosystemId = null),
                  ),
                  for (final SourceEcosystem ecosystem in ecosystems)
                    _EcosystemTab(
                      key: ValueKey<String>(
                        'source-picker-tab-${ecosystem.id}',
                      ),
                      label: ecosystem.name,
                      selected: _ecosystemId == ecosystem.id,
                      onTap: () => setState(() => _ecosystemId = ecosystem.id),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.x1),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppSpacing.x5),
              children: <Widget>[
                if (widget.includeAuto)
                  _PickerRow(
                    key: const ValueKey<String>('source-picker-auto'),
                    icon: Icons.auto_awesome_rounded,
                    title: 'Auto Resolve',
                    subtitle: 'Try every installed source',
                    selected: widget.pinnedSourceId == null,
                    onTap: _selectAuto,
                  ),
                if (widget.sources.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.x4),
                    child: Text(
                      empty,
                      style:
                          AppText.body.copyWith(color: palette.textSecondary),
                    ),
                  )
                else if (visible.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.x4),
                    child: Text(
                      _search.trim().isEmpty
                          ? 'No source in this ecosystem can be searched yet.'
                          : 'No sources match “${_query.text.trim()}”.',
                      style:
                          AppText.body.copyWith(color: palette.textSecondary),
                    ),
                  )
                else ...<Widget>[
                  if (pinned.isNotEmpty) ...<Widget>[
                    const _PickerSectionHeader(label: 'PINNED'),
                    for (final SourceEntry source in pinned)
                      _sourceRow(source, pinned: true),
                  ],
                  if (others.isNotEmpty) ...<Widget>[
                    if (pinned.isNotEmpty)
                      const _PickerSectionHeader(label: 'SOURCES')
                    else
                      const SizedBox(height: AppSpacing.x1),
                    for (final SourceEntry source in others)
                      _sourceRow(source, pinned: false),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sourceRow(SourceEntry source, {required bool pinned}) {
    final SourceLibrary? library = widget.library;
    final String subtitle = library?.repoById(source.repoId)?.name ??
        <String>[
          source.kindLabel,
          if (source.language.trim().isNotEmpty) source.language.toUpperCase(),
        ].join(' · ');
    return _PickerRow(
      key: ValueKey<String>('source-picker-${source.id}'),
      avatar: SourceAvatar(
        name: source.name,
        iconUrl: source.iconUrl,
        size: 44,
      ),
      title: source.name,
      subtitle: subtitle,
      selected: source.id == widget.pinnedSourceId,
      onTap: () => _select(source),
      pinned: pinned,
      pinKey: ValueKey<String>('source-picker-pin-${source.id}'),
      onPin: library == null ? null : () => _togglePin(source),
    );
  }
}

class _PickerSearchField extends StatelessWidget {
  const _PickerSearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
    required this.showClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final bool showClear;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return TextField(
      key: const ValueKey<String>('source-picker-search'),
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: AppText.body.copyWith(color: palette.textPrimary),
      cursorColor: palette.accent,
      decoration: InputDecoration(
        hintText: 'Search sources',
        hintStyle: AppText.body.copyWith(color: palette.textTertiary),
        prefixIcon: Icon(
          Icons.search_rounded,
          size: 20,
          color: palette.textTertiary,
        ),
        suffixIcon: showClear
            ? IconButton(
                tooltip: 'Clear search',
                onPressed: onClear,
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: palette.textTertiary,
                ),
              )
            : null,
        filled: true,
        fillColor: palette.surface2,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x4,
          vertical: AppSpacing.x3,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: palette.accent.withValues(alpha: 0.5)),
        ),
      ),
    );
  }
}

class _EcosystemTab extends StatelessWidget {
  const _EcosystemTab({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.small),
      child: Padding(
        padding: const EdgeInsets.only(right: AppSpacing.x5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.x2),
              child: Text(
                label,
                style: AppText.rowTitle.copyWith(
                  color: selected ? palette.textPrimary : palette.textTertiary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            AnimatedContainer(
              duration: AppDurations.fast,
              height: 3,
              width: selected ? 34 : 0,
              decoration: BoxDecoration(
                color: palette.accent,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerSectionHeader extends StatelessWidget {
  const _PickerSectionHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.x4,
        AppSpacing.x4,
        AppSpacing.x4,
        AppSpacing.x1,
      ),
      child: Text(
        label,
        style: AppText.overline.copyWith(
          color: palette.textTertiary,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.icon,
    this.avatar,
    this.pinned = false,
    this.pinKey,
    this.onPin,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Widget? avatar;
  final bool pinned;
  final Key? pinKey;
  final VoidCallback? onPin;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Semantics(
      selected: selected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.x4,
              vertical: 10,
            ),
            child: Row(
              children: <Widget>[
                avatar ??
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: palette.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(AppRadius.small),
                      ),
                      child: Icon(
                        icon ?? Icons.dns_rounded,
                        size: 22,
                        color: palette.accent,
                      ),
                    ),
                const SizedBox(width: AppSpacing.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.rowTitle.copyWith(
                          color: palette.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitle.trim().isNotEmpty)
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.caption.copyWith(
                            color: palette.textTertiary,
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                ),
                if (onPin != null)
                  IconButton(
                    key: pinKey,
                    tooltip: pinned ? 'Unpin source' : 'Pin source',
                    onPressed: onPin,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    icon: Icon(
                      pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                      size: 18,
                      color: pinned ? palette.accent : palette.textTertiary,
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
