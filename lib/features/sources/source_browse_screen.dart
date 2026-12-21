import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/content/content_type.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_sheet.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../downloads/download_service.dart';
import '../home/models/home_models.dart';
import '../player/local_video_player_screen.dart';
import '../player/playback_source.dart';
import '../player/player_episode.dart';
import '../player/player_settings.dart';
import '../reader/manga_reader_screen.dart';
import '../reader/novel_reader_screen.dart';
import 'extension_host.dart';
import 'source_auto_resolve.dart';
import 'source_capabilities.dart';
import 'source_host.dart';
import 'source_library.dart';
import 'source_models.dart';
import 'source_network.dart';
import 'source_playback.dart';
import 'source_widgets.dart';
import 'stream_quality_probe.dart';

/// Searches one installed extension and plays or downloads its links.
class SourceBrowseScreen extends StatefulWidget {
  const SourceBrowseScreen({super.key, required this.source});

  final SourceEntry source;

  @override
  State<SourceBrowseScreen> createState() => _SourceBrowseScreenState();
}

class _SourceBrowseScreenState extends State<SourceBrowseScreen> {
  final TextEditingController _query = TextEditingController();
  late SourceLibrary _library;
  bool _bootstrapped = false;
  String? _provider;
  String? _error;
  bool _preparing = true;
  bool _searching = false;
  bool _hasSettings = false;
  String? _busyMessage;
  List<ExtensionSearchResult> _results = const <ExtensionSearchResult>[];

  SourceEntry get _source => widget.source;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _library = SourceLibrary(AppSettingsScope.of(context));
    if (!_bootstrapped) {
      _bootstrapped = true;
      unawaited(_prepare());
    }
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  String? get _ecosystemId => _library.ecosystemForSource(_source)?.id;

  Future<void> _prepare() async {
    if (!SourceHost.supported) {
      setState(() {
        _preparing = false;
        _error = 'Extensions run inside the Android app only.';
      });
      return;
    }
    setState(() {
      _preparing = true;
      _error = null;
    });
    try {
      List<ExtensionProvider> providers;
      final String? path = _library.extensionPath(_source);
      if (path != null && path.isNotEmpty) {
        try {
          providers = await SourceHost.load(path);
        } catch (_) {
          providers = const <ExtensionProvider>[];
        }
      } else {
        providers = const <ExtensionProvider>[];
      }
      if (providers.isEmpty) {
        String? url = _source.pluginUrl;
        String? sha256 = _source.fileHash;
        Map<String, dynamic>? manifest = _source.manifest;
        SourceKind kind = _source.kind;
        final bool needsManifest = manifest == null &&
            (_ecosystemId == 'lnreader' || _ecosystemId == 'mangayomi');
        if (url == null || url.isEmpty || needsManifest) {
          // Repositories added before pluginUrl/manifest were persisted can be
          // refreshed lazily so old installs keep working.
          final SourceRepo? repo = _library.repoById(_source.repoId);
          final String? repoUrl = repo?.url;
          if (repoUrl != null && repoUrl.isNotEmpty) {
            final RemoteRepoDraft draft = await SourceRepoFetcher.load(repoUrl);
            RemoteSourceDraft? match;
            for (final RemoteSourceDraft candidate in draft.sources) {
              final String? storedId = _source.manifest?['id']?.toString();
              final String? candidateId = candidate.manifest?['id']?.toString();
              final bool matches = candidate.name == _source.name ||
                  (_source.internalName != null &&
                      candidate.internalName?.toLowerCase() ==
                          _source.internalName!.toLowerCase()) ||
                  (url != null &&
                      url.isNotEmpty &&
                      candidate.pluginUrl == url) ||
                  (storedId != null &&
                      storedId.isNotEmpty &&
                      candidateId == storedId &&
                      (candidate.kind == null ||
                          candidate.kind == _source.kind));
              if (matches) {
                match = candidate;
                break;
              }
            }
            if (match != null) {
              url = match.pluginUrl ?? url;
              sha256 = match.fileHash ?? sha256;
              manifest = match.manifest ?? manifest;
              kind = match.kind ?? kind;
            }
          }
        }
        if (url == null || url.isEmpty) {
          throw const FormatException(
            'This repository did not publish an extension file. Remove and '
            're-add the repository to refresh its source list.',
          );
        }
        providers = await SourceHost.install(
          url: url,
          sha256: sha256,
          name: _source.internalName ?? _source.name,
          ecosystemId: _ecosystemId,
          manifest: manifest,
          kind: kind,
        );
      }
      if (!mounted) return;
      if (providers.isEmpty) {
        throw const FormatException('The extension registered no provider.');
      }
      final ExtensionProvider provider = providers.first;
      _library
        ..recordExtensionInstall(
          _source,
          provider: provider.name,
          path: provider.pluginPath,
        )
        ..setSourceInstalled(_source, true);
      bool hasSettings = false;
      try {
        hasSettings = await SourceHost.hasSettings(provider: provider.name);
      } catch (_) {
        // A source without a native settings screen is still usable.
      }
      if (!mounted) return;
      setState(() {
        _preparing = false;
        _provider = provider.name;
        _hasSettings = hasSettings;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _preparing = false;
        _error = _clean(error);
      });
    }
  }

