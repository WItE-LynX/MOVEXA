import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/content/content_type.dart';
import '../../core/library/library_models.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/app_sheet.dart';
import '../../core/ui/artwork.dart';
import '../../core/ui/press_scale.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../catalogue/data/mock_library.dart';
import '../detail/title_detail_screen.dart';
import 'list_dialogs.dart';
import 'recycle_bin_screen.dart';

/// S06 — My List, reworked for CR-09.
///
/// The top pill carries the profile picture, the MOVEXA LIST title, search and
/// the sort/options menu. The type pill starts on Home's active content type.
/// The status chips cover the default lists; custom lists add their own chips
/// for the active type only. "All" is the union of default-list titles, never a
/// custom list.
class MyListScreen extends StatefulWidget {
  const MyListScreen({super.key, this.isTab = false});

  final bool isTab;

  @override
  State<MyListScreen> createState() => _MyListScreenState();
}

enum _ListSort {
  recentlySaved('Recently saved'),
  recentlyUpdated('Recently updated'),
  az('A to Z'),
  rating('Rating'),
  release('Release date'),
  progress('Progress');

  const _ListSort(this.label);

  final String label;
}

class _MyListScreenState extends State<MyListScreen>
    with SingleTickerProviderStateMixin {
  ContentType? _type;
  ContentType? _lastHomeType;
  LibraryStatus? _status;
  String? _customListId;
  bool _initialised = false;
  bool _searching = false;
  bool _editMode = false;
  bool _gridReady = false;
  bool _gateScheduled = false;
  String _query = '';
  _ListSort _sort = _ListSort.recentlySaved;
  final Set<String> _selected = <String>{};
  final TextEditingController _searchController = TextEditingController();
  late final AnimationController _entrance;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: AppDurations.listEntrance,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final AppSettingsController settings = AppSettingsScope.of(context);
    MockLibrary.ensureSeeded(settings);
    if (!_initialised) {
      _initialised = true;
      _lastHomeType = settings.contentType;
      _type = settings.contentType;
    } else if (_lastHomeType != settings.contentType) {
      _lastHomeType = settings.contentType;
      _type = settings.contentType;
      _status = null;
      _customListId = null;
      _selected.clear();
    }
    if (!_gateScheduled) {
      _gateScheduled = true;
      if (settings.motionDisabled || settings.performanceModeOn) {
        _gridReady = true;
      } else {
        _entrance.duration = AppDurations.listEntrance * settings.motionScale;
        _entrance.forward();
        Future<void>.delayed(AppDurations.listSkeletonHold, () {
          if (mounted) setState(() => _gridReady = true);
        });
      }
    } else if (!settings.motionDisabled &&
        !settings.performanceModeOn &&
        !_entrance.isAnimating &&
        _entrance.value == 0) {
      _entrance.duration = AppDurations.listEntrance * settings.motionScale;
      _entrance.forward();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _playEntrance() {
    final AppSettingsController settings = AppSettingsScope.of(context);
    if (settings.motionDisabled || settings.performanceModeOn) return;
    _entrance.duration = AppDurations.listEntrance * settings.motionScale;
    _entrance.forward(from: 0);
  }

  List<CatalogueEntry> _visibleEntries(AppSettingsController settings) {
    final String needle = _query.trim().toLowerCase();
    final List<CatalogueEntry> entries = <CatalogueEntry>[];
    for (final LibraryEntry saved in settings.libraryEntries) {
      if (_customListId != null) {
        final CustomList? list = settings.customList(_customListId!);
        if (list == null || saved.contentType != list.contentType) continue;
        if (!saved.customListIds.contains(list.id)) continue;
      } else {
        if (_type != null && saved.contentType != _type) continue;
        if (_status != null) {
          if (!saved.hasStatus(_status!)) continue;
        } else if (!saved.hasDefaultList) {
          // All merges the default lists only. A custom-only title stays under
          // its own custom chip.
          continue;
        }
      }
      final CatalogueEntry? entry = MockCatalogue.entryFor(saved.titleId);
      if (entry == null) continue;
      if (settings.profileKidsMode && entry.title.adultRated) continue;
      if (needle.isNotEmpty &&
          !entry.title.title.toLowerCase().contains(needle)) {
        continue;
      }
      entries.add(entry);
    }
    entries.sort((CatalogueEntry a, CatalogueEntry b) {
      return _compare(a, b, settings);
    });
    return entries;
  }

  int _compare(
    CatalogueEntry a,
    CatalogueEntry b,
    AppSettingsController settings,
  ) {
    int byTitle() =>
        a.title.title.toLowerCase().compareTo(b.title.title.toLowerCase());

    switch (_sort) {
      case _ListSort.recentlySaved:
        final DateTime aTime =
            settings.libraryEntry(a.id)?.addedAt ?? DateTime(0);
        final DateTime bTime =
            settings.libraryEntry(b.id)?.addedAt ?? DateTime(0);
        final int result = bTime.compareTo(aTime);
        return result != 0 ? result : byTitle();
      case _ListSort.recentlyUpdated:
        final DateTime aTime =
            settings.libraryEntry(a.id)?.updatedAt ?? DateTime(0);
        final DateTime bTime =
            settings.libraryEntry(b.id)?.updatedAt ?? DateTime(0);
        final int result = bTime.compareTo(aTime);
        return result != 0 ? result : byTitle();
      case _ListSort.az:
        return byTitle();
      case _ListSort.rating:
        final int result = b.title.rating.compareTo(a.title.rating);
        return result != 0 ? result : byTitle();
      case _ListSort.release:
        final int result = b.title.year.compareTo(a.title.year);
        return result != 0 ? result : byTitle();
      case _ListSort.progress:
        final int result =
            settings.progressFor(b.id).compareTo(settings.progressFor(a.id));
        return result != 0 ? result : byTitle();
    }
  }

  Future<void> _removeSelected(AppSettingsController settings) async {
    if (_selected.isEmpty) return;
    final bool confirmed = await showAppDialog(
      context,
      title: 'Remove ${_selected.length} '
          '${_selected.length == 1 ? 'item' : 'items'}?',
      message: 'Removed items move to the Recycle Bin and can be restored '
          'later.',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    for (final String id in _selected.toList()) {
      settings.removeFromLibrary(id);
    }
    setState(() {
      _selected.clear();
      _editMode = false;
    });
  }

  void _toggleSelected(String id) {
    setState(() {
      if (!_selected.remove(id)) _selected.add(id);
    });
  }

  Future<void> _openOptions() async {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final CustomList? custom =
        _customListId == null ? null : settings.customList(_customListId!);
    final String? action = await showAppSheet<String>(
      context,
      title: 'My List options',
      glass: true,
      child: Column(
        key: const ValueKey<String>('my-list-sort-sheet'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'SORT BY',
            style: AppText.overline.copyWith(
              color: palette.textTertiary,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: AppSpacing.x2),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double tileWidth =
                  (constraints.maxWidth - AppSpacing.x2) / 2;
              return Wrap(
                spacing: AppSpacing.x2,
                runSpacing: AppSpacing.x2,
                children: <Widget>[
                  for (final _ListSort sort in _ListSort.values)
                    SizedBox(
                      width: tileWidth,
                      child: _SortTile(
                        key: ValueKey<String>('my-list-sort-${sort.name}'),
                        label: sort.label,
                        selected: _sort == sort,
                        onTap: () =>
                            Navigator.of(context).pop('sort:${sort.name}'),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.x4),
          Divider(color: palette.divider, height: 1),
          const SizedBox(height: AppSpacing.x2),
          if (_type != null)
            ListTile(
              key: const ValueKey<String>('my-list-new-list'),
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.add_rounded, color: palette.accent),
              title: Text('New list', style: AppText.rowLabel),
              subtitle: Text(
                'For ${_type!.shortLabel} only',
                style: AppText.caption.copyWith(color: palette.textSecondary),
              ),
              onTap: () => Navigator.of(context).pop('new'),
            ),
          if (custom != null) ...<Widget>[
            ListTile(
              key: const ValueKey<String>('my-list-rename-list'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.edit_outlined),
              title: Text('Rename "${custom.name}"', style: AppText.rowLabel),
              onTap: () => Navigator.of(context).pop('rename'),
            ),
            ListTile(
              key: const ValueKey<String>('my-list-delete-list'),
              contentPadding: EdgeInsets.zero,
              leading:
                  Icon(Icons.delete_outline_rounded, color: palette.danger),
              title: Text(
                'Delete "${custom.name}"',
                style: AppText.rowLabel.copyWith(color: palette.danger),
              ),
              onTap: () => Navigator.of(context).pop('delete'),
            ),
          ],
          ListTile(
            key: const ValueKey<String>('my-list-select'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.checklist_rounded),
            title: Text('Select titles', style: AppText.rowLabel),
            onTap: () => Navigator.of(context).pop('select'),
          ),
          ListTile(
            key: const ValueKey<String>('my-list-recycle'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.delete_outline_rounded),
            title: Text('Recycle Bin', style: AppText.rowLabel),
            onTap: () => Navigator.of(context).pop('recycle'),
          ),
          const SizedBox(height: AppSpacing.x4),
        ],
      ),
    );
    if (!mounted || action == null) return;
    if (action.startsWith('sort:')) {
      final String name = action.substring(5);
      setState(() {
        _sort = _ListSort.values.firstWhere(
          (_ListSort sort) => sort.name == name,
          orElse: () => _sort,
        );
      });
      return;
    }
    switch (action) {
      case 'new':
        await _createList();
      case 'rename':
        await _renameList();
      case 'delete':
        await _deleteList();
      case 'select':
        setState(() {
          _editMode = true;
          _selected.clear();
        });
      case 'recycle':
        _openRecycleBin();
    }
  }

  Future<void> _createList() async {
    final ContentType? type = _type;
    if (type == null) return;
    final AppSettingsController settings = AppSettingsScope.of(context);
    final String? name = await showListNameDialog(
      context,
      title: 'New list',
      confirmLabel: 'Create',
      validate: (String value) {
        if (value.trim().isEmpty) return 'Enter a list name.';
        if (settings.hasCustomListName(value, type)) {
          return 'That name is already used for ${type.shortLabel}.';
        }
        return null;
      },
    );
    if (name == null || !mounted) return;
    final CustomList? list = settings.createCustomList(name, type);
    if (list == null) return;
    setState(() {
      _customListId = list.id;
      _status = null;
    });
  }

  Future<void> _renameList() async {
    final String? id = _customListId;
    if (id == null) return;
    final AppSettingsController settings = AppSettingsScope.of(context);
    final CustomList? list = settings.customList(id);
    if (list == null) return;
    final String? name = await showListNameDialog(
      context,
      title: 'Rename list',
      confirmLabel: 'Rename',
      initialName: list.name,
      validate: (String value) {
        if (value.trim().isEmpty) return 'Enter a list name.';
        if (settings.hasCustomListName(
          value,
          list.contentType,
          exceptId: list.id,
        )) {
          return 'That name is already used for ${list.contentType.shortLabel}.';
        }
        return null;
      },
    );
    if (name == null || !mounted) return;
    settings.renameCustomList(list.id, name);
  }

  Future<void> _deleteList() async {
    final String? id = _customListId;
    if (id == null) return;
    final AppSettingsController settings = AppSettingsScope.of(context);
    final CustomList? list = settings.customList(id);
    if (list == null) return;
    final bool confirmed = await showAppDialog(
      context,
      title: 'Delete "${list.name}"?',
      message: 'Titles that are only in this list leave My List. Titles that '
          'are also in a default list stay saved.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    settings.deleteCustomList(list.id);
    setState(() {
      _customListId = null;
      _selected.clear();
    });
  }

  void _openRecycleBin() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const RecycleBinScreen()),
    );
  }

  void _selectType(ContentType? type) {
    setState(() {
      _type = type;
      _status = null;
      _customListId = null;
      _selected.clear();
    });
    _playEntrance();
  }

  void _selectStatus(LibraryStatus? status) {
    setState(() {
      _status = status;
      _customListId = null;
      _selected.clear();
    });
    _playEntrance();
  }

  void _selectCustomList(String id) {
    setState(() {
      _customListId = id;
      _status = null;
      _selected.clear();
    });
    _playEntrance();
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final List<CatalogueEntry> entries = _visibleEntries(settings);
    final CustomList? custom =
        _customListId == null ? null : settings.customList(_customListId!);
    final List<CustomList> typeLists =
        _type == null ? const <CustomList>[] : settings.customListsFor(_type!);
    final bool motion = !settings.motionDisabled && !settings.performanceModeOn;

    return Scaffold(
      key: const ValueKey<String>('my-list-screen'),
      backgroundColor: palette.bg,
      body: Stack(
        children: <Widget>[
          Positioned(
            top: -140,
            left: -80,
            right: -80,
            height: 360,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: <Color>[
                      palette.accent.withValues(alpha: 0.16),
                      palette.accent.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              children: <Widget>[
                _GlassHeader(
                  isTab: widget.isTab,
                  searching: _searching,
                  initials: settings.profileInitials,
                  intensity: settings.glassIntensity,
                  onBack: widget.isTab
                      ? null
                      : () => Navigator.of(context).maybePop(),
                  onSearch: () {
                    setState(() {
                      _searching = !_searching;
                      if (!_searching) {
                        _query = '';
                        _searchController.clear();
                      }
                    });
                  },
                  onOptions: _openOptions,
                ),
                if (_searching)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageInset,
                      AppSpacing.x1,
                      AppSpacing.pageInset,
                      AppSpacing.x2,
                    ),
                    child: TextField(
                      key: const ValueKey<String>('my-list-search-field'),
                      controller: _searchController,
                      autofocus: true,
                      onChanged: (String value) =>
                          setState(() => _query = value),
                      decoration: InputDecoration(
                        hintText: 'Search saved titles',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear',
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                                icon: const Icon(Icons.close_rounded),
                              ),
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.x2),
                _SlidingChipBar(
                  indicatorKey:
                      const ValueKey<String>('my-list-type-indicator'),
                  motionDuration: motion ? AppDurations.fast : Duration.zero,
                  selectedId:
                      _type == null ? 'type-all' : 'type-${_type!.name}',
                  chips: <_SlidingChip>[
                    _SlidingChip(
                      id: 'type-all',
                      child: _SlidingChipButton(
                        key: const ValueKey<String>('type-chip-all'),
                        label: 'All',
                        selected: _type == null,
                        onTap: () => _selectType(null),
                      ),
                    ),
                    for (final ContentType type in ContentType.values)
                      _SlidingChip(
                        id: 'type-${type.name}',
                        child: _SlidingChipButton(
                          key: ValueKey<String>('type-chip-${type.name}'),
                          label: type.shortLabel,
                          selected: _type == type,
                          onTap: () => _selectType(type),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.x2),
                _SlidingChipBar(
                  indicatorKey:
                      const ValueKey<String>('my-list-status-indicator'),
                  motionDuration: motion ? AppDurations.fast : Duration.zero,
                  selectedId: _customListId != null
                      ? null
                      : (_status == null
                          ? 'status-all'
                          : 'status-${_status!.name}'),
                  chips: <_SlidingChip>[
                    _SlidingChip(
                      id: 'status-all',
                      child: _SlidingChipButton(
                        key: const ValueKey<String>('my-list-status-all'),
                        label: 'All',
                        selected: _status == null && _customListId == null,
                        onTap: () => _selectStatus(null),
                      ),
                    ),
                    for (final LibraryStatus status in _statusChips)
                      _SlidingChip(
                        id: 'status-${status.name}',
                        child: _SlidingChipButton(
                          key: ValueKey<String>(
                            'my-list-status-${status.name}',
                          ),
                          label: status.label,
                          selected: _status == status,
                          onTap: () => _selectStatus(status),
                        ),
                      ),
                    if (_type != null)
                      for (final CustomList list in typeLists)
                        _SlidingChip(
                          id: 'custom-${list.id}',
                          child: _SlidingChipButton(
                            key: ValueKey<String>(
                              'my-list-custom-${list.id}',
                            ),
                            label: list.name,
                            icon: Icons.list_alt_rounded,
                            selected: _customListId == list.id,
                            onTap: () => _selectCustomList(list.id),
                          ),
                        ),
                  ],
                ),
                const SizedBox(height: AppSpacing.x2),
                Expanded(
                  child: entries.isEmpty
                      ? _emptyView(context, custom)
                      : (!_gridReady && motion
                          ? const _MyListSkeleton()
                          : _buildGrid(
                              context, settings, entries, custom, motion)),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _editMode
          ? SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageInset,
                  AppSpacing.x2,
                  AppSpacing.pageInset,
                  AppSpacing.x3,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() {
                            _editMode = false;
                            _selected.clear();
                          });
                        },
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.x3),
                    Expanded(
                      child: FilledButton(
                        key: const ValueKey<String>('my-list-remove'),
                        onPressed: _selected.isEmpty
                            ? null
                            : () => _removeSelected(settings),
                        child: Text('Remove (${_selected.length})'),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildGrid(
    BuildContext context,
    AppSettingsController settings,
    List<CatalogueEntry> entries,
    CustomList? custom,
    bool motion,
  ) {
    return GridView.builder(
      key: const ValueKey<String>('my-list-grid'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageInset,
        AppSpacing.x2,
        AppSpacing.pageInset,
        AppSizes.shellBottomInset,
      ),
      itemCount: entries.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: AppSizes.gridSpacing,
        mainAxisSpacing: AppSizes.gridRowSpacing,
        childAspectRatio: AppSizes.libraryGridAspect,
      ),
      itemBuilder: (BuildContext context, int index) {
        final CatalogueEntry entry = entries[index];
        final List<LibraryStatus> statuses = settings.statusesFor(entry.id);
        final String? statusLabel;
        if (custom != null) {
          statusLabel = custom.name;
        } else if (statuses.isEmpty) {
          statusLabel = null;
        } else if (statuses.length == 1) {
          statusLabel = statuses.first.label;
        } else {
          statusLabel = '${statuses.first.label} +${statuses.length - 1}';
        }
        final double progress = settings.progressFor(entry.id);
        final Widget card = _SavedPoster(
          key: ValueKey<String>('my-list-${entry.id}'),
          entry: entry,
          progress: progress > 0 ? progress : null,
          statusLabel: statusLabel,
          selected: _selected.contains(entry.id),
          onTap: () {
            if (_editMode) {
              _toggleSelected(entry.id);
              return;
            }
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => TitleDetailScreen(entry: entry),
              ),
            );
          },
          onLongPress: () {
            setState(() {
              _editMode = true;
              _toggleSelected(entry.id);
            });
          },
        );
        if (!motion) return card;
        final double start = (index * 0.05).clamp(0.0, 0.40).toDouble();
        final Animation<double> curved = CurvedAnimation(
          parent: _entrance,
          curve: Interval(
            start,
            (start + 0.55).clamp(0.0, 1.0),
            curve: AppCurves.standard,
          ),
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.06),
              end: Offset.zero,
            ).animate(curved),
            child: card,
          ),
        );
      },
    );
  }

  static const List<LibraryStatus> _statusChips = <LibraryStatus>[
    LibraryStatus.watching,
    LibraryStatus.planned,
    LibraryStatus.completed,
    LibraryStatus.dropped,
  ];

  Widget _emptyView(BuildContext context, CustomList? custom) {
    final AppPalette palette = AppPalette.of(context);
    final bool searching = _query.trim().isNotEmpty;
    final String title;
    final String message;
    if (searching) {
      title = 'No saved title matches';
      message = 'Try a different title or clear the saved-title search.';
    } else if (custom != null) {
      title = 'This list is empty';
      message = 'Save a title and tick "${custom.name}" in the save sheet.';
    } else if (_status != null) {
      title = 'Nothing ${_status!.label.toLowerCase()} yet';
      message = 'Change the status chip or save another title.';
    } else if (_type != null) {
      title = 'Nothing saved in ${_type!.shortLabel} yet';
      message = 'Save a title from its detail page. Custom lists appear as '
          'extra chips for this type.';
    } else {
      title = 'Nothing saved yet';
      message = 'Save a title from its detail page. All shows the default '
          'lists across the four content types; custom lists live under their '
          'own type.';
    }
    return Column(
      children: <Widget>[
        if (custom != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageInset,
              AppSpacing.x2,
              AppSpacing.pageInset,
              0,
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.list_alt_rounded,
                  size: AppSizes.iconSmall,
                  color: palette.accent,
                ),
                const SizedBox(width: AppSpacing.x2),
                Expanded(
                  child: Text(
                    '${custom.name} · ${custom.contentType.label}',
                    style:
                        AppText.caption.copyWith(color: palette.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: _EmptyState(
            title: title,
            message: message,
            actionLabel: searching ? 'Clear search' : null,
            onAction: searching
                ? () {
                    _searchController.clear();
                    setState(() => _query = '');
                  }
                : null,
          ),
        ),
      ],
    );
  }
}

class _GlassHeader extends StatelessWidget {
  const _GlassHeader({
    required this.isTab,
    required this.searching,
    required this.initials,
    required this.intensity,
    required this.onBack,
    required this.onSearch,
    required this.onOptions,
  });

  final bool isTab;
  final bool searching;
  final String initials;
  final double intensity;
  final VoidCallback? onBack;
  final VoidCallback onSearch;
  final VoidCallback onOptions;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final bool hasInitials = initials.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageInset,
        AppSpacing.x2,
        AppSpacing.pageInset,
        AppSpacing.x2,
      ),
      child: Container(
        key: const ValueKey<String>('my-list-header'),
        height: AppSizes.listTopPillHeight,
        padding: const EdgeInsets.only(left: AppSpacing.x2, right: 2),
        decoration: BoxDecoration(
          color: AppColors.dockGlassTint(intensity),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: AppColors.dockGlassBorder),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              AppColors.dockGlassHighlightTop,
              AppColors.dockGlassHighlightBottom,
            ],
          ),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: AppColors.dockGlassShadow,
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: <Widget>[
            if (!isTab) ...<Widget>[
              IconButton(
                tooltip: 'Back',
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const SizedBox(width: AppSpacing.x1),
            ],
            Container(
              key: const ValueKey<String>('my-list-avatar'),
              width: AppSizes.listTopPillAvatar,
              height: AppSizes.listTopPillAvatar,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    palette.accent.withValues(alpha: 0.72),
                    AppColors.dockAvatarBottom,
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.22),
                ),
              ),
              child: hasInitials
                  ? Text(
                      initials,
                      style: AppText.chipLabel.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    )
                  : Icon(
                      Icons.person_rounded,
                      size: 22,
                      color: Colors.white.withValues(alpha: 0.94),
                    ),
            ),
            const SizedBox(width: AppSpacing.x3),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'MOVEXA LIST',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.overline.copyWith(
                      color: palette.accent,
                      letterSpacing: 1.4,
                    ),
                  ),
                  Text(
                    'Your saved titles',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.rowTitle.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              key: const ValueKey<String>('my-list-search'),
              tooltip: 'Search saved titles',
              onPressed: onSearch,
              icon: Icon(
                searching ? Icons.search_off_rounded : Icons.search_rounded,
              ),
            ),
            IconButton(
              key: const ValueKey<String>('my-list-more'),
              tooltip: 'Sort and list options',
              onPressed: onOptions,
              icon: const Icon(Icons.more_vert_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _SortTile extends StatelessWidget {
  const _SortTile({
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
    return Material(
      color: selected
          ? palette.accent.withValues(alpha: 0.18)
          : palette.surface2.withValues(alpha: 0.55),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(
          color: selected ? palette.accent : palette.divider,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        child: SizedBox(
          height: AppSpacing.minTapTarget,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x2),
            child: Row(
              children: <Widget>[
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  size: AppSizes.iconSmall,
                  color: selected ? palette.accent : palette.textTertiary,
                ),
                const SizedBox(width: AppSpacing.x1),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.chipLabel.copyWith(
                      color: selected
                          ? palette.textPrimary
                          : palette.textSecondary,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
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

class _SlidingChip {
  const _SlidingChip({required this.id, required this.child});

  final String id;
  final Widget child;
}

class _SlidingChipBar extends StatefulWidget {
  const _SlidingChipBar({
    required this.chips,
    required this.selectedId,
    required this.motionDuration,
    this.indicatorKey,
  });

  final List<_SlidingChip> chips;
  final String? selectedId;
  final Duration motionDuration;
  final Key? indicatorKey;

  @override
  State<_SlidingChipBar> createState() => _SlidingChipBarState();
}

class _SlidingChipBarState extends State<_SlidingChipBar> {
  final GlobalKey _stackKey = GlobalKey();
  final Map<String, GlobalKey> _measureKeys = <String, GlobalKey>{};
  Rect? _rect;
  String? _measuredId;

  @override
  void initState() {
    super.initState();
    _syncKeys();
    _scheduleMeasure();
  }

  @override
  void didUpdateWidget(covariant _SlidingChipBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncKeys();
    if (oldWidget.selectedId != widget.selectedId ||
        oldWidget.chips.length != widget.chips.length) {
      _scheduleMeasure();
    }
  }

  void _syncKeys() {
    final Set<String> ids =
        widget.chips.map((_SlidingChip chip) => chip.id).toSet();
    _measureKeys.removeWhere(
      (String id, GlobalKey key) => !ids.contains(id),
    );
    for (final _SlidingChip chip in widget.chips) {
      _measureKeys.putIfAbsent(chip.id, () => GlobalKey());
    }
  }

  void _scheduleMeasure() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final String? id = widget.selectedId;
      if (id == null) {
        if (_rect != null) {
          setState(() {
            _rect = null;
            _measuredId = null;
          });
        }
        return;
      }
      final RenderBox? stack =
          _stackKey.currentContext?.findRenderObject() as RenderBox?;
      final RenderBox? chip =
          _measureKeys[id]?.currentContext?.findRenderObject() as RenderBox?;
      if (stack == null || chip == null || !stack.hasSize || !chip.hasSize) {
        return;
      }
      final Offset topLeft = chip.localToGlobal(Offset.zero, ancestor: stack);
      final Rect rect = topLeft & chip.size;
      if (_rect != rect || _measuredId != id) {
        setState(() {
          _rect = rect;
          _measuredId = id;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final bool show = _rect != null && widget.selectedId == _measuredId;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageInset),
      child: Stack(
        key: _stackKey,
        children: <Widget>[
          if (show)
            AnimatedPositioned(
              key: widget.indicatorKey,
              duration: widget.motionDuration,
              curve: AppCurves.drawer,
              left: _rect!.left,
              top: _rect!.top,
              width: _rect!.width,
              height: _rect!.height,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.accent,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: palette.accent.withValues(alpha: 0.28),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
              ),
            ),
          Row(
            children: <Widget>[
              for (int i = 0; i < widget.chips.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: AppSizes.chipGap),
                KeyedSubtree(
                  key: _measureKeys[widget.chips[i].id],
                  child: widget.chips[i].child,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _SlidingChipButton extends StatelessWidget {
  const _SlidingChipButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          onTap: onTap,
          child: SizedBox(
            height: AppSizes.chipHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.chipPaddingH,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(
                      icon,
                      size: 14,
                      color:
                          selected ? palette.onAccent : palette.textSecondary,
                    ),
                    const SizedBox(width: 5),
                  ],
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.chipLabel.copyWith(
                      color:
                          selected ? palette.onAccent : palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MyListSkeleton extends StatelessWidget {
  const _MyListSkeleton();

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      key: const ValueKey<String>('my-list-skeleton'),
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageInset,
        AppSpacing.x2,
        AppSpacing.pageInset,
        AppSizes.shellBottomInset,
      ),
      itemCount: 6,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: AppSizes.gridSpacing,
        mainAxisSpacing: AppSizes.gridRowSpacing,
        childAspectRatio: AppSizes.libraryGridAspect,
      ),
      itemBuilder: (BuildContext context, int index) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const AspectRatio(
              aspectRatio:
                  AppSizes.seeAllPosterWidth / AppSizes.seeAllPosterHeight,
              child: SkeletonBox(radius: AppRadius.card),
            ),
            const SizedBox(height: AppSpacing.x2),
            const SkeletonBox(width: 92, height: 12, radius: 4),
            const SizedBox(height: AppSpacing.x1),
            const SkeletonBox(width: 58, height: 9, radius: 4),
          ],
        );
      },
    );
  }
}

class _SavedPoster extends StatelessWidget {
  const _SavedPoster({
    super.key,
    required this.entry,
    required this.progress,
    required this.statusLabel,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  final CatalogueEntry entry;
  final double? progress;
  final String? statusLabel;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final String title = entry.title.title;
    return Semantics(
      button: true,
      selected: selected,
      label: '$title, saved',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AspectRatio(
            aspectRatio:
                AppSizes.seeAllPosterWidth / AppSizes.seeAllPosterHeight,
            child: PressScale(
              scale: 0.975,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    Artwork(
                      artIndex: entry.title.artIndex,
                      seed: title,
                      asset: entry.title.artAsset,
                      glyphSize: AppSizes.posterGlyph,
                      glyphOpacity: 0.18,
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            AppColors.transparent,
                            AppColors.savedScrimMid,
                            AppColors.savedScrimBottom,
                          ],
                          stops: <double>[0.32, 0.62, 1],
                        ),
                      ),
                    ),
                    Positioned(
                      top: AppSpacing.x2,
                      left: AppSpacing.x2,
                      child: _PosterBadge(
                        key: ValueKey<String>('my-list-saved-${entry.id}'),
                        icon: Icons.bookmark_rounded,
                        color: palette.accent,
                      ),
                    ),
                    Positioned(
                      top: AppSpacing.x2,
                      right: AppSpacing.x2,
                      child: _PosterBadge(
                        icon: Icons.star_rounded,
                        label: entry.title.ratingLabel,
                        color: AppColors.rating,
                      ),
                    ),
                    Positioned(
                      left: AppSpacing.x2,
                      right: AppSpacing.x2,
                      bottom: AppSpacing.x2,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          if (statusLabel != null)
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: _PosterStatusPill(label: statusLabel!),
                              ),
                            )
                          else
                            const Spacer(),
                          if (progress != null)
                            _ProgressRing(
                              key: ValueKey<String>(
                                'my-list-progress-${entry.id}',
                              ),
                              value: progress!,
                            ),
                        ],
                      ),
                    ),
                    if (selected)
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: palette.accent.withValues(alpha: 0.18),
                            border: Border.all(
                              color: palette.accent,
                              width: 2,
                            ),
                            borderRadius: BorderRadius.circular(AppRadius.card),
                          ),
                          child: Center(
                            child: Icon(
                              Icons.check_circle_rounded,
                              size: 30,
                              color: palette.accent,
                            ),
                          ),
                        ),
                      ),
                    Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        onTap: onTap,
                        onLongPress: onLongPress,
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.x2),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${entry.contentType.shortLabel} · ${entry.title.year}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.pill.copyWith(
              color: palette.textTertiary,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _PosterBadge extends StatelessWidget {
  const _PosterBadge({
    super.key,
    required this.icon,
    this.label,
    this.color = Colors.white,
  });

  final IconData icon;
  final String? label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 26,
      padding: EdgeInsets.symmetric(horizontal: label == null ? 6 : 7),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: color),
          if (label != null) ...<Widget>[
            const SizedBox(width: 3),
            Text(
              label!,
              style: AppText.badge.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PosterStatusPill extends StatelessWidget {
  const _PosterStatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x2),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: palette.accent,
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.badge.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  const _ProgressRing({super.key, required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final double clamped = value.clamp(0, 1).toDouble();
    return SizedBox(
      width: AppSizes.savedRing,
      height: AppSizes.savedRing,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Positioned.fill(
            child: CustomPaint(
              painter: _RingPainter(
                value: clamped,
                track: Colors.white.withValues(alpha: 0.28),
                color: palette.accent,
              ),
            ),
          ),
          Text(
            '${(clamped * 100).round()}%',
            style: AppText.badge.copyWith(
              fontSize: AppSizes.savedRingLabel,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.value,
    required this.track,
    required this.color,
  });

  final double value;
  final Color track;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const double stroke = AppSizes.savedRingStroke;
    final Rect rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final Paint base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    final Paint arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * value, false, arc);
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.value != value ||
        oldDelegate.track != track ||
        oldDelegate.color != color;
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Center(
      key: const ValueKey<String>('my-list-empty'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x4,
          AppSpacing.pageInset,
          AppSizes.shellBottomInset,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: 190,
              height: 142,
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Transform.rotate(
                    angle: -0.14,
                    child: const _EmptyPoster(
                      tint: AppColors.quickTileTint,
                      offset: Offset(-26, 6),
                    ),
                  ),
                  Transform.rotate(
                    angle: 0.12,
                    child: const _EmptyPoster(
                      tint: AppColors.profileAvatarPlaceholder,
                      offset: Offset(26, 6),
                    ),
                  ),
                  _EmptyPoster(
                    tint: palette.accent,
                    offset: Offset.zero,
                    highlighted: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.x5),
            Text(title, style: AppText.title, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.x2),
            Text(
              message,
              style: AppText.body.copyWith(color: palette.textSecondary),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: AppSpacing.x5),
              FilledButton(
                key: const ValueKey<String>('my-list-empty-action'),
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyPoster extends StatelessWidget {
  const _EmptyPoster({
    required this.tint,
    required this.offset,
    this.highlighted = false,
  });

  final Color tint;
  final Offset offset;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Transform.translate(
      offset: offset,
      child: Container(
        width: 88,
        height: 124,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.card),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              tint.withValues(alpha: highlighted ? 0.55 : 0.30),
              palette.surface2,
            ],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: highlighted ? 0.24 : 0.10),
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Center(
          child: Icon(
            Icons.bookmark_border_rounded,
            size: 30,
            color: Colors.white.withValues(alpha: highlighted ? 0.9 : 0.4),
          ),
        ),
      ),
    );
  }
}
