import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/content/content_type.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../downloads/download_link_picker.dart';
import '../downloads/download_service.dart';
import '../player/playback_source.dart';
import '../sources/extension_host.dart';
import '../sources/source_host.dart';
import '../sources/source_auto_resolve.dart';
import '../sources/source_capabilities.dart';
import '../sources/source_models.dart';
import '../sources/source_playback.dart';
import '../sources/source_picker_sheet.dart';
import '../sources/stream_quality_probe.dart';

/// Download options picked in the detail-page sheet.
class DownloadChoice {
  const DownloadChoice({
    required this.mode,
    required this.quality,
    required this.audio,
    required this.language,
    required this.subtitles,
    required this.episodes,
    this.links = const <String, DownloadLinkChoice>{},
  });

  final String mode;
  final String quality;
  final String audio;
  final String? language;
  final bool subtitles;
  final List<ExtensionEpisode> episodes;

  /// Links already chosen while the sheet probed sizes, keyed by episode data.
  /// Downloads reuse them so the real size shown and the file fetched agree
  /// even when a source returns mirrors in a different order per call.
  final Map<String, DownloadLinkChoice> links;
}

/// Opens the batch/single download sheet for the matched source.
Future<void> showTitleDownloadSheet(
  BuildContext context, {
  required String title,
  required SourceAutoResolveController controller,
  int? initialEpisode,
  int? initialSeason,
  ContentType contentType = ContentType.movieTv,
  String? posterUrl,
  String? titleId,
  List<String> languages = const <String>[],
  Future<List<ExtensionLink>> Function(String provider, String data)?
      linkLoader,
  Future<int?> Function(DownloadLinkChoice choice)? sizeLoader,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppPalette.of(context).surface,
    shape: const RoundedRectangleBorder(
      borderRadius:
          BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
    ),
    builder: (BuildContext context) => _DownloadSheet(
      title: title,
      controller: controller,
      initialEpisode: initialEpisode,
      initialSeason: initialSeason,
      contentType: contentType,
      posterUrl: posterUrl,
      titleId: titleId,
      languages: languages,
      linkLoader: linkLoader,
      sizeLoader: sizeLoader,
    ),
  );
}

class _DownloadSheet extends StatefulWidget {
  const _DownloadSheet({
    required this.title,
    required this.controller,
    required this.contentType,
    this.initialEpisode,
    this.initialSeason,
    this.posterUrl,
    this.titleId,
    this.languages = const <String>[],
    this.linkLoader,
    this.sizeLoader,
  });

  final String title;
  final SourceAutoResolveController controller;
  final ContentType contentType;
  final int? initialEpisode;
  final int? initialSeason;
  final String? posterUrl;
  final String? titleId;
  final List<String> languages;

  /// Test seams: the default resolves links through the installed source and
  /// probes the real stream size over HTTP.
  final Future<List<ExtensionLink>> Function(String provider, String data)?
      linkLoader;
  final Future<int?> Function(DownloadLinkChoice choice)? sizeLoader;

  @override
  State<_DownloadSheet> createState() => _DownloadSheetState();
}

class _DownloadSheetState extends State<_DownloadSheet> {
  static const List<String> _qualities = <String>[
    'auto',
    '1080p',
    '720p',
    '480p',
    '360p',
  ];

  String _mode = 'batch';
  String _quality = 'auto';
  String _audio = 'all';
  String? _language;
  bool _subtitles = true;
  final Set<int> _selected = <int>{};
  bool _seedSelection = false;
  bool _languageSeeded = false;

  SourceAutoMatch? get _match => widget.controller.state.match;

  List<ExtensionEpisode> get _episodes {
    final ExtensionMedia? media = _match?.media;
    return media?.episodes ?? const <ExtensionEpisode>[];
  }

  List<ExtensionEpisode> get _visibleEpisodes {
    final List<ExtensionEpisode> all = _episodes;
    return <ExtensionEpisode>[
      for (int index = 0; index < all.length; index++)
        if (_matchesFilters(all[index])) all[index],
    ];
  }