  Future<void> _openSettings() async {
    final String? provider = _provider;
    if (provider == null) return;
    final bool opened = await SourceHost.openSettings(
      provider: provider,
      title: _source.name,
    );
    if (!mounted) return;
    if (!opened) {
      _toast('This source has no settings screen.');
    }
  }

  /// The source's live site URL, falling back to the repository's domain.
  Future<String?> _liveUrl() async {
    final String? provider = _provider;
    if (provider != null) {
      try {
        final String? live = await SourceHost.sourceUrl(provider);
        if (live != null && live.trim().isNotEmpty) return live.trim();
      } catch (_) {
        // Fall through to the repository metadata.
      }
    }
    final String? domain = _source.domain;
    if (domain == null || domain.trim().isEmpty) return null;
    final String value = domain.trim();
    return value.startsWith('http://') || value.startsWith('https://')
        ? value
        : 'https://$value';
  }

  Future<void> _openSite() async {
    final String? url = await _liveUrl();
    if (!mounted) return;
    if (url == null) {
      _toast('This source does not expose a site URL.');
      return;
    }
    await SourceHost.openWebView(
      url: url,
      title: 'Open source site',
      provider: _provider,
      // The source browser doubles as the sign-in screen; let the viewer
      // close it. Only the explicit Solve Cloudflare action auto-closes.
      stayOpen: true,
    );
  }

