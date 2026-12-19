import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/content/content_filters.dart';
import '../../core/content/content_type.dart';
import '../../core/settings/app_settings.dart';
import '../../core/services/voice_search.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../detail/title_detail_screen.dart';
import '../home/models/home_models.dart';
import '../metadata/data/metadata_service.dart';

/// S05 - Search.
///
/// Scoped search looks only at the active content type. Universal search looks
/// across all four v1 types and groups the results, without changing the
/// app-wide content selection.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.initialUniversal = false});

  final bool initialUniversal;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  Timer? _debounce;
  String _query = '';
  bool _universal = false;
  bool _loading = false;
  bool _initialised = false;
  bool _kidsMode = false;
  bool _adultMode = false;
  bool _listening = false;
  late ContentType _type;
  List<CatalogueEntry> _results = const <CatalogueEntry>[];
  ContentFilters _filters = const ContentFilters();

  @override
  void initState() {
    super.initState();
    _universal = widget.initialUniversal;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final AppSettingsController settings = AppSettingsScope.of(context);
    final bool kidsMode = settings.profileKidsMode;
    final bool adultMode = settings.showsAdultContent;
    if (!_initialised) {
      _initialised = true;
      _type = settings.contentType;
      _kidsMode = kidsMode;
      _adultMode = adultMode;
      return;
    }
    if (_kidsMode != kidsMode || _adultMode != adultMode) {
      _kidsMode = kidsMode;
      _adultMode = adultMode;
      if (_query.trim().isNotEmpty) {
        _loading = true;
        _run(_query);
      }
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    setState(() => _query = value);
    _debounce?.cancel();
    if (value.trim().length < 2) {
      setState(() {
        _results = const <CatalogueEntry>[];
        _loading = false;
      });
      return;
    }
    setState(() => _loading = true);
    _debounce = Timer(AppDurations.searchDebounce, () => _run(value));
  }

  Future<void> _run(String value) async {
    final String query = value.trim();
    // CR-74: TMDB search is scoped to a real query; one character returns
    // nothing useful and would waste a request for every key press.
    if (query.length < 2) return;
    final bool moviesRemote = MetadataService.instance.moviesOnline;
    final bool searchMovies = _universal || _type == ContentType.movieTv;
    List<CatalogueEntry> results = MockCatalogue.search(
      query,
      type: _universal ? null : _type,
      kidsMode: _kidsMode,
      adultMode: _adultMode,
    );
    // When TMDB is configured it owns Movies & Series. Mixing SAMPLE movie
    // rows into live results would make the provider boundary invisible.
    if (moviesRemote && searchMovies) {
      results = results
          .where((CatalogueEntry entry) =>
              entry.contentType != ContentType.movieTv)
          .toList();
    }
    // CR-48/CR-74: scoped and universal search ask the metadata layer for
    // live results. Failure quietly keeps whatever local hits remain.
    if (MetadataService.instance.online) {
      final List<ContentType> types = _universal
          ? const <ContentType>[
              ContentType.anime,
              ContentType.manga,
              ContentType.novel,
              ContentType.movieTv,
            ]
          : <ContentType>[_type];
      final List<List<MediaTitle>> network = await Future.wait(
        <Future<List<MediaTitle>>>[
          for (final ContentType type in types)
            if (type != ContentType.movieTv || moviesRemote)
              MetadataService.instance.search(
                query,
                type: type,
                kidsMode: _kidsMode,
                adultMode: _adultMode,
              ),
        ],
      );
      final Set<String> seen = <String>{
        for (final CatalogueEntry entry in results) entry.id,
      };
      int next = 0;
      for (final ContentType type in types) {
        if (type == ContentType.movieTv && !moviesRemote) continue;
        final List<MediaTitle> page = network[next++];
        for (final MediaTitle title in page) {
          if (seen.add(title.id)) {
            results.add(CatalogueEntry(contentType: type, title: title));
          }
        }
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 90));
    if (!mounted || _query.trim() != query) return;
    setState(() {
      _results = List<CatalogueEntry>.unmodifiable(results);
      _loading = false;
    });
  }

  void _setUniversal(bool value) {
    if (_universal == value) return;
    setState(() {
      _universal = value;
      _filters = const ContentFilters();
      _loading = _query.trim().isNotEmpty;
    });
    if (_query.trim().isNotEmpty) _run(_query);
  }

  void _open(CatalogueEntry entry) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    if (_query.trim().isNotEmpty) settings.addRecentSearch(_query);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 's29'),
        builder: (_) => TitleDetailScreen(
          entry: entry,
          resumeProgress: settings.progressForTitle(entry.id),
        ),
      ),
    );
  }

  Future<void> _openFilters() async {
    if (_results.isEmpty) return;
    final ContentFilters? result = await showContentFilterSheet(
      context,
      initial: _filters,
      entries: _results,
      type: _universal ? null : _type,
      title: 'Filter results',
      presetKey: 'search:${_universal ? 'all' : _type.name}',
    );
    if (!mounted || result == null) return;
    setState(() => _filters = result);
  }

  Future<void> _voice() async {
    if (_listening) {
      await _stopVoice();
      return;
    }
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(
        duration: Duration(seconds: 30),
        content: Text('Listening… tap the mic again to stop'),
      ),
    );
    setState(() => _listening = true);
    final VoiceSearchResult result = await VoiceSearch.listen();
    if (!mounted) return;
    setState(() => _listening = false);
    messenger.hideCurrentSnackBar();
    if (result.hasText) {
      final String text = result.text!;
      _controller.text = text;
      _controller.selection = TextSelection.collapsed(offset: text.length);
      _onQueryChanged(text);
      _focus.unfocus();
      return;
    }
    final VoiceSearchError? error = result.error;
    if (error == VoiceSearchError.cancelled) return;
    messenger.showSnackBar(
      SnackBar(content: Text(_voiceMessage(error))),
    );
  }

  Future<void> _stopVoice() async {
    setState(() => _listening = false);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    await VoiceSearch.cancel();
  }

  String _voiceMessage(VoiceSearchError? error) {
    return switch (error) {
      VoiceSearchError.unavailable =>
        'Voice search is not available on this device',
      VoiceSearchError.permissionDenied =>
        'Allow microphone access to search by voice',
      VoiceSearchError.noSpeech => 'Nothing was heard. Tap the mic and speak.',
      VoiceSearchError.noMatch => 'That was not clear. Please try again.',
      VoiceSearchError.network =>
        'Voice search needs a network connection. Typed search still works.',
      VoiceSearchError.busy => 'Voice search is busy. Try again in a moment.',
      VoiceSearchError.audio => 'The microphone could not start.',
      _ => 'Voice search failed. Typed search still works.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final List<CatalogueEntry> filtered =
        applyContentFilters(_results, _filters, now: DateTime.now());
    return Scaffold(
      key: const ValueKey<String>('search-screen'),
      backgroundColor: palette.bg,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.x2,
                AppSpacing.x2,
                AppSpacing.pageInset,
                AppSpacing.x2,
              ),
              child: Row(
                children: <Widget>[
                  IconButton(
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  Expanded(
                    child: TextField(
                      key: const ValueKey<String>('search-field'),
                      controller: _controller,
                      focusNode: _focus,
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      onChanged: _onQueryChanged,
                      onSubmitted: _run,
                      decoration: InputDecoration(
                        hintText:
                            'Search ${_universal ? 'all types' : _type.label}',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            if (_query.isNotEmpty)
                              IconButton(
                                key: const ValueKey<String>('search-clear'),
                                tooltip: 'Clear',
                                onPressed: () {
                                  _controller.clear();
                                  _onQueryChanged('');
                                  _focus.requestFocus();
                                },
                                icon: const Icon(Icons.close_rounded),
                              ),
                            IconButton(
                              key: const ValueKey<String>('search-voice'),
                              tooltip: _listening
                                  ? 'Stop listening'
                                  : 'Voice search',
                              onPressed: _voice,
                              icon: Icon(
                                _listening
                                    ? Icons.stop_circle_outlined
                                    : Icons.mic_none_rounded,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey<String>('search-filter'),
                    tooltip: 'Filters',
                    onPressed: _results.isEmpty ? null : _openFilters,
                    icon: Badge(
                      isLabelVisible: _filters.activeCount > 0,
                      label: Text('${_filters.activeCount}'),
                      child: const Icon(Icons.tune_rounded),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageInset,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      _universal
                          ? 'Universal search · all four types'
                          : 'Scoped to ${_type.label}',
                      style: AppText.listSubtitle,
                    ),
                  ),
                  _ModeChip(
                    keyName: 'search-scoped',
                    label: 'This type',
                    selected: !_universal,
                    onTap: () => _setUniversal(false),
                  ),
                  const SizedBox(width: AppSpacing.x2),
                  _ModeChip(
                    keyName: 'search-universal',
                    label: 'All types',
                    selected: _universal,
                    onTap: () => _setUniversal(true),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.x3),
            if (_query.trim().isNotEmpty &&
                !_loading &&
                _results.isNotEmpty) ...<Widget>[
              ContentFilterBar(
                filters: _filters,
                count: filtered.length,
                onChanged: (ContentFilters next) =>
                    setState(() => _filters = next),
                onOpen: _openFilters,
              ),
              const SizedBox(height: AppSpacing.x1),
            ],
            Expanded(child: _body(settings, filtered)),
          ],
        ),
      ),
    );
  }

  Widget _body(
    AppSettingsController settings,
    List<CatalogueEntry> filtered,
  ) {
    if (_query.trim().isEmpty) {
      return _Idle(
        recents: settings.recentSearches,
        onClear: settings.clearRecentSearches,
        onPick: (String value) {
          _controller.text = value;
          _controller.selection = TextSelection.collapsed(
            offset: value.length,
          );
          _onQueryChanged(value);
        },
        onSuggestion: (String value) {
          _controller.text = value;
          _controller.selection = TextSelection.collapsed(
            offset: value.length,
          );
          _onQueryChanged(value);
        },
      );
    }
    if (_query.trim().length < 2) {
      return const AppEmptyView(
        icon: Icons.keyboard_rounded,
        title: 'Keep typing',
        message: 'Enter at least two characters to search. Live metadata '
            'searches only run on a real query.',
      );
    }
    if (_loading) return const ListSkeleton(rows: 4);
    if (_results.isEmpty) {
      return const AppEmptyView(
        icon: Icons.search_off_rounded,
        title: 'No results',
        message: 'Nothing matches this query. Try a title, a genre or switch '
            'to all four types.',
      );
    }
    if (filtered.isEmpty) {
      return AppEmptyView(
        icon: Icons.filter_alt_off_rounded,
        title: 'No results match these filters',
        message: 'Reset the filters to see all ${_results.length} '
            '${_results.length == 1 ? 'result' : 'results'}.',
        actionLabel: 'Reset filters',
        onAction: () => setState(() => _filters = const ContentFilters()),
      );
    }
    if (!_universal) {
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          0,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        itemCount: filtered.length,
        separatorBuilder: (BuildContext context, int index) =>
            const SizedBox(height: AppSpacing.x2),
        itemBuilder: (BuildContext context, int index) {
          return _ResultRow(entry: filtered[index], onTap: _open);
        },
      );
    }
    final List<Widget> groups = <Widget>[];
    for (final ContentType type in ContentType.values) {
      final List<CatalogueEntry> group = filtered
          .where((CatalogueEntry entry) => entry.contentType == type)
          .toList(growable: false);
      if (group.isEmpty) continue;
      groups.add(
        Padding(
          padding: const EdgeInsets.only(
            top: AppSpacing.x3,
            bottom: AppSpacing.x2,
          ),
          child: Row(
            children: <Widget>[
              Icon(type.icon, size: AppSizes.iconSmall),
              const SizedBox(width: AppSpacing.x2),
              Flexible(
                child: Text(
                  type.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title,
                ),
              ),
              const SizedBox(width: AppSpacing.x2),
              Text('${group.length}', style: AppText.caption),
            ],
          ),
        ),
      );
      for (final CatalogueEntry entry in group) {
        groups.add(
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.x2),
            child: _ResultRow(entry: entry, onTap: _open),
          ),
        );
      }
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageInset,
        0,
        AppSpacing.pageInset,
        AppSpacing.x8,
      ),
      children: groups,
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.keyName,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String keyName;
  final String label;
  final bool selected;
  final VoidCallback onTap;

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
        key: ValueKey<String>(keyName),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: onTap,
        child: Container(
          height: AppSizes.chipHeight,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.chipPaddingH,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppText.pill.copyWith(
              color: selected ? palette.onAccent : palette.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.entry, required this.onTap});

  final CatalogueEntry entry;
  final ValueChanged<CatalogueEntry> onTap;

  @override
  Widget build(BuildContext context) {
    return LibraryRow(
      key: ValueKey<String>('search-result-${entry.id}'),
      entry: entry,
      subtitle:
          '${entry.contentType.label} · ${entry.title.year} · ${entry.title.type}',
      trailing: MetaPill(label: entry.title.ratingLabel),
      onTap: () => onTap(entry),
    );
  }
}

class _Idle extends StatelessWidget {
  const _Idle({
    required this.recents,
    required this.onClear,
    required this.onPick,
    required this.onSuggestion,
  });

  final List<String> recents;
  final VoidCallback onClear;
  final ValueChanged<String> onPick;
  final ValueChanged<String> onSuggestion;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    final bool kidsMode = settings?.profileKidsMode ?? false;
    final bool adultMode = settings?.showsAdultContent ?? false;
    final List<String> suggestions = MockCatalogue.genresFor(
      kidsMode: kidsMode,
      adultMode: adultMode,
    ).take(8).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageInset,
        0,
        AppSpacing.pageInset,
        AppSpacing.x8,
      ),
      children: <Widget>[
        if (recents.isNotEmpty) ...<Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text('Recent searches', style: AppText.title)),
              TextButton(
                key: const ValueKey<String>('search-clear-recents'),
                onPressed: onClear,
                child: const Text('Clear'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x2),
          Wrap(
            spacing: AppSpacing.x2,
            runSpacing: AppSpacing.x2,
            children: <Widget>[
              for (final String value in recents)
                ActionChip(
                  key: ValueKey<String>('search-recent-$value'),
                  avatar: const Icon(Icons.history_rounded, size: 16),
                  label: Text(value),
                  onPressed: () => onPick(value),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.x5),
        ],
        Text('Browse by genre', style: AppText.title),
        const SizedBox(height: AppSpacing.x2),
        Wrap(
          spacing: AppSpacing.x2,
          runSpacing: AppSpacing.x2,
          children: <Widget>[
            for (final String genre in suggestions)
              ActionChip(
                key: ValueKey<String>('search-genre-$genre'),
                label: Text(genre),
                onPressed: () => onSuggestion(genre),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.x6),
        Text(
          'Search history stays on this device and can be cleared here. '
          'Universal search never changes the active section.',
          style: AppText.caption.copyWith(color: palette.textTertiary),
        ),
      ],
    );
  }
}