  Set<int> get _visibleIndices => <int>{
        for (int index = 0; index < _episodes.length; index++)
          if (_matchesFilters(_episodes[index])) index,
      };

  /// Real byte size per episode, filled in by [_probeSizes]. `containsKey`
  /// means "already probed"; a null value means the source exposed no size.
  final Map<String, int?> _sizes = <String, int?>{};
  final Set<String> _sizePending = <String>{};

  /// The exact link that produced each size. Starting the download from this
  /// link keeps the sheet total and the saved file in agreement.
  final Map<String, DownloadLinkChoice> _choices =
      <String, DownloadLinkChoice>{};

  /// Caption tracks returned alongside each episode's links during the size
  /// probe. They are attached to the download task so the offline copy keeps
  /// the provider's subtitles without another resolve.
  final Map<String, List<PlaybackSubtitle>> _captions =
      <String, List<PlaybackSubtitle>>{};
  int _probeGeneration = 0;

  String get _provider {
    final SourceAutoMatch? match = _match;
    if (match == null) return '';
    final ExtensionMedia? media = match.media;
    return (media?.apiName.isNotEmpty ?? false)
        ? media!.apiName
        : match.provider;
  }

  String _sizeKey(ExtensionEpisode episode) =>
      '$_provider|${episode.data}|$_quality|${_language ?? _audio}';

  String _formatBytes(int bytes) {
    return DownloadTask.bytes(bytes)
        .replaceFirst(RegExp(r'\.0 MB$'), ' MB')
        .replaceFirst(RegExp(r'\.00 GB$'), ' GB');
  }

  /// Sum of the selected episodes' real sizes. While any of them is still
  /// being probed the total stays "Calculating…" instead of showing a partial
  /// number that looks final.
  String get _selectionSizeLabel {
    if (_selected.isEmpty) return '—';
    int sum = 0;
    int pending = 0;
    int unknown = 0;
    for (final int index in _selected) {
      if (index < 0 || index >= _episodes.length) continue;
      final String key = _sizeKey(_episodes[index]);
      if (_sizePending.contains(key)) {
        pending++;
        continue;
      }
      if (!_sizes.containsKey(key)) {
        unknown++;
        continue;
      }
      final int? bytes = _sizes[key];
      if (bytes == null || bytes <= 0) {
        unknown++;
      } else {
        sum += bytes;
      }
    }
    if (pending > 0) return 'Calculating…';
    if (sum <= 0) return '—';
    final String known = _formatBytes(sum);
    return unknown > 0 ? '$known + $unknown unknown' : known;
  }

  String _episodeSizeLabel(ExtensionEpisode episode) {
    final String key = _sizeKey(episode);
    if (_sizePending.contains(key)) return 'Calculating…';
    final int? bytes = _sizes[key];
    return bytes != null && bytes > 0 ? _formatBytes(bytes) : '—';
  }