  Future<void> _showDomain() async {
    final String? url = await _liveUrl();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Source domain'),
          content: SelectableText(
            url ?? 'No domain is published for this source.',
          ),
          actions: <Widget>[
            if (url != null)
              TextButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: url));
                  if (!context.mounted) return;
                  Navigator.of(context).pop();
                  _toast('Domain copied.');
                },
                child: const Text('Copy'),
              ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _resetSource() async {
    final String? provider = _provider;
    if (provider == null) return;
    if (SourceHost.isLnReaderProvider(provider) ||
        SourceHost.isMangayomiProvider(provider)) {
      _toast('This source keeps no local settings to reset.');
      return;
    }
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Reset source?'),
        content: Text(
          'Clear ${_source.name}’s saved settings and its site cookies? '
          'Installed files stay on the device.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey<String>('source-reset-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    if (SourceHost.isMihonProvider(provider) ||
        SourceHost.isAniyomiProvider(provider)) {
      _toast('Open Source settings to reset this source’s preferences.');
      return;
    }
    try {
      final bool cleared = await SourceHost.resetData(provider: provider);
      if (!mounted) return;
      _toast(
        SourceHost.isMovexaProvider(provider)
            ? 'Source cache cleared.'
            : cleared
                ? 'Source settings and cookies cleared.'
                : 'Open Source settings to reset this source’s preferences.',
      );
    } catch (error) {
      if (!mounted) return;
      _toast(_clean(error));
    }
  }

  Future<void> _onMenu(String value) async {
    switch (value) {
      case 'pin':
        final bool pinned = !_library.sourcePinned(_source);
        setState(() => _library.setSourcePinned(_source, pinned));
        _toast(pinned ? 'Pinned ${_source.name}' : 'Unpinned ${_source.name}');
        return;
      case 'settings':
        await _openSettings();
        return;
      case 'site':
        await _openSite();
        return;
      case 'domain':
        await _showDomain();
        return;
      case 'reset':
        await _resetSource();
        return;
    }
  }

  Future<void> _search() async {
    final String query = _query.text.trim();
    final String? provider = _provider;
    if (query.isEmpty || provider == null || _searching) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final List<ExtensionSearchResult> results = await SourceHost.search(
        provider: provider,
        query: query,
      );
      if (!mounted) return;
      setState(() {
        _searching = false;
        _results = results;
      });
      if (results.isEmpty) {
        _toast('No results for "$query"');
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _error = _clean(error);
      });
    }
  }

  bool get _isReadingSource =>
      _source.kind == SourceKind.manga || _source.kind == SourceKind.novel;

  Future<void> _openResult(ExtensionSearchResult result) async {
    final ExtensionMedia? media = await _busy<ExtensionMedia?>(
      () => SourceHost.loadMedia(
        provider: result.apiName.isEmpty ? _provider! : result.apiName,
        url: result.url,
        name: result.name,
      ),
      message: _isReadingSource ? 'Loading chapters…' : 'Loading episodes…',
    );
    if (!mounted || media == null) return;
    _library.capabilities.recordMedia(_source, media);
    await _showEpisodes(result, media);
  }

  CatalogueEntry _entryFor(
    ExtensionSearchResult result,
    ExtensionMedia media,
  ) {
    final bool novel = _source.kind == SourceKind.novel;
    return CatalogueEntry(
      contentType: novel ? ContentType.novel : ContentType.manga,
      title: MediaTitle(
        id: 'source-${_source.id}-${result.url}',
        title: result.name,
        tagline: '',
        synopsis: '',
        type: novel ? 'Novel' : 'Manga',
        year: 0,
        rating: 0,
        genres: const <String>[],
        artIndex: 0,
        episodes: media.episodes.length,
        status: '',
        posterUrl: result.posterUrl ?? media.posterUrl,
      ),
    );
  }

  void _openChapter(
    ExtensionSearchResult result,
    ExtensionMedia media,
    int index,
  ) {
    final String provider = media.apiName.isEmpty ? _provider! : media.apiName;
    final CatalogueEntry entry = _entryFor(result, media);
    final SourceAutoMatch match = SourceAutoMatch(
      source: _source,
      provider: provider,
      result: result,
      query: _query.text.trim(),
      media: media,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: RouteSettings(
          name: _source.kind == SourceKind.novel
              ? 's35NovelReader'
              : 's34MangaReader',
        ),
        builder: (_) => _source.kind == SourceKind.novel
            ? NovelReaderScreen(
                entry: entry,
                chapter: index + 1,
                sourceMatch: match,
              )
            : MangaReaderScreen(
                entry: entry,
                chapter: index + 1,
                sourceMatch: match,
              ),
      ),
    );
  }

  Future<void> _showEpisodes(
    ExtensionSearchResult result,
    ExtensionMedia media,
  ) async {
    await showAppSheet<void>(
      context,
      title: media.name,
      child: Builder(
        builder: (BuildContext sheetContext) {
          final List<ExtensionEpisode> episodes = media.episodes;
          if (episodes.isEmpty) {
            return const Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 32),
              child: Text(
                'This title has no episodes or links. It may be a movie whose '
                'stream opens directly from the detail page.',
              ),
            );
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (int index = 0; index < episodes.length; index++)
                Builder(
                  builder: (BuildContext rowContext) {
                    final ExtensionEpisode episode = episodes[index];
                    final String season =
                        episode.season == null ? '' : 'S${episode.season} · ';
                    return ListTile(
                      key: ValueKey<String>('source-episode-$index'),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                      title: Text(
                        '$season${episode.name}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.rowTitle,
                      ),
                      subtitle: Text(
                        episode.dub ??
                            episode.description ??
                            (_isReadingSource
                                ? 'Tap to read'
                                : 'Tap for links'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.rowSubtitle,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () async {
                        Navigator.of(sheetContext).pop();
                        if (_isReadingSource) {
                          _openChapter(result, media, index);
                          return;
                        }
                        await _openLinks(media, episode);
                      },
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openLinks(
    ExtensionMedia media,
    ExtensionEpisode episode,
  ) async {
    final String provider = media.apiName.isEmpty ? _provider! : media.apiName;
    final ExtensionLinks? links = await _busy<ExtensionLinks?>(
      () => SourceHost.links(
        provider: provider,
        data: episode.data,
        fast: true,
      ),
      message: 'Finding streams…',
    );
    if (!mounted || links == null) {
      unawaited(
        SourceHost.cancelLinks(provider: provider, data: episode.data),
      );
      return;
    }
    final List<ExtensionLink> honest =
        await StreamQualityProbe.relabel(links.links);
    if (!mounted) return;
    final ExtensionLinks probed = ExtensionLinks(
      links: honest,
      subtitles: links.subtitles,
      completed: links.completed,
      done: links.done,
    );
    _library.capabilities.recordLinks(
      _source,
      honest,
      links.subtitles,
      titleId: media.name,
    );
    if (honest.isEmpty && links.done) {
      unawaited(
        SourceHost.cancelLinks(provider: provider, data: episode.data),
      );
      _toast('This episode returned no playable links.');
      return;
    }
    final int episodeIndex = media.episodes.indexOf(episode);
    final int? nextIndex =
        episodeIndex >= 0 && episodeIndex + 1 < media.episodes.length
            ? episodeIndex + 1
            : null;
    final VoidCallback? onNextEpisode =
        nextIndex == null ? null : () => _playNext(media, nextIndex);
    final String? nextEpisodeTitle =
        nextIndex == null ? null : media.episodes[nextIndex].name;
    final List<PlayerEpisode> episodes = _playerEpisodes(media);
    final int currentEpisode =
        _episodeNumber(media, episodeIndex < 0 ? 0 : episodeIndex);
    await showAppSheet<void>(
      context,
      title: '${media.name} · ${episode.name}',
      child: _SourceLinksSheet(
        provider: provider,
        data: episode.data,
        initial: probed,
        onPlay: (
          ExtensionLink link,
          String? subtitleUrl,
          List<ExtensionLink> allLinks,
          List<ExtensionSubtitle> allSubtitles,
        ) {
          unawaited(
            _play(
              title: '${media.name} · ${episode.name}',
              link: link,
              links: allLinks,
              subtitles: allSubtitles,
              subtitleUrl: subtitleUrl,
              onNextEpisode: onNextEpisode,
              nextEpisodeTitle: nextEpisodeTitle,
              episodes: episodes,
              currentEpisode: currentEpisode,
              onLoadEpisode: (int unit) => _loadEpisodeFor(media, unit),
            ),
          );
        },
        onPlayBest: (
          List<ExtensionLink> allLinks,
          List<ExtensionSubtitle> allSubtitles,
        ) {
          final int best = _bestSourceIndex(allLinks);
          if (best < 0) return;
          unawaited(
            _play(
              title: '${media.name} · ${episode.name}',
              link: allLinks[best],
              links: allLinks,
              subtitles: allSubtitles,
              subtitleUrl: allSubtitles.isEmpty ? null : allSubtitles.first.url,
              onNextEpisode: onNextEpisode,
              nextEpisodeTitle: nextEpisodeTitle,
              episodes: episodes,
              currentEpisode: currentEpisode,
              onLoadEpisode: (int unit) => _loadEpisodeFor(media, unit),
            ),
          );
        },
        onDownload: (ExtensionLink link) {
          unawaited(
            _download(
              title: '${media.name} · ${episode.name}',
              link: link,
              titleName: media.name,
              episodeLabel: episode.name,
              posterUrl: media.posterUrl,
              episodePosterUrl: episode.posterUrl,
            ),
          );
        },
      ),
    );
    // The resolve may still be gathering mirrors after the sheet closes;
    // playback and downloads only need the link that was picked.
    unawaited(SourceHost.cancelLinks(provider: provider, data: episode.data));
  }

  int _bestSourceIndex(List<ExtensionLink> links) {
    final List<int> indices = <int>[];
    final List<PlaybackSource> sources = <PlaybackSource>[];
    for (int index = 0; index < links.length; index++) {
      if (!links[index].isPlayable) continue;
      indices.add(index);
      sources.add(playbackSourceFromLink(links[index]));
    }
    if (sources.isEmpty) return -1;
    final AppSettingsController settings = AppSettingsScope.of(context);
    final String quality = PlayerSettings.defaultQuality(settings);
    final String audio = PlayerSettings.defaultAudio(settings);
    final int best = PlaybackSource.bestMatchIndex(
      sources,
      quality: quality == 'Auto' ? null : quality,
      audio: audio == 'Auto' ? null : audio,
    );
    return indices[best];
  }

  Future<void> _play({
    required String title,
    required ExtensionLink link,
    required List<ExtensionLink> links,
    required List<ExtensionSubtitle> subtitles,
    String? subtitleUrl,
    bool replace = false,
    VoidCallback? onNextEpisode,
    String? nextEpisodeTitle,
    List<PlayerEpisode> episodes = const <PlayerEpisode>[],
    int? currentEpisode,
    Future<PlayerEpisodePlayback?> Function(int unit)? onLoadEpisode,
  }) async {
    final List<PlaybackSource> sources = playbackSourcesFromLinks(links);
    int initial = sources.indexWhere(
      (PlaybackSource source) => source.url == link.url,
    );
    if (initial < 0) initial = 0;
    final Route<void> route = MaterialPageRoute<void>(
      settings: const RouteSettings(name: 's31Player'),
      builder: (_) => LocalVideoPlayerScreen(
        title: title,
        sources: sources,
        initialSourceIndex: initial,
        subtitles: playbackSubtitlesFromLinks(subtitles),
        onNextEpisode: onNextEpisode,
        nextEpisodeTitle: nextEpisodeTitle,
        episodes: episodes,
        currentEpisode: currentEpisode,
        onLoadEpisode: onLoadEpisode,
        // A junk or unsupported address still falls back to the single-link
        // path so the player can explain the failure.
        networkUrl: sources.isEmpty ? link.url : null,
        httpHeaders: <String, String>{
          ...link.headers,
          if (link.referer != null && link.referer!.isNotEmpty)
            'Referer': link.referer!,
        },
        subtitleUrl: subtitleUrl,
      ),
    );
    final NavigatorState navigator = Navigator.of(context);
    if (replace) {
      await navigator.pushReplacement(route);
    } else {
      await navigator.push(route);
    }
  }

  List<PlayerEpisode> _playerEpisodes(ExtensionMedia media) {
    return <PlayerEpisode>[
      for (int index = 0; index < media.episodes.length; index++)
        PlayerEpisode(
          number: media.episodes[index].episode ?? index + 1,
          name: media.episodes[index].name,
          description: media.episodes[index].description,
          posterUrl: media.episodes[index].posterUrl ?? media.posterUrl,
        ),
    ];
  }

  int _episodeNumber(ExtensionMedia media, int index) =>
      media.episodes[index].episode ?? index + 1;

  int _episodeIndexFor(ExtensionMedia media, int unit) {
    for (int index = 0; index < media.episodes.length; index++) {
      if (_episodeNumber(media, index) == unit) return index;
    }
    return -1;
  }

  Future<PlayerEpisodePlayback?> _loadEpisodeFor(
    ExtensionMedia media,
    int unit,
  ) async {
    final int index = _episodeIndexFor(media, unit);
    if (index < 0) return null;
    final ExtensionEpisode episode = media.episodes[index];
    final String provider = media.apiName.isEmpty ? _provider! : media.apiName;
    try {
      final ExtensionLinks links = await SourceHost.links(
        provider: provider,
        data: episode.data,
        fast: true,
      );
      if (!mounted) return null;
      final List<ExtensionLink> honest =
          await StreamQualityProbe.relabel(links.links);
      if (!mounted) return null;
      final List<ExtensionLink> playable = <ExtensionLink>[
        for (final ExtensionLink link in honest)
          if (link.isPlayable) link,
      ];
      _library.capabilities.recordLinks(
        _source,
        playable,
        links.subtitles,
        titleId: media.name,
      );
      if (playable.isEmpty) return null;
      final List<PlaybackSource> sources = playbackSourcesFromLinks(playable);
      final AppSettingsController settings = AppSettingsScope.of(context);
      final String quality = PlayerSettings.defaultQuality(settings);
      final String audio = PlayerSettings.defaultAudio(settings);
      final int best = PlaybackSource.bestMatchIndex(
        sources,
        quality: quality == 'Auto' ? null : quality,
        audio: audio == 'Auto' ? null : audio,
      );
      return PlayerEpisodePlayback(
        title: '${media.name} · ${episode.name}',
        sources: sources,
        subtitles: playbackSubtitlesFromLinks(links.subtitles),
        initialSourceIndex: best < 0 ? 0 : best,
      );
    } catch (_) {
      return null;
    }
  }

  /// Resolves one episode silently and replaces the finished player. Used by
  /// Autoplay next; the same preference-driven quality/audio match picks the
  /// stream.
  Future<void> _playNext(ExtensionMedia media, int index) async {
    if (!mounted || index < 0 || index >= media.episodes.length) return;
    final ExtensionEpisode episode = media.episodes[index];
    final String provider = media.apiName.isEmpty ? _provider! : media.apiName;
    try {
      final ExtensionLinks links = await SourceHost.links(
        provider: provider,
        data: episode.data,
        fast: true,
      );
      if (!mounted) return;
      final List<ExtensionLink> honest =
          await StreamQualityProbe.relabel(links.links);
      if (!mounted) return;
      final List<ExtensionLink> playable = <ExtensionLink>[
        for (final ExtensionLink link in honest)
          if (link.isPlayable) link,
      ];
      _library.capabilities.recordLinks(
        _source,
        playable,
        links.subtitles,
        titleId: media.name,
      );
      if (playable.isEmpty) {
        _toast('No playable link for ${episode.name}');
        return;
      }
      final int best = _bestSourceIndex(playable);
      if (best < 0) return;
      final int? nextIndex =
          index + 1 < media.episodes.length ? index + 1 : null;
      await _play(
        title: '${media.name} · ${episode.name}',
        link: playable[best],
        links: playable,
        subtitles: links.subtitles,
        subtitleUrl: links.subtitles.isEmpty ? null : links.subtitles.first.url,
        replace: true,
        onNextEpisode:
            nextIndex == null ? null : () => _playNext(media, nextIndex),
        nextEpisodeTitle:
            nextIndex == null ? null : media.episodes[nextIndex].name,
        episodes: _playerEpisodes(media),
        currentEpisode: _episodeNumber(media, index),
        onLoadEpisode: (int unit) => _loadEpisodeFor(media, unit),
      );
    } catch (error) {
      if (mounted) _toast(_clean(error));
    }
  }

  Future<void> _download({
    required String title,
    required ExtensionLink link,
    String? titleName,
    String? episodeLabel,
    String? posterUrl,
    String? episodePosterUrl,
  }) async {
    try {
      final AppSettingsController settings = AppSettingsScope.of(context);
      final ContentType contentType = settings.contentType == ContentType.anime
          ? ContentType.anime
          : ContentType.movieTv;
      final Set<String> linkLanguages = audioLanguagesFromText(link.name);
      await DownloadService.instance.start(
        url: link.url,
        name: <String>[
          title,
          if (link.quality != null) link.quality!,
        ].join(' · '),
        provider: _provider ?? _source.name,
        quality: link.quality,
        isHls: link.isM3u8,
        isDash: link.isDash || link.url.toLowerCase().contains('.mpd'),
        contentType: contentType,
        titleName: titleName,
        episodeLabel: episodeLabel,
        posterUrl: posterUrl,
        episodePosterUrl: episodePosterUrl,
        // The link name is the most specific audio claim; the content-language
        // setting is only the fallback when the extension did not label it.
        language: linkLanguages.isNotEmpty
            ? linkLanguages.first
            : settings.contentLanguage,
        headers: <String, String>{
          ...link.headers,
          if (link.referer != null && link.referer!.isNotEmpty)
            'Referer': link.referer!,
        },
      );
      if (!mounted) return;
      _toast('Download started · ${link.quality ?? link.name}');
    } catch (error) {
      if (!mounted) return;
      _toast('Could not start download: ${_clean(error)}');
    }
  }

  Future<T?> _busy<T>(
    Future<T> Function() action, {
    required String message,
  }) async {
    setState(() => _busyMessage = message);
    try {
      return await action();
    } catch (error) {
      if (mounted) _toast(_clean(error));
      return null;
    } finally {
      if (mounted) setState(() => _busyMessage = null);
    }
  }

  void _toast(String message) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  static String _clean(Object error) {
    if (error is PlatformException) {
      return error.message ?? 'The extension failed.';
    }
    if (error is FormatException) return error.message;
    return error.toString().replaceFirst('Exception: ', '');
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final Widget body;
    if (_preparing) {
      body = const Center(
        child: CircularProgressIndicator(strokeWidth: 2.4),
      );
    } else if (_error != null) {
      body = AppEmptyView(
        icon: Icons.extension_off_rounded,
        title: 'Extension unavailable',
        message: _error!,
      );
    } else {
      body = Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageInset,
              AppSpacing.x2,
              AppSpacing.pageInset,
              AppSpacing.x2,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: SourceSearchField(
                    controller: _query,
                    hint: 'Search ${_source.name}',
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: AppSpacing.x2),
                FilledButton(
                  key: const ValueKey<String>('source-browse-search'),
                  onPressed: _searching ? null : _search,
                  child: _searching
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Search'),
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageInset,
              ),
              child: Text(
                _error!,
                style: AppText.caption.copyWith(color: palette.danger),
              ),
            ),
          Expanded(
            child: _results.isEmpty
                ? AppEmptyView(
                    icon: Icons.search_rounded,
                    title: 'Search ${_source.name}',
                    message: 'Poster results come directly from this installed '
                        '${_source.kindLabel.toLowerCase()} source.',
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageInset,
                      AppSpacing.x2,
                      AppSpacing.pageInset,
                      AppSpacing.x8,
                    ),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: AppSpacing.x2,
                      mainAxisSpacing: AppSpacing.x3,
                      childAspectRatio: 0.54,
                    ),
                    itemCount: _results.length,
                    itemBuilder: (BuildContext context, int index) {
                      final ExtensionSearchResult result = _results[index];
                      return _SourcePosterTile(
                        key: ValueKey<String>('source-result-$index'),
                        result: result,
                        onTap: () => _openResult(result),
                      );
                    },
                  ),
          ),
        ],
      );
    }

    return AppPageScaffold(
      key: const ValueKey<String>('source-browse-screen'),
      title: _source.name,
      subtitle: 'Installed extension',
      actions: <Widget>[
        PopupMenuButton<String>(
          key: const ValueKey<String>('source-browse-menu'),
          tooltip: 'Source actions',
          icon: const Icon(Icons.more_vert_rounded),
          onSelected: (String value) => unawaited(_onMenu(value)),
          itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
            PopupMenuItem<String>(
              key: const ValueKey<String>('source-browse-pin'),
              value: 'pin',
              child: Text(
                _library.sourcePinned(_source) ? 'Unpin source' : 'Pin source',
              ),
            ),
            if (_hasSettings && _provider != null)
              const PopupMenuItem<String>(
                key: ValueKey<String>('source-plugin-settings'),
                value: 'settings',
                child: Text('Source settings'),
              ),
            const PopupMenuItem<String>(
              key: ValueKey<String>('source-menu-site'),
              value: 'site',
              child: Text('Open source site'),
            ),
            const PopupMenuItem<String>(
              key: ValueKey<String>('source-menu-domain'),
              value: 'domain',
              child: Text('Source domain'),
            ),
            const PopupMenuItem<String>(
              key: ValueKey<String>('source-menu-reset'),
              value: 'reset',
              child: Text('Reset'),
            ),
          ],
        ),
      ],
      body: Stack(
        children: <Widget>[
          Positioned.fill(child: body),
          if (_busyMessage != null)
            Positioned.fill(
              child: ColoredBox(
                color: palette.bg.withValues(alpha: 0.78),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const CircularProgressIndicator(strokeWidth: 2.4),
                      const SizedBox(height: AppSpacing.x3),
                      Text(_busyMessage!, style: AppText.body),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Poster-first result tile used by every installed source section.
class _SourcePosterTile extends StatelessWidget {
  const _SourcePosterTile({
    super.key,
    required this.result,
    required this.onTap,
  });

  final ExtensionSearchResult result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final String poster = result.posterUrl?.trim() ?? '';
    final List<Color> gradient = AppColors.posterGradients[
        result.name.hashCode.abs() % AppColors.posterGradients.length];
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.poster),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.poster),
              child: poster.isEmpty
                  ? _fallback(gradient)
                  : Image.network(
                      poster,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      errorBuilder: (_, __, ___) => _fallback(gradient),
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.x1),
          Text(
            result.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.rowTitle.copyWith(fontSize: 12.5),
          ),
          Text(
            <String>[
              if (result.type != null) result.type!,
              if (result.quality != null) result.quality!,
              if (result.score != null) result.score!,
            ].join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption.copyWith(
              color: palette.textTertiary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallback(List<Color> gradient) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
        ),
      ),
      child: Center(
        child: Text(
          result.name.isEmpty ? '?' : result.name.substring(0, 1),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Live list of stream links for one episode.
///
/// The native host returns as soon as the first link lands and keeps resolving
/// in the background; this sheet polls it so higher-quality mirrors appear a
/// few seconds later without making the viewer wait for the whole provider.
class _SourceLinksSheet extends StatefulWidget {
  const _SourceLinksSheet({
    required this.provider,
    required this.data,
    required this.initial,
    required this.onPlay,
    required this.onPlayBest,
    required this.onDownload,
  });

  final String provider;
  final String data;
  final ExtensionLinks initial;
  final void Function(
    ExtensionLink link,
    String? subtitleUrl,
    List<ExtensionLink> links,
    List<ExtensionSubtitle> subtitles,
  ) onPlay;
  final void Function(
    List<ExtensionLink> links,
    List<ExtensionSubtitle> subtitles,
  ) onPlayBest;
  final void Function(ExtensionLink link) onDownload;

  @override
  State<_SourceLinksSheet> createState() => _SourceLinksSheetState();
}

class _SourceLinksSheetState extends State<_SourceLinksSheet> {
  static const Duration _pollInterval = Duration(milliseconds: 700);

  late ExtensionLinks _links = widget.initial;
  Timer? _timer;
  bool _polling = false;
  int _failures = 0;

  @override
  void initState() {
    super.initState();
    if (!_links.done) _schedulePoll();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _schedulePoll() {
    _timer?.cancel();
    _timer = Timer(_pollInterval, _poll);
  }

  Future<void> _poll() async {
    if (!mounted || _polling) return;
    _polling = true;
    try {
      final ExtensionLinks next = await SourceHost.pollLinks(
        provider: widget.provider,
        data: widget.data,
      );
      if (!mounted) return;
      _failures = 0;
      setState(() => _links = next);
      if (!next.done) _schedulePoll();
    } catch (_) {
      if (!mounted) return;
      // A transient channel error should not stop the list from updating;
      // give up only after several consecutive failures.
      _failures += 1;
      if (_failures < 5 && !_links.done) _schedulePoll();
    } finally {
      _polling = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<ExtensionLink> links = _links.links;
    final String? subtitleUrl =
        _links.subtitles.isEmpty ? null : _links.subtitles.first.url;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (links.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const ValueKey<String>('source-play-best'),
                onPressed: () {
                  Navigator.of(context).pop();
                  widget.onPlayBest(links, _links.subtitles);
                },
                icon: const Icon(Icons.auto_awesome_rounded),
                label: const Text('Play best source'),
              ),
            ),
          ),
        for (int index = 0; index < links.length; index++)
          Builder(
            builder: (BuildContext rowContext) {
              final ExtensionLink link = links[index];
              final String detail = <String>[
                if (link.quality != null) link.quality!,
                link.isM3u8 ? 'HLS' : 'MP4',
                if (link.name.isNotEmpty) link.name,
              ].join(' · ');
              return ListTile(
                key: ValueKey<String>('source-link-$index'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                title: Text(
                  detail,
                  style: AppText.rowTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  link.source ?? link.url,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.rowSubtitle,
                ),
                trailing: Wrap(
                  spacing: 2,
                  children: <Widget>[
                    IconButton(
                      tooltip: 'Play',
                      icon: const Icon(Icons.play_arrow_rounded),
                      onPressed: () {
                        Navigator.of(rowContext).pop();
                        widget.onPlay(
                          link,
                          subtitleUrl,
                          links,
                          _links.subtitles,
                        );
                      },
                    ),
                    IconButton(
                      tooltip: 'Download',
                      icon: const Icon(Icons.download_rounded),
                      onPressed: () {
                        Navigator.of(rowContext).pop();
                        widget.onDownload(link);
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        if (!_links.done)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.x4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: AppSpacing.x3),
                Flexible(
                  child: Text(
                    'Looking for more sources…',
                    style: AppText.rowSubtitle,
                  ),
                ),
              ],
            ),
          )
        else if (links.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.x4),
            child: Text(
              'No playable links were returned for this episode.',
              style: AppText.body,
            ),
          ),
      ],
    );
  }
}
