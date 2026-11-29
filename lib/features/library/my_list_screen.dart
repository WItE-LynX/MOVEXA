import 'package:flutter/material.dart';

import '../../core/content/content_type.dart';
import '../../core/library/library_models.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/app_sheet.dart';
import '../../core/ui/content_widgets.dart';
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

class _MyListScreenState extends State<MyListScreen> {
  ContentType? _type;
  ContentType? _lastHomeType;
  LibraryStatus? _status;
  String? _customListId;
  bool _initialised = false;
  bool _searching = false;
  bool _editMode = false;
  String _query = '';
  _ListSort _sort = _ListSort.recentlySaved;
  final Set<String> _selected = <String>{};
  final TextEditingController _searchController = TextEditingController();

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
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'SORT BY',
            style: AppText.overline.copyWith(
              color: palette.textTertiary,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: AppSpacing.x1),
          for (final _ListSort sort in _ListSort.values)
            ListTile(
              key: ValueKey<String>('my-list-sort-${sort.name}'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: Icon(
                _sort == sort
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                size: AppSizes.iconMedium,
                color: _sort == sort ? palette.accent : palette.textTertiary,
              ),
              title: Text(sort.label, style: AppText.rowLabel),
              onTap: () => Navigator.of(context).pop('sort:${sort.name}'),
            ),
          const Divider(),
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
  }

  void _selectStatus(LibraryStatus? status) {
    setState(() {
      _status = status;
      _customListId = null;
      _selected.clear();
    });
  }

  void _selectCustomList(String id) {
    setState(() {
      _customListId = id;
      _status = null;
      _selected.clear();
    });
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

    return Scaffold(
      key: const ValueKey<String>('my-list-screen'),
      backgroundColor: palette.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            _TopPill(
              isTab: widget.isTab,
              searching: _searching,
              onBack:
                  widget.isTab ? null : () => Navigator.of(context).maybePop(),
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
                  onChanged: (String value) => setState(() => _query = value),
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
            TypeFilterChips(
                selected: _type, includeAll: true, onSelected: _selectType),
            const SizedBox(height: AppSpacing.x2),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageInset,
              ),
              child: Row(
                children: <Widget>[
                  _ListChip(
                    key: const ValueKey<String>('my-list-status-all'),
                    label: 'All',
                    selected: _status == null && _customListId == null,
                    onTap: () => _selectStatus(null),
                  ),
                  for (final LibraryStatus status in _statusChips) ...<Widget>[
                    const SizedBox(width: AppSizes.chipGap),
                    _ListChip(
                      key: ValueKey<String>('my-list-status-${status.name}'),
                      label: status.label,
                      selected: _status == status,
                      onTap: () => _selectStatus(status),
                    ),
                  ],
                  if (_type != null)
                    for (final CustomList list in typeLists) ...<Widget>[
                      const SizedBox(width: AppSizes.chipGap),
                      _ListChip(
                        key: ValueKey<String>('my-list-custom-${list.id}'),
                        label: list.name,
                        icon: Icons.list_alt_rounded,
                        selected: _customListId == list.id,
                        onTap: () => _selectCustomList(list.id),
                      ),
                    ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.x2),
            Expanded(
              child: entries.isEmpty
                  ? _emptyView(context, custom)
                  : GridView.builder(
                      key: const ValueKey<String>('my-list-grid'),
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageInset,
                        AppSpacing.x2,
                        AppSpacing.pageInset,
                        AppSizes.shellBottomInset,
                      ),
                      itemCount: entries.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: AppSizes.gridSpacing,
                        mainAxisSpacing: AppSizes.gridRowSpacing,
                        childAspectRatio: AppSizes.libraryGridAspect,
                      ),
                      itemBuilder: (BuildContext context, int index) {
                        final CatalogueEntry entry = entries[index];
                        final List<LibraryStatus> statuses =
                            settings.statusesFor(entry.id);
                        final String? statusLabel;
                        if (custom != null) {
                          statusLabel = custom.name;
                        } else if (statuses.isEmpty) {
                          statusLabel = null;
                        } else if (statuses.length == 1) {
                          statusLabel = statuses.first.label;
                        } else {
                          statusLabel =
                              '${statuses.first.label} +${statuses.length - 1}';
                        }
                        final double progress = settings.progressFor(entry.id);
                        return CataloguePoster(
                          key: ValueKey<String>('my-list-${entry.id}'),
                          entry: entry,
                          saved: true,
                          selected: _selected.contains(entry.id),
                          progress: progress > 0 ? progress : null,
                          statusLabel: statusLabel,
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
                      },
                    ),
            ),
          ],
        ),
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
          child: AppEmptyView(
            icon: Icons.bookmark_border_rounded,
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

class _TopPill extends StatelessWidget {
  const _TopPill({
    required this.isTab,
    required this.searching,
    required this.onBack,
    required this.onSearch,
    required this.onOptions,
  });

  final bool isTab;
  final bool searching;
  final VoidCallback? onBack;
  final VoidCallback onSearch;
  final VoidCallback onOptions;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageInset,
        AppSpacing.x2,
        AppSpacing.pageInset,
        AppSpacing.x2,
      ),
      child: Container(
        height: AppSizes.listTopPillHeight,
        padding: const EdgeInsets.only(left: AppSpacing.x2, right: 2),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: palette.divider),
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
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    AppColors.dockAvatarTop,
                    AppColors.dockAvatarBottom,
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.16),
                ),
              ),
              child: Icon(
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

class _ListChip extends StatelessWidget {
  const _ListChip({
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
    return Material(
      color: selected ? palette.accent : palette.surface2,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? palette.accent : palette.divider,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: onTap,
        child: Container(
          height: AppSizes.chipHeight,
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
                  color: selected ? palette.onAccent : palette.textSecondary,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.chipLabel.copyWith(
                  color: selected ? palette.onAccent : palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