  /// Resolves every visible episode's real size in the background, four at a
  /// time. Changing quality/audio restarts the pass and stale workers stop via
  /// the generation guard.
  void _probeSizes() {
    if (!mounted) return;
    final SourceAutoMatch? match = _match;
    if (match == null) return;
    final int generation = ++_probeGeneration;
    _sizePending.clear();
    // Selected rows resolve first so the total becomes exact quickly; the
    // rest of the visible list follows in the same pass.
    final List<ExtensionEpisode> queue = <ExtensionEpisode>[];
    final Set<String> queued = <String>{};
    for (final int index in _selected.toList()..sort()) {
      if (index < 0 || index >= _episodes.length) continue;
      final ExtensionEpisode episode = _episodes[index];
      if (!_matchesFilters(episode)) continue;
      final String key = _sizeKey(episode);
      if (_sizes.containsKey(key) || !queued.add(key)) continue;
      queue.add(episode);
    }
    for (final ExtensionEpisode episode in _visibleEpisodes) {
      final String key = _sizeKey(episode);
      if (_sizes.containsKey(key) || !queued.add(key)) continue;
      queue.add(episode);
    }
    if (queue.isEmpty) return;
    for (final ExtensionEpisode episode in queue) {
      _sizePending.add(_sizeKey(episode));
    }
    setState(() {});
    final String provider = _provider;
    final String quality = _quality;
    final String? language = _language;
    final String audio = _language ?? _audio;
    int next = 0;
    Future<void> worker() async {
      while (true) {
        if (!mounted || generation != _probeGeneration) return;
        final int index = next++;
        if (index >= queue.length) return;
        final ExtensionEpisode episode = queue[index];
        final String key = _sizeKey(episode);
        int? bytes;
        DownloadLinkChoice? picked;
        List<PlaybackSubtitle> captions = const <PlaybackSubtitle>[];
        try {
          final List<ExtensionLink> links;
          if (widget.linkLoader != null) {
            links = await widget.linkLoader!(provider, episode.data);
          } else {
            ExtensionLinks resolved = await SourceHost.links(
              provider: provider,
              data: episode.data,
              fast: true,
            );
            // A first fast answer can arrive before the provider has listed
            // its higher-quality mirrors. Wait briefly for the session to
            // settle so the size and the chosen link match the best one the
            // source has, not whichever mirror happened to answer first.
            for (int poll = 0; poll < 5 && !resolved.done; poll++) {
              await Future<void>.delayed(
                const Duration(milliseconds: 400),
              );
              if (!mounted || generation != _probeGeneration) return;
              resolved = await SourceHost.pollLinks(
                provider: provider,
                data: episode.data,
              );
            }
            // The provider's labels can lie (MovieBox reuses one "highest"
            // quality for every mirror). Probe the manifest so the size, the
            // chosen link and the quality chip all describe the same stream.
            links = await StreamQualityProbe.relabel(resolved.links);
            captions = playbackSubtitlesFromLinks(resolved.subtitles);
          }
          final List<ExtensionLink> playable = <ExtensionLink>[
            for (final ExtensionLink link in links)
              if (link.isPlayable) link,
          ];
          picked = pickDownloadLink(
            playable,
            quality: quality,
            audio: audio,
          );
          if (picked != null) {
            final ExtensionLink link = picked.link;
            final Map<String, String> headers = <String, String>{
              ...link.headers,
              if (link.referer != null && link.referer!.isNotEmpty)
                'Referer': link.referer!,
            };
            bytes = widget.sizeLoader != null
                ? await widget.sizeLoader!(picked)
                : await DownloadService.instance.probeDownloadSize(
                    url: link.url,
                    provider: provider,
                    quality:
                        link.quality ?? (quality == 'auto' ? null : quality),
                    language: language,
                    headers: headers,
                    isHls: picked.isHls,
                    isDash: picked.isDash,
                  );
          }
        } catch (_) {
          bytes = null;
        }
        if (!mounted || generation != _probeGeneration) return;
        setState(() {
          _sizes[key] = bytes;
          if (captions.isNotEmpty) _captions[key] = captions;
          if (picked != null) {
            _choices[key] = picked;
          } else {
            _choices.remove(key);
          }
          _sizePending.remove(key);
        });
      }
    }

    for (int index = 0; index < 4; index++) {
      unawaited(worker());
    }
  }

  bool _matchesFilters(ExtensionEpisode episode) {
    if (_audio != 'all') {
      final String dub = (episode.dub ?? '').toLowerCase();
      final bool isDub = dub.contains('dub');
      if (_audio == 'dub' && !isDub) return false;
      if (_audio == 'sub' && isDub) return false;
    }
    final String? language = _language;
    if (language != null) {
      final String dub = (episode.dub ?? '').trim();
      if (dub.isNotEmpty) {
        // One source can label the same track `Hindi` and another `Hindi Dub`.
        // Match the language words instead of the raw label so choosing Hindi
        // keeps every Hindi variant.
        final Set<String> wanted = <String>{
          language.trim().toLowerCase(),
          ...audioLanguagesFromText(language),
        };
        final Set<String> labels = <String>{
          dub.toLowerCase(),
          ...audioLanguagesFromText(dub),
        };
        if (labels.intersection(wanted).isEmpty) return false;
      }
    }
    return true;
  }

