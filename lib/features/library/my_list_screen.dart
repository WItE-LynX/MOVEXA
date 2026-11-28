import 'package:flutter/material.dart';

import '../../core/content/content_type.dart';
import '../../core/library/library_models.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../catalogue/data/mock_library.dart';
import '../detail/title_detail_screen.dart';
import 'recycle_bin_screen.dart';

/// S06 - My List.
///
/// The All tab shows every saved item. The per-type tabs are separate views,
/// and the inline search filters the currently visible list without merging
/// lists. Deleting an item moves it to the local Recycle Bin.
class MyListScreen extends StatefulWidget {
  const MyListScreen({super.key, this.isTab = false});

  final bool isTab;

  @override
  State<MyListScreen> createState() => _MyListScreenState();
}

class _MyListScreenState extends State<MyListScreen> {
  ContentType? _filter;
  ContentType? _lastType;
  bool _initialised = false;
  bool _searching = false;
  bool _editMode = false;
  String _query = '';
  final Set<String> _selected = <String>{};
  final TextEditingController _searchController = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final AppSettingsController settings = AppSettingsScope.of(context);
    MockLibrary.ensureSeeded(settings);
    if (!_initialised) {
      _initialised = true;
      _lastType = settings.contentType;
      _filter = settings.contentType;
    } else if (_lastType != settings.contentType) {
      _lastType = settings.contentType;
      if (!_searching) _filter = settings.contentType;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<CatalogueEntry> _visibleEntries(AppSettingsController settings) {
    final List<CatalogueEntry> entries = <CatalogueEntry>[];
    for (final LibraryEntry saved in settings.libraryEntries) {
      if (_filter != null && saved.contentType != _filter) continue;
      final CatalogueEntry? entry = MockCatalogue.entryFor(saved.titleId);
      if (entry == null) continue;
      if (_query.trim().isNotEmpty) {
        final String needle = _query.trim().toLowerCase();
        if (!entry.title.title.toLowerCase().contains(needle)) continue;
      }
      entries.add(entry);
    }
    return entries;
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

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final List<CatalogueEntry> entries = _visibleEntries(settings);
    final Set<String> savedIds = settings.libraryEntries
        .map((LibraryEntry entry) => entry.titleId)
        .toSet();

    return Scaffold(
      key: const ValueKey<String>('my-list-screen'),
      backgroundColor: palette.bg,
      appBar: AppBar(
        title: const Text('My List'),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('my-list-search'),
            tooltip: 'Search saved items',
            onPressed: () {
              setState(() {
                _searching = !_searching;
                if (!_searching) {
                  _query = '';
                  _searchController.clear();
                }
              });
            },
            icon: Icon(
              _searching ? Icons.search_off_rounded : Icons.search_rounded,
            ),
          ),
          IconButton(
            key: const ValueKey<String>('my-list-edit'),
            tooltip: _editMode ? 'Done' : 'Edit',
            onPressed: entries.isEmpty
                ? null
                : () {
                    setState(() {
                      _editMode = !_editMode;
                      if (!_editMode) _selected.clear();
                    });
                  },
            icon: Icon(
              _editMode ? Icons.check_rounded : Icons.checklist_rounded,
            ),
          ),
          IconButton(
            key: const ValueKey<String>('my-list-recycle'),
            tooltip: 'Recycle Bin',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RecycleBinScreen(),
                ),
              );
            },
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          if (_searching)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageInset,
                AppSpacing.x2,
                AppSpacing.pageInset,
                AppSpacing.x2,
              ),
              child: TextField(
                key: const ValueKey<String>('my-list-search-field'),
                controller: _searchController,
                autofocus: true,
                onChanged: (String value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'Search saved items',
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
            selected: _filter,
            includeAll: true,
            onSelected: (ContentType? type) {
              setState(() {
                _filter = type;
                _selected.clear();
              });
            },
          ),
          if (settings.incognito)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageInset,
                AppSpacing.x3,
                AppSpacing.pageInset,
                0,
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.visibility_off_outlined,
                    size: AppSizes.iconSmall,
                    color: palette.warning,
                  ),
                  const SizedBox(width: AppSpacing.x2),
                  Expanded(
                    child: Text(
                      'Incognito is on. New playback and reading will not be '
                      'recorded in History.',
                      style: AppText.caption.copyWith(color: palette.warning),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: entries.isEmpty
                ? AppEmptyView(
                    icon: Icons.bookmark_border_rounded,
                    title: _query.isEmpty
                        ? 'Nothing in this list yet'
                        : 'No saved item matches',
                    message: _query.isEmpty
                        ? 'Save a title from its detail page. The All tab shows '
                            'every saved item; the type tabs keep the lists '
                            'separate.'
                        : 'Try a different title or clear the saved-item search.',
                    actionLabel: _query.isEmpty ? null : 'Clear search',
                    onAction: _query.isEmpty
                        ? null
                        : () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                  )
                : GridView.builder(
                    key: const ValueKey<String>('my-list-grid'),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageInset,
                      AppSpacing.x4,
                      AppSpacing.pageInset,
                      AppSizes.shellBottomInset,
                    ),
                    itemCount: entries.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: AppSizes.gridSpacing,
                      mainAxisSpacing: AppSizes.gridRowSpacing,
                      childAspectRatio: 0.47,
                    ),
                    itemBuilder: (BuildContext context, int index) {
                      final CatalogueEntry entry = entries[index];
                      final LibraryStatus? status =
                          settings.statusFor(entry.id);
                      return Stack(
                        children: <Widget>[
                          CataloguePoster(
                            key: ValueKey<String>('my-list-${entry.id}'),
                            entry: entry,
                            saved: savedIds.contains(entry.id),
                            selected: _selected.contains(entry.id),
                            onTap: () {
                              if (_editMode) {
                                _toggleSelected(entry.id);
                                return;
                              }
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      TitleDetailScreen(entry: entry),
                                ),
                              );
                            },
                            onLongPress: () {
                              setState(() {
                                _editMode = true;
                                _toggleSelected(entry.id);
                              });
                            },
                          ),
                          if (status != null && !_editMode)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: IgnorePointer(
                                child: MetaPill(
                                  label: status.label,
                                  color: palette.accent,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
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
}