  /// Languages this title is really known to carry: episode dub labels, the
  /// metadata title languages and what installed sources returned for it.
  List<String> get _languageChoices {
    final Set<String> values = <String>{
      for (final ExtensionEpisode episode in _episodes)
        if ((episode.dub ?? '').trim().isNotEmpty) episode.dub!.trim(),
      ...widget.languages,
    };
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    final String? titleId = widget.titleId;
    if (settings != null && titleId != null && titleId.isNotEmpty) {
      final SourceCapabilityStore store = SourceCapabilityStore(settings);
      values
        ..addAll(store.audioForTitle(titleId))
        ..addAll(store.audioForTitle(widget.title));
    }
    final Map<String, String> unique = <String, String>{};
    for (final String value in values) {
      final String trimmed = value.trim();
      if (trimmed.isEmpty) continue;
      unique.putIfAbsent(trimmed.toLowerCase(), () => trimmed);
    }
    final List<String> list = unique.values.toList()
      ..sort(
        (String a, String b) => _displayLanguage(a)
            .toLowerCase()
            .compareTo(_displayLanguage(b).toLowerCase()),
      );
    return list;
  }

  static String _displayLanguage(String value) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) return trimmed;
    return trimmed[0].toUpperCase() + trimmed.substring(1);
  }

  void _maybeSeedLanguage() {
    if (_languageSeeded || _language != null) return;
    final List<String> options = _languageChoices;
    if (options.isEmpty) return;
    _languageSeeded = true;
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    final String titleId = widget.titleId?.trim() ?? '';
    // A language picked in the detail drawer is the strongest signal; fall back
    // to the app-wide content language. `Original` means no audio filter at
    // all, so it must not be replaced by the content-language dub.
    final String pinned = titleId.isEmpty
        ? ''
        : (settings?.getPref<String>('detail.audio.$titleId', '') ?? '').trim();
    if (pinned.toLowerCase() == 'original') return;
    final String chosen =
        pinned.isNotEmpty ? pinned : (settings?.contentLanguage.trim() ?? '');
    if (chosen.isEmpty) return;
    final Set<String> chosenWords = <String>{
      chosen.toLowerCase(),
      ...audioLanguagesFromText(chosen),
    };
    for (final String option in options) {
      final Set<String> optionWords = <String>{
        option.toLowerCase(),
        ...audioLanguagesFromText(option),
      };
      if (optionWords.intersection(chosenWords).isNotEmpty) {
        _language = option;
        return;
      }
    }
  }

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onResolved);
    // The detail page usually resolves before the sheet opens. The first
    // dependency pass seeds the list from that existing match instead of
    // waiting for the next notification.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_match == null && !widget.controller.state.isSearching) {
        unawaited(widget.controller.run());
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeSeedLanguage();
    _seedMatchSelection();
  }

  @override
  void dispose() {
    _probeGeneration++;
    widget.controller.removeListener(_onResolved);
    super.dispose();
  }

  void _onResolved() {
    if (!mounted) return;
    setState(() {
      _maybeSeedLanguage();
      _seedMatchSelection();
    });
  }

  void _seedMatchSelection() {
    if (_seedSelection || _episodes.isEmpty) return;
    _seedSelection = true;
    final int? target = widget.initialEpisode;
    final int? season = widget.initialSeason;
    int index = -1;
    if (target != null) {
      // Sources that expose specials first need the season too; otherwise
      // "Episode 1" would preselect a Season 0 special. Sources without
      // seasons fall back to the episode number alone.
      if (season != null) {
        index = _episodes.indexWhere(
          (ExtensionEpisode episode) =>
              episode.season == season && episode.episode == target,
        );
        if (index < 0) {
          // Some sources only tag specials with a season (0) and leave the
          // regular episodes season-less. Prefer one of those over the
          // special that happens to share the episode number.
          index = _episodes.indexWhere(
            (ExtensionEpisode episode) =>
                episode.season == null && episode.episode == target,
          );
        }
      }
      if (index < 0) {
        final int regular = _episodes.indexWhere(
          (ExtensionEpisode episode) =>
              episode.episode == target && episode.season != 0,
        );
        index = regular >= 0
            ? regular
            : _episodes.indexWhere(
                (ExtensionEpisode episode) => episode.episode == target,
              );
      }
    }
    if (index >= 0) {
      _selected.add(index);
    } else if (target == null) {
      _selected.addAll(<int>{
        for (int index = 0; index < _episodes.length; index++)
          if (_matchesFilters(_episodes[index])) index,
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _probeSizes();
    });
  }

  Future<void> _changeSource() async {
    final List<SourceEntry> sources =
        widget.controller.resolver.candidates(widget.controller.request.kind);
    final SourcePickerResult? result = await showSourcePickerSheet(
      context,
      sources: sources,
      pinnedSourceId: widget.controller.pinnedSourceId,
      title: 'Download source',
      library: widget.controller.resolver.library,
    );
    if (!mounted || result == null) return;
    setState(() {
      _selected.clear();
      _seedSelection = false;
    });
    await widget.controller.selectSource(result.sourceId);
  }

  void _toggle(int index) {
    setState(() {
      if (_mode == 'single') {
        _selected
          ..clear()
          ..add(index);
        return;
      }
      if (!_selected.remove(index)) _selected.add(index);
    });
  }

  void _selectAll() {
    setState(() {
      _selected
        ..clear()
        ..addAll(_visibleIndices);
    });
  }

  void _clear() => setState(_selected.clear);

  void _setMode(String mode) {
    setState(() {
      _mode = mode;
      if (mode == 'batch') {
        _selected.addAll(_visibleIndices);
      } else if (_selected.length > 1) {
        final int first = _selected.first;
        _selected
          ..clear()
          ..add(first);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.86,
        child: AnimatedBuilder(
          animation: widget.controller,
          builder: (BuildContext context, Widget? child) {
            final SourceAutoResolveState state = widget.controller.state;
            final bool searching = state.isSearching;
            final List<ExtensionEpisode> visible = _visibleEpisodes;
            final int selectedCount = _selected.length;
            final String sizeEstimate = _selectionSizeLabel;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.x4,
                    AppSpacing.x3,
                    AppSpacing.x4,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text('Download', style: AppText.title),
                          ),
                          IconButton(
                            tooltip: 'Close',
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                          color: palette.textTertiary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.x3),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: _SheetPill(
                              key: const ValueKey<String>('download-source'),
                              icon: Icons.dns_rounded,
                              label: _match?.result.name ??
                                  (searching
                                      ? 'Finding source…'
                                      : 'Auto Resolve'),
                              onTap: _changeSource,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.x2),
                          _SheetPill(
                            key: const ValueKey<String>('download-resolve'),
                            icon: Icons.refresh_rounded,
                            label: searching ? 'Searching' : 'Resolve',
                            onTap: searching
                                ? widget.controller.cancel
                                : () => unawaited(widget.controller.run()),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.x3),
                    ],
                  ),
                ),
                if (searching)
                  const LinearProgressIndicator(minHeight: 2)
                else if (_match == null)
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.x6),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.cloud_off_outlined,
                              size: AppSizes.statusIcon,
                              color: palette.textTertiary,
                            ),
                            const SizedBox(height: AppSpacing.x3),
                            Text(
                              'No source matched yet',
                              style: AppText.headline,
                            ),
                            const SizedBox(height: AppSpacing.x1),
                            Text(
                              'Play or tap Resolve to find this title on your '
                              'installed sources, then downloads unlock here.',
                              textAlign: TextAlign.center,
                              style: AppText.listSubtitle,
                            ),
                            const SizedBox(height: AppSpacing.x4),
                            FilledButton.icon(
                              onPressed: () =>
                                  unawaited(widget.controller.run()),
                              icon: const Icon(Icons.search_rounded),
                              label: const Text('Find source'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else ...<Widget>[
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.x4,
                        0,
                        AppSpacing.x4,
                        AppSpacing.x4,
                      ),
                      children: <Widget>[
                        Text('Mode', style: AppText.overline),
                        const SizedBox(height: AppSpacing.x1),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: _ModeChip(
                                key: const ValueKey<String>(
                                  'download-mode-batch',
                                ),
                                label: 'Batch',
                                selected: _mode == 'batch',
                                onTap: () => _setMode('batch'),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.x2),
                            Expanded(
                              child: _ModeChip(
                                key: const ValueKey<String>(
                                  'download-mode-single',
                                ),
                                label: 'One by one',
                                selected: _mode == 'single',
                                onTap: () => _setMode('single'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.x3),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: _DropdownPill<String>(
                                label: 'Quality',
                                value: _quality,
                                items: <String>[
                                  for (final String quality in _qualities)
                                    quality,
                                ],
                                display: _quality == 'auto'
                                    ? 'Auto · best'
                                    : _quality,
                                onChanged: (String? value) {
                                  setState(
                                    () => _quality = value ?? 'auto',
                                  );
                                  _probeSizes();
                                },
                              ),
                            ),
                            const SizedBox(width: AppSpacing.x2),
                            Expanded(
                              child: _DropdownPill<String>(
                                label: 'Audio',
                                value: _audio,
                                display: switch (_audio) {
                                  'sub' => 'Sub',
                                  'dub' => 'Dub',
                                  _ => 'All audio',
                                },
                                items: const <String>['all', 'sub', 'dub'],
                                onChanged: (String? value) {
                                  setState(() {
                                    _audio = value ?? 'all';
                                    _selected.removeWhere(
                                      (int index) =>
                                          !_visibleIndices.contains(index),
                                    );
                                  });
                                  _probeSizes();
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.x2),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: _DropdownPill<String>(
                                label: 'Language',
                                value: _language ?? 'any',
                                display: _language == null
                                    ? 'Any language'
                                    : _displayLanguage(_language!),
                                items: <String>[
                                  'any',
                                  ..._languageChoices,
                                ],
                                itemLabel: (String value) => value == 'any'
                                    ? 'Any language'
                                    : _displayLanguage(value),
                                onChanged: (String? value) {
                                  setState(() {
                                    _language = value == null || value == 'any'
                                        ? null
                                        : value;
                                    _selected.removeWhere(
                                      (int index) =>
                                          !_visibleIndices.contains(index),
                                    );
                                  });
                                  _probeSizes();
                                },
                              ),
                            ),
                            const SizedBox(width: AppSpacing.x2),
                            Expanded(
                              child: _TogglePill(
                                key: const ValueKey<String>(
                                  'download-subtitles',
                                ),
                                label: 'Subtitles',
                                value: _subtitles,
                                onChanged: (bool value) =>
                                    setState(() => _subtitles = value),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.x3),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                _mode == 'batch'
                                    ? '$selectedCount of ${_episodes.length} '
                                        'episodes · $sizeEstimate'
                                    : 'Pick one episode · $sizeEstimate',
                                style: AppText.overline,
                              ),
                            ),
                            TextButton(
                              key: const ValueKey<String>('download-all'),
                              onPressed: visible.isEmpty ? null : _selectAll,
                              child: const Text('Select all'),
                            ),
                            TextButton(
                              key: const ValueKey<String>('download-clear'),
                              onPressed: _selected.isEmpty ? null : _clear,
                              child: const Text('Clear'),
                            ),
                          ],
                        ),
                        if (visible.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.x3),
                            child: Text(
                              'No episode matches these filters.',
                              style: AppText.caption.copyWith(
                                color: palette.textTertiary,
                              ),
                            ),
                          )
                        else
                          for (int index = 0; index < _episodes.length; index++)
                            if (_matchesFilters(_episodes[index]))
                              _EpisodeChoice(
                                key: ValueKey<String>(
                                  'download-episode-$index',
                                ),
                                episode: _episodes[index],
                                selected: _selected.contains(index),
                                sizeLabel: _episodeSizeLabel(_episodes[index]),
                                onTap: () => _toggle(index),
                              ),
                        const SizedBox(height: AppSpacing.x4),
                        Text(
                          'Downloads resolve through the matched source and '
                          'stay on this device.',
                          style: AppText.caption.copyWith(
                            color: palette.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.x4,
                      0,
                      AppSpacing.x4,
                      AppSpacing.x3,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton.icon(
                        key: const ValueKey<String>('download-start'),
                        onPressed:
                            selectedCount == 0 ? null : () => _start(context),
                        icon: const Icon(Icons.download_rounded),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            selectedCount == 0
                                ? 'Select episodes'
                                : 'Download $selectedCount '
                                    'episode${selectedCount == 1 ? '' : 's'} '
                                    '· $sizeEstimate',
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppRadius.button),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  void _start(BuildContext context) {
    final SourceAutoMatch? match = _match;
    if (match == null || _selected.isEmpty) return;
    final List<ExtensionEpisode> chosen = <ExtensionEpisode>[
      for (final int index in _selected.toList()..sort())
        if (index >= 0 && index < _episodes.length) _episodes[index],
    ];
    final Map<String, DownloadLinkChoice> links =
        <String, DownloadLinkChoice>{};
    for (final int index in _selected.toList()..sort()) {
      if (index < 0 || index >= _episodes.length) continue;
      final ExtensionEpisode episode = _episodes[index];
      final DownloadLinkChoice? picked = _choices[_sizeKey(episode)];
      if (picked != null) links[episode.data] = picked;
    }
    final DownloadChoice choice = DownloadChoice(
      mode: _mode,
      quality: _quality,
      audio: _audio,
      language: _language,
      subtitles: _subtitles,
      episodes: chosen,
      links: links,
    );
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    unawaited(_runDownloads(match, choice, messenger));
  }

  Future<void> _runDownloads(
    SourceAutoMatch match,
    DownloadChoice choice,
    ScaffoldMessengerState messenger,
  ) async {
    final ExtensionMedia? media = match.media;
    final String provider =
        (media?.apiName.isNotEmpty ?? false) ? media!.apiName : match.provider;
    int started = 0;
    // The sheet closes before the source resolves this batch. Promote the
    // foreground service now, while the activity is still visible; otherwise
    // Android 12+ rejects the start if the viewer backgrounds the app while
    // links are still resolving.
    DownloadService.instance.beginBackgroundHold();
    try {
      for (final ExtensionEpisode episode in choice.episodes) {
        final String sizeKey = _sizeKey(episode);
        DownloadLinkChoice? picked = choice.links[episode.data];
        List<PlaybackSubtitle> captions =
            _captions[sizeKey] ?? const <PlaybackSubtitle>[];
        if (picked == null) {
          final ExtensionLinks links = await SourceHost.links(
            provider: provider,
            data: episode.data,
            fast: true,
          );
          captions = playbackSubtitlesFromLinks(links.subtitles);
          final List<ExtensionLink> honest =
              await StreamQualityProbe.relabel(links.links);
          final List<ExtensionLink> playable = <ExtensionLink>[
            for (final ExtensionLink link in honest)
              if (link.isPlayable) link,
          ];
          if (playable.isEmpty) continue;
          picked = pickDownloadLink(
            playable,
            quality: choice.quality,
            audio: choice.language ?? choice.audio,
          );
        }
        if (picked == null) continue;
        final ExtensionLink link = picked.link;
        final int episodeIndex = _episodes.indexOf(episode);
        final int? episodeNumber = episode.episode ??
            (episodeIndex >= 0 ? episodeIndex + 1 : null);
        await DownloadService.instance.start(
          url: link.url,
          name: '${widget.title} · ${episode.name}',
          provider: provider,
          quality: link.quality ??
              (choice.quality == 'auto' ? null : choice.quality),
          isHls: picked.isHls,
          isDash: picked.isDash,
          contentType: widget.contentType,
          titleName: widget.title,
          episodeLabel: episode.name,
          posterUrl: widget.posterUrl,
          episodePosterUrl: episode.posterUrl,
          language: choice.language ??
              ((episode.dub ?? '').trim().isEmpty ? null : episode.dub!.trim()),
          subtitles: choice.subtitles ? captions : const <PlaybackSubtitle>[],
          episodeNumber: episodeNumber,
          headers: <String, String>{
            ...link.headers,
            if (link.referer != null && link.referer!.isNotEmpty)
              'Referer': link.referer!,
          },
        );
        started++;
      }
    } catch (error) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Download failed: $error')),
        );
      return;
    } finally {
      DownloadService.instance.endBackgroundHold();
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            started == 0
                ? 'No downloadable link was returned by this source.'
                : 'Queued $started episode${started == 1 ? '' : 's'} for '
                    'download.',
          ),
        ),
      );
  }
}

class _SheetPill extends StatelessWidget {
  const _SheetPill({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Material(
      color: palette.surface2,
      borderRadius: BorderRadius.circular(AppRadius.button),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.button),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x3,
            vertical: 10,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 17, color: palette.textSecondary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(color: palette.textPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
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
      color: selected ? palette.accent : palette.surface2,
      borderRadius: BorderRadius.circular(AppRadius.button),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.button),
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(
            label,
            style: AppText.caption.copyWith(
              color: selected ? palette.onAccent : palette.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _DropdownPill<T> extends StatelessWidget {
  const _DropdownPill({
    required this.label,
    required this.value,
    required this.items,
    required this.display,
    required this.onChanged,
    this.itemLabel,
  });

  final String label;
  final T value;
  final List<T> items;
  final String display;
  final ValueChanged<T?> onChanged;
  final String Function(T value)? itemLabel;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: AppText.overline),
        const SizedBox(height: 4),
        Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x2),
          decoration: BoxDecoration(
            color: palette.surface2,
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isExpanded: true,
              dropdownColor: palette.surface,
              style: AppText.caption.copyWith(color: palette.textPrimary),
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: palette.textSecondary,
              ),
              items: <DropdownMenuItem<T>>[
                for (final T item in items)
                  DropdownMenuItem<T>(
                    value: item,
                    child: Text(
                      itemLabel?.call(item) ?? '$item',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

class _TogglePill extends StatelessWidget {
  const _TogglePill({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: AppText.overline),
        const SizedBox(height: 4),
        InkWell(
          borderRadius: BorderRadius.circular(AppRadius.button),
          onTap: () => onChanged(!value),
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x2),
            decoration: BoxDecoration(
              color: value
                  ? palette.accent.withValues(alpha: 0.16)
                  : palette.surface2,
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  value ? Icons.check_circle_rounded : Icons.circle_outlined,
                  size: 17,
                  color: value ? palette.accent : palette.textTertiary,
                ),
                const SizedBox(width: 6),
                Text(
                  value ? 'Included' : 'Off',
                  style: AppText.caption.copyWith(
                    color: value ? palette.accent : palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EpisodeChoice extends StatelessWidget {
  const _EpisodeChoice({
    super.key,
    required this.episode,
    required this.selected,
    required this.onTap,
    this.sizeLabel,
  });

  final ExtensionEpisode episode;
  final bool selected;
  final VoidCallback onTap;
  final String? sizeLabel;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final String meta = <String>[
      if ((episode.dub ?? '').trim().isNotEmpty) episode.dub!.trim(),
      if (episode.season != null) 'Season ${episode.season}',
      if (episode.episode != null) 'Episode ${episode.episode}',
      if (sizeLabel != null) sizeLabel!,
      if ((episode.description ?? '').trim().isNotEmpty)
        episode.description!.trim(),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.x2),
      child: Material(
        color: selected
            ? palette.accent.withValues(alpha: 0.10)
            : palette.surface2,
        borderRadius: BorderRadius.circular(AppRadius.button),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.button),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.x2,
              vertical: 9,
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 18,
                  color: selected ? palette.accent : palette.textTertiary,
                ),
                const SizedBox(width: AppSpacing.x2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        episode.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (meta.isNotEmpty)
                        Text(
                          meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.pill.copyWith(
                            color: palette.textTertiary,
                          ),
                        ),
                    ],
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
