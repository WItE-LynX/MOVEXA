import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../core/services/player_platform.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/mock_catalogue.dart';
import 'anime4k_shaders.dart';
import 'audio_language.dart';
import 'downloaded_subtitle_store.dart';
import 'open_subtitles_client.dart';
import 'open_subtitles_sheet.dart';
import 'playback_source.dart';
import 'player_controls_config.dart';
import 'player_episode.dart';
import 'player_lock_button.dart';
import 'player_settings.dart';
import 'player_snapshot.dart';
import 'subtitle_ingest.dart';
import 'subtitle_parser.dart';

/// S31 - media player (CR-43c).
///
/// Plays a local file picked with the Android system picker, or the resolved
/// link ladder supplied by a CloudStream extension (HLS/DASH/MP4, optional
/// headers). The ladder keeps every mirror so the in-player Sources, Quality
/// and Audio sheets can switch without leaving playback.
class LocalVideoPlayerScreen extends StatefulWidget {
  const LocalVideoPlayerScreen({
    super.key,
    this.entry,
    this.filePath,
    this.networkUrl,
    this.httpHeaders = const <String, String>{},
    this.subtitleUrl,
    this.title,
    this.sources = const <PlaybackSource>[],
    this.subtitles = const <PlaybackSubtitle>[],
    this.initialSourceIndex,
    this.onNextEpisode,
    this.nextEpisodeTitle,
    this.episodes = const <PlayerEpisode>[],
    this.currentEpisode,
    this.subtitleLookupTitle,
    this.onLoadEpisode,
    this.preferredAudioLanguage,
  });

  final CatalogueEntry? entry;
  final String? filePath;

  /// Remote HLS/MP4 URL. When set and [sources] is empty, this single link is
  /// wrapped into a one-entry ladder.
  final String? networkUrl;
  final Map<String, String> httpHeaders;
  final String? subtitleUrl;
  final String? title;

  /// Resolved mirrors. The player shows them in the Sources sheet and picks
  /// the quality/audio preferred in Settings when [initialSourceIndex] is
  /// null.
  final List<PlaybackSource> sources;
  final List<PlaybackSubtitle> subtitles;
  final int? initialSourceIndex;

  /// Called once when playback ends if Autoplay next is on.
  final VoidCallback? onNextEpisode;
  final String? nextEpisodeTitle;

  /// Every video of this title, shown in the right-edge episode panel. Empty
  /// means the Episodes button stays hidden.
  final List<PlayerEpisode> episodes;
  final int? currentEpisode;

  /// Overrides the title used to key saved subtitles. Offline downloads pass
  /// the task's own title so their captions match the key used while saving.
  final String? subtitleLookupTitle;

  /// Resolves one episode when the viewer taps it. The player swaps its own
  /// source ladder in place, so playback does not stack another route.
  final Future<PlayerEpisodePlayback?> Function(int unit)? onLoadEpisode;

  /// Audio language chosen when the download was started. Outranks the
  /// player-wide default and selects the matching embedded audio track, so a
  /// Hindi download never falls back to the file's original-language track.
  final String? preferredAudioLanguage;

  @override
  State<LocalVideoPlayerScreen> createState() => LocalVideoPlayerScreenState();
}

class LocalVideoPlayerScreenState extends State<LocalVideoPlayerScreen> {
  Player? _player;
  VideoController? _videoController;
  final List<StreamSubscription<dynamic>> _subscriptions =
      <StreamSubscription<dynamic>>[];
  Completer<void>? _loadWaiter;
  int _openToken = 0;
  Timer? _hideTimer;
  Timer? _unlockTimer;
  Timer? _hudTimer;
  bool _unlockVisible = false;
  Timer? _batteryTimer;
  Timer? _sleepTimer;
  Timer? _exitTimer;
  Timer? _diagnoseTimer;
  Duration _diagnosePosition = Duration.zero;
  DateTime _diagnoseAt = DateTime.now();
  int _diagnoseTicks = 0;
  bool _diagnoseStallLogged = false;
  final List<SubtitleCue> _cues = <SubtitleCue>[];
  final DownloadedSubtitleStore _subtitleStore = DownloadedSubtitleStore();
  List<StoredSubtitle> _storedSubtitles = const <StoredSubtitle>[];
  String? _activeStoredId;
  final Set<String> _autoSubtitleAttempts = <String>{};
  int _subtitlePrimeToken = 0;

  String? _fileName;
  String? _subtitleName;
  int? _selectedSubtitle;
  int _selectedSource = 0;
  List<PlaybackSource>? _episodeSources;
  List<PlaybackSubtitle>? _episodeSubtitles;
  String? _episodeTitle;
  int? _currentEpisode;
  final Set<String> _triedLinks = <String>{};
  bool _fallbackQueued = false;
  bool _loading = false;
  String? _error;
  bool _controls = true;
  bool _locked = false;
  bool _exitArmed = false;
  bool _endHandled = false;
  bool _sleepAtEnd = false;
  DateTime? _sleepAt;
  Timer? _nextTimer;
  bool _nextPending = false;
  int _nextCountdown = 0;
  double _speed = 1;
  double _brightness = 0.9;
  double _volume = 0.5;
  int? _battery;
  Duration? _dragTarget;
  double? _preLongSpeed;
  DateTime _lastSave = DateTime.fromMillisecondsSinceEpoch(0);
  // Playback position ticks arrive many times per second. Rebuilding the whole
  // screen (including the video surface) at that rate caused visible stutter,
  // so only the small progress/subtitle widgets listen to this throttled value.
  final ValueNotifier<PlayerSnapshot> _uiValue =
      ValueNotifier<PlayerSnapshot>(const PlayerSnapshot());

  /// Video dimensions change rarely. They live in their own notifier so a
  /// size update repaints the surface without rebuilding it on every position
  /// tick.
  final ValueNotifier<Size> _videoSize = ValueNotifier<Size>(Size.zero);
  final ValueNotifier<String?> _hudValue = ValueNotifier<String?>(null);
  DateTime _lastFrame = DateTime.fromMillisecondsSinceEpoch(0);
  bool _resumeChecked = false;
  bool _migrationScheduled = false;
  bool _disposed = false;
  AppSettingsController? _settingsCache;
  String? _manualAudioChoice;
  bool _mpvAlangApplied = false;

  AppSettingsController get _settings => _settingsCache!;

  /// Language used to pick both the mirror and the embedded audio track.
  /// A manual pick in the Audio sheet wins over the download's language and
  /// the app-wide player default.
  String get _audioPreference => resolvePreferredAudio(
        manual: _manualAudioChoice,
        downloaded: widget.preferredAudioLanguage,
        playerDefault: PlayerSettings.defaultAudio(_settings),
      );
  String get _title =>
      _episodeTitle ??
      widget.title ??
      widget.entry?.title.title ??
      _fileName ??
      'Local video';

  /// OpenSubtitles works best with the clean content title, not the episode
  /// suffix the player shows in its top bar (`Show · Episode`).
  String get _subtitleQuery {
    final String raw = widget.subtitleLookupTitle ??
        widget.entry?.title.title ??
        widget.title ??
        _fileName ??
        '';
    final int separator = raw.indexOf(' · ');
    return separator > 0 ? raw.substring(0, separator) : raw;
  }

  /// Saved subtitles are grouped by show/movie and episode so downloading
  /// S3E1 does not show up on every other episode.
  String get _subtitleContentKey {
    final String base =
        _subtitleQuery.trim().isEmpty ? 'local' : _subtitleQuery;
    return subtitleContentKey(base, _currentEpisode);
  }

  /// The ladder under playback. A single `networkUrl` is wrapped so the player
  /// always has one consistent source model.
  List<PlaybackSource> get _sources {
    if (_episodeSources != null) return _episodeSources!;
    if (widget.sources.isNotEmpty) return widget.sources;
    final String? url = widget.networkUrl;
    if (url == null) return const <PlaybackSource>[];
    return <PlaybackSource>[
      PlaybackSource(
        url: url,
        name: widget.title ?? url,
        headers: widget.httpHeaders,
        isHls: url.toLowerCase().contains('.m3u8'),
        isM3u8: url.toLowerCase().contains('.m3u8'),
        isDash: url.toLowerCase().contains('.mpd'),
      ),
    ];
  }

  List<PlaybackSubtitle> get _tracks => _episodeSubtitles ?? widget.subtitles;

  PlaybackSource? get _currentSource {
    final List<PlaybackSource> sources = _sources;
    if (sources.isEmpty) return null;
    final int index = _selectedSource.clamp(0, sources.length - 1);
    return sources[index];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _settingsCache = AppSettingsScope.of(context);
    final CatalogueEntry? entry = widget.entry;
    if (entry != null) {
      _settingsCache?.rememberTitle(
        entry.id,
        entry.contentType,
        entry.title.toJson(),
      );
    }
    if (_migrationScheduled) return;
    _migrationScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final AppSettingsController? settings = _settingsCache;
      if (!mounted || settings == null) return;
      PlayerControlsConfig.ensureMigrated(settings);
    });
  }

  @override
  void initState() {
    super.initState();
    _locked = false;
    _unlockVisible = false;
    _currentEpisode = widget.currentEpisode;
    unawaited(_loadStoredSubtitles());
    unawaited(_loadBattery());
    _batteryTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _loadBattery(),
    );
    if (kDebugMode || kProfileMode) {
      _diagnoseTimer = Timer.periodic(
        const Duration(seconds: 5),
        (_) => _diagnosePlayback(),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // The old Settings screen could save "Platform view" as the render
      // surface. That switch froze the player on the A21s, so drop the stale
      // value once; the media_kit texture is now the only surface.
      if (_settings.getPref<String>('player.renderView', 'Texture') !=
          'Texture') {
        _settings.resetPrefs(const <String>['player.renderView']);
      }
      _speed = PlayerSettings.defaultSpeed(_settings);
      unawaited(_prepareOrientation());
      unawaited(PlayerPlatform.setKeepScreenOn(
        PlayerSettings.keepScreenOn(_settings),
      ));
      unawaited(PlayerPlatform.volume().then((double? value) {
        if (value != null && mounted) setState(() => _volume = value);
      }));
      final List<PlaybackSource> sources = _sources;
      if (sources.isNotEmpty) {
        final String quality = PlayerSettings.defaultQuality(_settings);
        final String audio = _audioPreference;
        final String? wantedAudio = audio == 'Auto' ? null : audio;
        _selectedSource = widget.initialSourceIndex ??
            PlaybackSource.bestMatchIndex(
              sources,
              quality: quality == 'Auto' ? null : quality,
              audio: wantedAudio,
            );
        unawaited(_openResolvedSource(_selectedSource));
      } else if (widget.filePath != null) {
        _openFile(widget.filePath!);
      }
    });
  }

  /// Test hook: shows the playback chrome over a stub source without opening
  /// a real media_kit player. Used to verify lock/gesture gating in tests.
  @visibleForTesting
  void debugShowPlayerChrome(Player player) {
    _episodeSources = const <PlaybackSource>[
      PlaybackSource(url: 'preview://local', name: 'Preview'),
    ];
    _episodeTitle = 'Preview';
    _player = player;
    _loading = false;
    _error = null;
    _controls = true;
    _locked = false;
    _unlockVisible = false;
    setState(() {});
    _scheduleHide();
  }

  Future<void> _prepareOrientation() async {
    final String mode = PlayerSettings.orientation(_settings);
    switch (mode) {
      case 'Portrait':
        await SystemChrome.setPreferredOrientations(
          <DeviceOrientation>[DeviceOrientation.portraitUp],
        );
        break;
      case 'Landscape':
        await SystemChrome.setPreferredOrientations(
          <DeviceOrientation>[
            DeviceOrientation.landscapeLeft,
            DeviceOrientation.landscapeRight,
          ],
        );
        break;
      case 'Auto':
        await SystemChrome.setPreferredOrientations(
          <DeviceOrientation>[
            DeviceOrientation.portraitUp,
            DeviceOrientation.landscapeLeft,
            DeviceOrientation.landscapeRight,
          ],
        );
        break;
      case 'System':
      default:
        await SystemChrome.setPreferredOrientations(
          const <DeviceOrientation>[],
        );
        break;
    }
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  Future<void> _restoreSystemUi() async {
    await SystemChrome.setPreferredOrientations(
      const <DeviceOrientation>[],
    );
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await PlayerPlatform.setBrightness(-1);
    await PlayerPlatform.setKeepScreenOn(false);
    await PlayerPlatform.setVolumeKeysEnabled(false);
  }

  Future<void> _loadBattery() async {
    final int? level = await PlayerPlatform.batteryLevel();
    if (mounted) setState(() => _battery = level);
  }

  Future<void> _pickSubtitle() async {
    try {
      final PlatformFile? file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const <String>['srt', 'vtt'],
        dialogTitle: 'Choose subtitles',
      );
      if (file == null) return;
      final String raw = utf8.decode(
        await file.readAsBytes(),
        allowMalformed: true,
      );
      final List<SubtitleCue> cues = SubtitleParser.parse(raw);
      if (!mounted) return;
      setState(() {
        _cues
          ..clear()
          ..addAll(cues);
        _subtitleName = file.name;
      });
      _showHud(cues.isEmpty ? 'No subtitle cues found' : '${cues.length} cues');
    } on PlatformException {
      _showHud('Subtitle picker unavailable');
    } on UnimplementedError {
      _showHud('Subtitle picker unavailable');
    }
  }

  Future<void> _openFile(String path, {String? name, Duration? startAt}) async {
    await _openSource(
      name: name ?? path.split(Platform.pathSeparator).last,
      uri: path,
      startAt: startAt,
    );
    if (!mounted || _error != null) return;
    await _loadStoredSubtitles();
    unawaited(_primeSubtitles());
  }

  Future<void> _openResolvedSource(
    int index, {
    bool keepPosition = false,
    bool manual = true,
    bool checkResume = true,
  }) async {
    final List<PlaybackSource> sources = _sources;
    if (index < 0 || index >= sources.length) return;
    final PlaybackSource source = sources[index];
    if (manual) {
      _triedLinks.clear();
      _error = null;
    }
    _triedLinks.add(source.identity);
    final Duration? position =
        keepPosition ? (_player?.state.position ?? Duration.zero) : null;
    final Uri? uri = Uri.tryParse(source.url);
    if (uri == null || !uri.hasScheme) {
      _failCurrentSource();
      return;
    }
    _selectedSource = index;
    await _openSource(
      name: source.name,
      uri: source.url,
      headers: source.requestHeaders,
      startAt: position,
      keepSubtitles: keepPosition,
      checkResume: checkResume,
    );
    if (!mounted || _error != null) return;
    // A freshly opened file changes the content key, so refresh the saved
    // list before the sheet is opened again.
    unawaited(_loadStoredSubtitles());
    if (!keepPosition) {
      // Ingest every provider caption into the saved list, then auto-select an
      // English one when the source supplied it.
      unawaited(_primeSubtitles());
    } else {
      _showHud('Source · ${source.detailLabel}');
    }
  }

  Map<String, String> get _subtitleRequestHeaders =>
      _currentSource?.requestHeaders ?? widget.httpHeaders;

  Future<void> _primeSubtitles() async {
    final int token = ++_subtitlePrimeToken;
    final String contentKey = _subtitleContentKey;
    final List<PlaybackSubtitle> tracks = _tracks;
    final List<PlaybackSubtitle> providerTracks = <PlaybackSubtitle>[
      ...tracks,
      if (tracks.isEmpty && widget.subtitleUrl != null)
        PlaybackSubtitle(url: widget.subtitleUrl!),
    ];
    if (providerTracks.isNotEmpty) {
      // The viewer wants the provider's captions ready in Audio & subtitles
      // without loading a file. Cache all of them now; tapping one applies it
      // even if the signed CDN link has expired since.
      await cacheProviderSubtitles(
        subtitles: providerTracks,
        contentKey: contentKey,
        headers: _subtitleRequestHeaders,
        store: _subtitleStore,
      );
      if (!mounted || token != _subtitlePrimeToken) return;
      await _loadStoredSubtitles();
    }
    if (!mounted ||
        token != _subtitlePrimeToken ||
        _subtitleName != null ||
        _activeStoredId != null) {
      return;
    }

    if (tracks.isNotEmpty) {
      final int englishTrack = tracks.indexWhere(
        (PlaybackSubtitle track) => isEnglishSubtitle(track.lang),
      );
      if (englishTrack >= 0) {
        await _selectSubtitle(englishTrack);
        return;
      }
    }

    final StoredSubtitle? savedEnglish = _firstEnglishStored();
    if (savedEnglish != null) {
      await _loadStoredSubtitle(savedEnglish);
      return;
    }

    // Only ask OpenSubtitles when the source itself supplied nothing. The
    // result lands in the same list and is selected because it is English.
    if (tracks.isEmpty && widget.subtitleUrl == null) {
      await _autoFetchEnglishSubtitle(contentKey);
    }
  }

  StoredSubtitle? _firstEnglishStored() {
    for (final StoredSubtitle saved in _storedSubtitles) {
      if (isEnglishSubtitle(saved.language) ||
          isEnglishSubtitle(saved.label)) {
        return saved;
      }
    }
    return null;
  }

  StoredSubtitle? _savedProviderFor(String label) {
    final String dedupeKey = 'provider:${label.trim().toLowerCase()}';
    for (final StoredSubtitle saved in _storedSubtitles) {
      if (saved.dedupeKey == dedupeKey) return saved;
    }
    return null;
  }

  Future<void> _autoFetchEnglishSubtitle(String contentKey) async {
    if (!OpenSubtitlesCredentials.isConfigured(_settings)) return;
    if (!_autoSubtitleAttempts.add(contentKey)) return;
    final String query = _subtitleQuery.trim();
    if (query.isEmpty) return;
    final OpenSubtitlesClient client =
        OpenSubtitlesClient.fromSettings(_settings);
    try {
      final List<OpenSubtitleResult> results = await client.search(
        query,
        language: 'en',
        year: widget.entry?.title.year,
      );
      if (!mounted ||
          results.isEmpty ||
          contentKey != _subtitleContentKey) {
        return;
      }
      final OpenSubtitlePayload payload = await client.download(results.first);
      if (!mounted || contentKey != _subtitleContentKey) return;
      await _saveDownloadedSubtitle(payload, contentKey: contentKey);
      if (!mounted ||
          contentKey != _subtitleContentKey ||
          _subtitleName != null ||
          _activeStoredId != null) {
        return;
      }
      await _applyOpenSubtitle(
        payload,
        showControls: false,
        contentKey: contentKey,
      );
    } on OpenSubtitlesException {
      // Missing key or anonymous quota; the manual entry stays available.
    } catch (_) {
      // Auto subtitles are best-effort.
    }
  }

  Future<void> _selectSubtitle(int? index) async {
    if (!mounted) return;
    setState(() {
      _selectedSubtitle = index;
      _subtitleName = null;
      _activeStoredId = null;
      _cues.clear();
    });
    if (index == null || index < 0 || index >= _tracks.length) return;
    final PlaybackSubtitle subtitle = _tracks[index];
    final StoredSubtitle? saved = _savedProviderFor(subtitle.label);
    if (saved != null) {
      await _loadStoredSubtitle(saved, trackIndex: index);
      return;
    }
    await _loadRemoteSubtitle(
      subtitle.url,
      label: subtitle.label,
      language: subtitle.lang,
    );
  }

  Future<void> _loadRemoteSubtitle(
    String url, {
    String? label,
    String? language,
  }) async {
    try {
      final String? raw = await fetchSubtitleFile(
        url,
        headers: _subtitleRequestHeaders,
      );
      if (raw == null || !mounted) return;
      final List<SubtitleCue> cues = SubtitleParser.parse(raw);
      if (cues.isEmpty) return;
      final String trackLabel = label ?? 'Extension subtitle';
      setState(() {
        _cues
          ..clear()
          ..addAll(cues);
        _subtitleName = trackLabel;
        _activeStoredId = null;
      });
      _showHud('${cues.length} subtitle cues');
      // The provider already supplied this caption with the stream, so keep
      // it in the subtitle list even when the track URL later expires.
      // Dedupe by label, not URL: provider CDN links carry expiring tokens.
      final StoredSubtitle? saved = await _subtitleStore.save(
        contentKey: _subtitleContentKey,
        label: 'Provider · $trackLabel',
        language: language ?? '',
        text: raw,
        dedupeKey: 'provider:${trackLabel.toLowerCase()}',
        source: 'provider',
      );
      if (mounted && saved != null) {
        setState(() => _activeStoredId = saved.id);
      }
      await _loadStoredSubtitles();
    } catch (_) {
      // Subtitles are best-effort; playback continues without them.
    }
  }

  Future<void> _loadStoredSubtitles() async {
    try {
      final List<StoredSubtitle> entries =
          await _subtitleStore.list(_subtitleContentKey);
      if (!mounted) return;
      setState(() => _storedSubtitles = entries);
    } catch (_) {
      // Storage is optional; an empty list keeps the sheet usable.
    }
  }

  Future<void> _saveDownloadedSubtitle(
    OpenSubtitlePayload payload, {
    String? contentKey,
  }) async {
    try {
      await _subtitleStore.save(
        contentKey: contentKey ?? _subtitleContentKey,
        label: 'OpenSubtitles · ${payload.label}',
        language: payload.language,
        text: payload.text,
        dedupeKey: payload.dedupeKey,
        source: 'opensubtitles',
      );
      await _loadStoredSubtitles();
    } catch (_) {
      // The download still applies even if saving to disk fails.
    }
  }

  Future<void> _applyOpenSubtitle(
    OpenSubtitlePayload payload, {
    bool showControls = true,
    String? contentKey,
  }) async {
    final List<SubtitleCue> cues = SubtitleParser.parse(payload.text);
    if (cues.isEmpty) {
      _showHud('No subtitle cues found');
      return;
    }
    final List<StoredSubtitle> entries =
        await _subtitleStore.list(contentKey ?? _subtitleContentKey);
    String? activeId;
    if (payload.dedupeKey.isNotEmpty) {
      for (final StoredSubtitle entry in entries) {
        if (entry.dedupeKey == payload.dedupeKey) activeId = entry.id;
      }
    }
    if (!mounted) return;
    setState(() {
      _cues
        ..clear()
        ..addAll(cues);
      _subtitleName = payload.label;
      _selectedSubtitle = null;
      _storedSubtitles = entries;
      _activeStoredId = activeId;
    });
    _showHud('${cues.length} subtitle cues');
    if (showControls) _showControls();
  }

  Future<void> _loadStoredSubtitle(
    StoredSubtitle subtitle, {
    int? trackIndex,
  }) async {
    final String? raw = await _subtitleStore.read(subtitle);
    if (!mounted) return;
    if (raw == null || raw.trim().isEmpty) {
      _showHud('Saved subtitle file is missing');
      await _subtitleStore.delete(subtitle);
      await _loadStoredSubtitles();
      return;
    }
    final List<SubtitleCue> cues = SubtitleParser.parse(raw);
    if (cues.isEmpty) {
      _showHud('No subtitle cues found');
      return;
    }
    setState(() {
      _cues
        ..clear()
        ..addAll(cues);
      _subtitleName = subtitle.label;
      _selectedSubtitle = trackIndex;
      _activeStoredId = subtitle.id;
    });
    _showHud('${cues.length} subtitle cues');
    _showControls();
  }

  Future<Player?> _ensurePlayer() async {
    final Player? existing = _player;
    if (existing != null) return existing;
    final Player player = Player(
      configuration: const PlayerConfiguration(
        title: 'MOVEXA',
        bufferSize: 150 * 1024 * 1024,
        logLevel: MPVLogLevel.error,
      ),
    );
    final VideoController video = VideoController(
      player,
      configuration: VideoControllerConfiguration(
        vo: 'gpu',
        hwdec: PlayerSettings.decoderMpv(PlayerSettings.decoder(_settings)),
      ),
    );
    _player = player;
    _videoController = video;
    _bindPlayer(player);
    await _configureMpv(player);
    await _applyAiUpscale(
      PlayerSettings.aiUpscale(_settings),
      announce: false,
    );
    return player;
  }

  /// Applies the buffering and reconnect tuning from the player brief. Copy
  /// hardware decode is required so libmpv can feed Anime4K shaders; the
  /// texture surface stays separate from mpv's own output.
  Future<void> _configureMpv(Player player) async {
    final PlatformPlayer? platform = player.platform;
    if (platform is! NativePlayer) return;
    const Map<String, String> properties = <String, String>{
      'cache': 'yes',
      'cache-secs': '60',
      'demuxer-max-bytes': '157286400',
      'demuxer-max-back-bytes': '78643200',
      'demuxer-readahead-secs': '30',
      'stream-lavf-o': 'reconnect=1,reconnect_streamed=1,reconnect_delay_max=5',
      'sub-auto': 'no',
      'sub-visibility': 'no',
    };
    for (final MapEntry<String, String> entry in properties.entries) {
      try {
        await platform.setProperty(entry.key, entry.value);
      } catch (_) {
        // A property this libmpv build rejects must not stop playback.
      }
    }
  }

  /// Sets libmpv's `alang` before opening a link so the container's preferred
  /// track is already the wanted language when tracks first appear.
  Future<void> _applyAudioLanguageOption(Player player, String? language) async {
    final PlatformPlayer? platform = player.platform;
    if (platform is! NativePlayer) return;
    final String? code = audioIsoCode(language);
    try {
      if (code != null) {
        await platform.setProperty('alang', code);
        _mpvAlangApplied = true;
      } else if (_mpvAlangApplied) {
        await platform.setProperty('alang', '');
        _mpvAlangApplied = false;
      }
    } catch (_) {
      // Older libmpv builds without `alang` still get track matching below.
    }
  }

  /// Selects the embedded audio track matching the download/player language.
  /// This is what keeps a Hindi download from playing its original audio.
  Future<void> _applyPreferredAudioTrack(Player player) async {
    final String wanted = _audioPreference;
    try {
      final AudioTrack? match = pickAudioTrack(
        player.state.tracks.audio,
        wanted,
      );
      if (match == null) return;
      if (player.state.track.audio.id != match.id) {
        await player.setAudioTrack(match);
      }
    } catch (_) {
      // Embedded track selection is best-effort and must never fail playback.
    }
  }

  Future<void> _selectEmbeddedAudioTrack(AudioTrack track, String label) async {
    final Player? player = _player;
    if (player == null) return;
    try {
      await player.setAudioTrack(track);
      _manualAudioChoice = audioLanguageNames(label).isNotEmpty
          ? label
          : (track.language ?? label);
      _showHud('Audio · $label');
    } catch (_) {
      _showHud('Audio track unavailable');
    }
  }

  /// Switches the libmpv hardware decoder while playback is running. mpv
  /// reinitialises the video chain on the next frame; if this build rejects
  /// the property, the choice still applies from the next video onwards.
  Future<void> _applyDecoder(PlayerDecoder mode) async {
    final Player? player = _player;
    if (player != null) {
      try {
        final PlatformPlayer? platform = player.platform;
        if (platform is NativePlayer) {
          await platform.setProperty('hwdec', PlayerSettings.decoderMpv(mode));
        }
        _showHud('Decoder · ${PlayerSettings.decoderLabel(mode)}');
        return;
      } catch (_) {
        // Fall through to the restart hint.
      }
    }
    _showHud('Decoder · ${PlayerSettings.decoderLabel(mode)} on next video');
  }

  Future<void> _applyAiUpscale(
    PlayerAiUpscale mode, {
    bool announce = true,
  }) async {
    final Player? player = _player;
    if (player == null) return;
    try {
      final List<String> paths = await Anime4kShaders.pathsFor(mode);
      final PlatformPlayer? platform = player.platform;
      if (platform is NativePlayer) {
        await platform.setProperty(
          'glsl-shaders',
          paths.join(Anime4kShaders.separator()),
        );
      }
      if (announce) {
        _showHud(switch (mode) {
          PlayerAiUpscale.off => 'AI enhancer off',
          PlayerAiUpscale.fast => 'AI enhancer · Fast',
          PlayerAiUpscale.quality => 'AI enhancer · High quality',
        });
      }
    } catch (_) {
      if (announce) _showHud('AI enhancer unavailable');
    }
  }

  void _bindPlayer(Player player) {
    _subscriptions.add(player.stream.position.listen((Duration _) {
      _publish();
      final DateTime now = DateTime.now();
      if (now.difference(_lastSave) > const Duration(seconds: 5)) {
        _lastSave = now;
        _saveProgress();
      }
    }));
    for (final Stream<dynamic> stream in <Stream<dynamic>>[
      player.stream.duration,
      player.stream.buffering,
      player.stream.playing,
      player.stream.width,
      player.stream.height,
    ]) {
      _subscriptions.add(stream.listen((dynamic _) {
        _completeLoadIfReady();
        _publish(force: true);
      }));
    }
    _subscriptions.add(player.stream.error.listen((String _) {
      if (!mounted || _error != null) return;
      _failCurrentSource();
    }));
    _subscriptions.add(player.stream.completed.listen((bool completed) {
      if (!completed || !mounted || _endHandled) return;
      _endHandled = true;
      _handleEnd();
    }));
  }

  bool _isLoaded(Player player) {
    final PlayerState state = player.state;
    return state.duration > Duration.zero ||
        (state.width != null && state.width! > 0 && state.height != null);
  }

  void _completeLoadIfReady() {
    final Player? player = _player;
    final Completer<void>? waiter = _loadWaiter;
    if (player == null || waiter == null || waiter.isCompleted) return;
    if (_isLoaded(player)) waiter.complete();
  }

  Future<void> _waitForLoad() {
    final Player? player = _player;
    final Completer<void>? waiter = _loadWaiter;
    if (player == null || waiter == null) return Future<void>.value();
    if (_isLoaded(player)) return Future<void>.value();
    _completeLoadIfReady();
    return waiter.future.timeout(const Duration(seconds: 25));
  }

  /// Copies libmpv's state into the throttled UI notifier. Position events
  /// arrive far faster than the controls need, so they are rate-limited unless
  /// a caller forces a refresh after play, pause, seek or a source change.
  void _publish({bool force = false}) {
    final Player? player = _player;
    if (player == null || !mounted || _disposed) return;
    final DateTime now = DateTime.now();
    if (!force &&
        now.difference(_lastFrame) < const Duration(milliseconds: 120)) {
      return;
    }
    _lastFrame = now;
    final PlayerState state = player.state;
    final Size size = Size(
      (state.width ?? 0).toDouble(),
      (state.height ?? 0).toDouble(),
    );
    if (size != _videoSize.value) _videoSize.value = size;
    _uiValue.value = PlayerSnapshot(
      isInitialized: _isLoaded(player),
      isBuffering: state.buffering,
      isPlaying: state.playing,
      position: state.position,
      duration: state.duration,
      size: size,
    );
  }

  /// Pushes the current player state immediately. Used after play/pause, seek
  /// and source changes so the small controls do not wait for the next tick.
  void _syncUi() => _publish(force: true);

  /// Profile-mode stall trace. A frozen picture can mean three very different
  /// things: the demuxer stopped receiving data, the decoder stopped emitting
  /// frames, or the Flutter UI isolate itself is blocked. Position heartbeats
  /// separate the first (position stops) from the third (logs stop), and the
  /// mpv property dump names the demuxer/decoder state at the moment it stalls.
  void _diagnosePlayback() {
    final Player? player = _player;
    if (player == null || !mounted || _disposed) return;
    if (!_isLoaded(player)) return;
    final PlayerState state = player.state;
    final DateTime now = DateTime.now();
    _diagnoseTicks++;
    final bool advanced = state.position != _diagnosePosition;
    if (advanced) {
      _diagnosePosition = state.position;
      _diagnoseAt = now;
      _diagnoseStallLogged = false;
    }
    final int stalled = now.difference(_diagnoseAt).inSeconds;
    final bool stalledNow =
        !advanced && state.playing && !state.buffering && !state.completed;
    if (_diagnoseTicks % 3 == 0 || stalledNow) {
      debugPrint(
        'MOVEXA_TICK pos=${state.position.inMilliseconds} '
        'playing=${state.playing} buffering=${state.buffering} '
        'stalled=${stalled}s source=${_currentSource?.name ?? '-'}',
      );
    }
    if (stalledNow && !_diagnoseStallLogged && stalled >= 5) {
      _diagnoseStallLogged = true;
      unawaited(_logMpvDiagnostics(player));
    }
  }

  Future<void> _logMpvDiagnostics(Player player) async {
    final PlatformPlayer? platform = player.platform;
    if (platform is! NativePlayer) return;
    const List<String> keys = <String>[
      'cache-buffering-state',
      'demuxer-cache-duration',
      'demuxer-cache-idle',
      'estimated-vf-fps',
      'decoder-frame-drop-count',
      'vo-drop-frame-count',
      'mistimed-frame-count',
      'hwdec-current',
    ];
    for (final String key in keys) {
      try {
        final String value = await platform.getProperty(key);
        debugPrint('MOVEXA_MPV $key=$value');
      } catch (_) {
        // A property this libmpv build lacks is not itself a fault.
      }
    }
  }

  Future<void> _openSource({
    required String name,
    required String uri,
    Map<String, String>? headers,
    Duration? startAt,
    bool keepSubtitles = false,
    bool checkResume = true,
  }) async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
      _resumeChecked = startAt != null || !checkResume;
      _endHandled = false;
      if (!keepSubtitles) {
        _cues.clear();
        _subtitleName = null;
        _activeStoredId = null;
      }
      _fileName = name;
    });
    _lastSave = DateTime.now();
    final int token = ++_openToken;
    _loadWaiter = Completer<void>();
    try {
      final Player? player = await _ensurePlayer();
      if (player == null) throw StateError('Player unavailable');
      await _applyAudioLanguageOption(player, _audioPreference);
      await player.open(
        Media(
          uri,
          httpHeaders: (headers == null || headers.isEmpty) ? null : headers,
        ),
        play: false,
      );
      await _waitForLoad();
      if (!mounted || token != _openToken) return;
      await _applyPreferredAudioTrack(player);
      debugPrint(
        'MOVEXA_PLAY uri=$uri '
        'decoded=${player.state.width}x${player.state.height} '
        'duration=${player.state.duration.inSeconds}s',
      );
      await player.setRate(_speed);
      setState(() => _loading = false);
      _syncUi();
      // Read the saved position before the first position update can overwrite
      // it, and keep playback paused while the resume prompt is open. A source
      // switch supplies [startAt] and never prompts.
      if (startAt != null) {
        final Duration duration = player.state.duration;
        if (startAt > Duration.zero &&
            (duration <= Duration.zero || startAt < duration)) {
          await player.seek(startAt);
        }
      } else {
        await _maybeResume(player);
      }
      if (!mounted || token != _openToken) return;
      await player.play();
      _syncUi();
      _scheduleHide();
    } catch (_) {
      if (!mounted || token != _openToken) return;
      _loadWaiter = null;
      _failCurrentSource();
    }
  }

  /// Moves playback to the next mirror after a link fails.
  ///
  /// Extensions return several mirrors for the same episode and some of them
  /// expire, return 4xx or disagree with the player. Trying the ladder in order
  /// is what makes an episode tap play without the viewer opening Sources; the
  /// error page only appears when every link has been tried.
  void _failCurrentSource() {
    if (!mounted) return;
    final PlaybackSource? source = _currentSource;
    if (source != null) _triedLinks.add(source.identity);
    if (_fallbackQueued) return;
    final int next = PlaybackSource.firstUntriedIndex(_sources, _triedLinks);
    if (next < 0) {
      setState(() {
        _loading = false;
        _error = _sources.isEmpty
            ? 'This file could not be opened. Pick another local video.'
            : _sources.length > 1
                ? 'All ${_sources.length} links from this source failed. Pick '
                    'another source on the title page.'
                : 'This stream could not be played. Pick another source on '
                    'the title page.';
      });
      return;
    }
    _fallbackQueued = true;
    final String label = _sources[next].qualityLabel;
    _showHud('${source?.qualityLabel ?? 'This link'} failed — trying $label');
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      _fallbackQueued = false;
      await _openResolvedSource(
        next,
        keepPosition: true,
        manual: false,
      );
    });
  }

  /// The next video in the same title. Detail launches and source searches
  /// both pass the full episode list, so auto-next can swap the ladder in
  /// place even when the caller did not hand the player a route callback.
  PlayerEpisode? get _nextEpisode {
    final List<PlayerEpisode> episodes = widget.episodes;
    final int? current = _currentEpisode;
    if (current == null || episodes.length < 2) return null;
    for (int index = 0; index < episodes.length - 1; index++) {
      if (episodes[index].number == current) return episodes[index + 1];
    }
    return null;
  }

  bool get _canAutoAdvance =>
      widget.onNextEpisode != null ||
      (_nextEpisode != null && widget.onLoadEpisode != null);

  String get _nextEpisodeLabel =>
      _nextEpisode?.name ?? widget.nextEpisodeTitle ?? 'Next episode';

  void _handleEnd() {
    if (_sleepAtEnd) {
      _sleepAtEnd = false;
      _sleepAt = null;
      _showHud('Sleep timer · playback stopped');
      return;
    }
    if (!PlayerSettings.autoplayNext(_settings) || !_canAutoAdvance) {
      return;
    }
    final String label = 'Next · $_nextEpisodeLabel';
    if (!PlayerSettings.nextEpisodePopup(_settings)) {
      _showHud(label);
      _startNext();
      return;
    }
    _nextTimer?.cancel();
    _hideTimer?.cancel();
    setState(() {
      _nextPending = true;
      _nextCountdown = PlayerSettings.nextEpisodeCountdown(_settings);
      _controls = true;
    });
    _nextTimer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted || !_nextPending) {
        timer.cancel();
        return;
      }
      if (_nextCountdown <= 1) {
        timer.cancel();
        _startNext();
      } else {
        setState(() => _nextCountdown -= 1);
      }
    });
  }

  void _startNext() {
    _nextTimer?.cancel();
    if (_nextPending) {
      setState(() => _nextPending = false);
    }
    final PlayerEpisode? episode = _nextEpisode;
    if (episode != null && widget.onLoadEpisode != null) {
      unawaited(_switchEpisode(episode.number));
      return;
    }
    final VoidCallback? next = widget.onNextEpisode;
    if (next != null) {
      _showHud('Loading next episode…');
      next();
      return;
    }
    _showHud('No next episode');
  }

  void _cancelNext() {
    _nextTimer?.cancel();
    setState(() {
      _nextPending = false;
      _nextCountdown = 0;
    });
    _showHud('Autoplay cancelled');
  }

  String _resumeKey() {
    final String id = widget.entry?.id ?? widget.title ?? _fileName ?? 'local';
    // An episodic source reuses one catalogue entry for every episode, so the
    // entry id alone would make S3E1 resume at S1E1's timestamp. The player
    // title already names the episode; keep single videos on the old key so
    // existing resume positions survive.
    final String? title = widget.title?.trim();
    final String suffix =
        widget.episodes.length > 1 && title != null && title.isNotEmpty
            ? '.${Uri.encodeComponent(title)}'
            : '';
    return 'player.resume.${Uri.encodeComponent(id)}$suffix';
  }

  Future<void> _maybeResume(Player player) async {
    if (_resumeChecked) return;
    _resumeChecked = true;
    final int millis = _settings.getPref<int>(_resumeKey(), 0);
    if (millis <= 5000) return;
    final Duration saved = Duration(milliseconds: millis);
    final Duration duration = player.state.duration;
    if (saved >= duration - const Duration(seconds: 10)) return;
    if (PlayerSettings.resumePrompt(_settings) && mounted) {
      final bool resume = await showDialog<bool>(
            context: context,
            builder: (BuildContext context) => AlertDialog(
              title: const Text('Resume playback?'),
              content: Text(
                'Continue from ${SubtitleParser.format(saved)}?',
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Start over'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Resume'),
                ),
              ],
            ),
          ) ??
          false;
      if (!mounted) return;
      if (resume) {
        await player.seek(saved);
      } else {
        _settings.setPrefIntQuiet(_resumeKey(), 0);
      }
      return;
    }
    await player.seek(saved);
  }

  void _saveProgress({bool finalSave = false}) {
    if (!_resumeChecked) return;
    final Player? player = _player;
    if (player == null || !_isLoaded(player)) return;
    final Duration position = player.state.position;
    final Duration duration = player.state.duration;
    if (duration <= Duration.zero) return;
    _settings.setPrefIntQuiet(_resumeKey(), position.inMilliseconds);
    if (widget.entry == null || !finalSave) return;
    final double percent = (position.inMilliseconds / duration.inMilliseconds)
        .clamp(0.0, 1.0)
        .toDouble();
    _settings.recordProgress(
      titleId: widget.entry!.id,
      contentType: widget.entry!.contentType,
      unit: widget.title?.trim().isNotEmpty == true
          ? widget.title!.trim()
          : 'Episode 1 · local file',
      percent: percent,
      positionSeconds: position.inSeconds,
    );
  }

  void _togglePlay() {
    final Player? player = _player;
    if (player == null) return;
    if (player.state.playing) {
      unawaited(player.pause());
      _saveProgress(finalSave: true);
      _showControls();
    } else {
      if (player.state.position >= player.state.duration) {
        unawaited(player.seek(Duration.zero));
      }
      unawaited(player.play());
      _scheduleHide();
    }
    _syncUi();
  }

  void _seekRelative(int seconds) {
    final Player? player = _player;
    if (player == null) return;
    final Duration target = player.state.position + Duration(seconds: seconds);
    final Duration clamped = target < Duration.zero
        ? Duration.zero
        : target > player.state.duration
            ? player.state.duration
            : target;
    unawaited(player.seek(clamped));
    _showHud('${seconds > 0 ? '+' : ''}$seconds s · '
        '${SubtitleParser.format(clamped)}');
    _showControls();
  }

  void _showControls() {
    if (!mounted) return;
    setState(() => _controls = true);
    _scheduleHide();
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    if (_locked) return;
    final Duration? hide = PlayerSettings.controlsHide(_settings);
    if (hide == null) return;
    _hideTimer = Timer(hide, () {
      if (!mounted) return;
      final Player? player = _player;
      if (player == null || !player.state.playing) return;
      setState(() => _controls = false);
    });
  }

  /// A tap toggles the visible overlay: the first tap shows the controls (or
  /// the unlock button while locked) and starts the auto-hide countdown; the
  /// next tap hides them immediately instead of waiting for the timer.
  void _handleSurfaceTap() {
    if (_locked) {
      if (_unlockVisible) {
        _hideUnlockNow();
      } else {
        _showUnlockButton();
      }
      return;
    }
    if (_controls) {
      _hideControlsNow();
    } else {
      _showControls();
    }
  }

  void _hideControlsNow() {
    _hideTimer?.cancel();
    if (!mounted || !_controls) return;
    setState(() => _controls = false);
  }

  void _hideUnlockNow() {
    _unlockTimer?.cancel();
    if (!mounted || !_unlockVisible) return;
    setState(() => _unlockVisible = false);
  }

  void _lockControls() {
    setState(() {
      _locked = true;
      _controls = false;
      _unlockVisible = true;
    });
    _hideTimer?.cancel();
    _scheduleUnlockHide();
  }

  /// While locked, tapping the picture briefly surfaces the unlock button.
  void _showUnlockButton() {
    if (!mounted || !_locked) return;
    if (!_unlockVisible) {
      setState(() => _unlockVisible = true);
    }
    _scheduleUnlockHide();
  }

  void _scheduleUnlockHide() {
    _unlockTimer?.cancel();
    final Duration? hide = PlayerSettings.controlsHide(_settings);
    if (hide == null) return;
    _unlockTimer = Timer(hide, () {
      if (!mounted || !_locked) return;
      setState(() => _unlockVisible = false);
    });
  }

  void _unlockControls() {
    _unlockTimer?.cancel();
    setState(() {
      _locked = false;
      _unlockVisible = false;
      _controls = true;
    });
    _scheduleHide();
  }

  void _showHud(String text) {
    _hudTimer?.cancel();
    _hudValue.value = text;
    _hudTimer = Timer(const Duration(milliseconds: 1000), () {
      if (mounted) _hudValue.value = null;
    });
  }

  void _onVerticalDrag(DragUpdateDetails details, double width) {
    if (!PlayerSettings.gestures(_settings) || _locked) return;
    final double delta = -details.delta.dy / 260;
    if (details.localPosition.dx < width / 2) {
      final double sensitivity =
          PlayerSettings.brightnessSensitivity(_settings);
      _brightness = (_brightness + delta * sensitivity).clamp(0.05, 1.0);
      unawaited(PlayerPlatform.setBrightness(_brightness));
      _showHud('Brightness ${(_brightness * 100).round()}%');
    } else {
      final double sensitivity = PlayerSettings.volumeSensitivity(_settings);
      _volume = (_volume + delta * sensitivity).clamp(0.0, 1.0);
      unawaited(PlayerPlatform.setVolume(_volume));
      _showHud('Volume ${(_volume * 100).round()}%');
    }
  }

  void _onHorizontalDrag(DragUpdateDetails details) {
    if (!PlayerSettings.gestures(_settings) ||
        !PlayerSettings.swipeSeek(_settings) ||
        _locked) {
      return;
    }
    final Player? player = _player;
    if (player == null || !_isLoaded(player)) return;
    final Duration duration = player.state.duration;
    final Duration delta = Duration(
      milliseconds: (details.delta.dx * 90).round(),
    );
    final Duration base = _dragTarget ?? player.state.position;
    Duration target = base + delta;
    if (target < Duration.zero) target = Duration.zero;
    if (target > duration) target = duration;
    _dragTarget = target;
    _showHud(SubtitleParser.format(target));
  }

  void _endHorizontalDrag() {
    final Duration? target = _dragTarget;
    _dragTarget = null;
    if (target == null) return;
    unawaited(_player?.seek(target));
  }

  void _onDoubleTap(TapDownDetails details) {
    if (!PlayerSettings.gestures(_settings) || _locked) return;
    final double width = MediaQuery.sizeOf(context).width;
    final int step = PlayerSettings.seekSeconds(_settings);
    if (details.localPosition.dx < width * 0.4) {
      _seekRelative(-step);
    } else if (details.localPosition.dx > width * 0.6) {
      _seekRelative(step);
    } else {
      _togglePlay();
    }
  }

  void _startLongPress() {
    if (!PlayerSettings.gestures(_settings) ||
        !PlayerSettings.holdSpeed(_settings) ||
        _locked) {
      return;
    }
    final Player? player = _player;
    if (player == null || !player.state.playing) return;
    _preLongSpeed = player.state.rate;
    unawaited(player.setRate(2));
    _showHud('2× speed');
  }

  void _endLongPress() {
    final double? previous = _preLongSpeed;
    _preLongSpeed = null;
    if (previous == null) return;
    unawaited(_player?.setRate(previous));
    _showHud(PlayerSettings.speedLabel(previous));
  }

  void _cycleAspect() {
    const List<String> modes = <String>[
      'Fit',
      'Fill',
      'Stretch',
      '16:9',
      '4:3'
    ];
    final String current = _settings.getPref<String>('player.aspect', 'Fit');
    final int index = modes.indexOf(current);
    final String next = modes[(index + 1) % modes.length];
    _settings.setPrefString('player.aspect', next);
    _showHud(next);
    _showControls();
  }

  Future<void> _openSpeedSheet() async {
    final List<double> options = PlayerSettings.speedOptions(_settings);
    final double? selected = await _showPlayerSheet<double>(
      child: SafeArea(
        top: false,
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: AppSpacing.x4),
          children: <Widget>[
            _sheetHeading('Playback speed', subtitle: 'Applied immediately'),
            for (final double value in options)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading: Icon(
                  value == _speed
                      ? Icons.check_circle_rounded
                      : Icons.speed_rounded,
                  color: value == _speed ? AppColors.accent : Colors.white38,
                  size: 21,
                ),
                title: Text(
                  PlayerSettings.speedLabel(value),
                  style: TextStyle(
                    color: value == _speed ? Colors.white : Colors.white70,
                    fontSize: 13.5,
                    fontWeight:
                        value == _speed ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                onTap: () => Navigator.of(context).pop(value),
              ),
          ],
        ),
      ),
    );
    if (selected == null) return;
    _speed = selected;
    await _player?.setRate(selected);
    _syncUi();
    if (mounted) setState(() {});
  }

  Future<void> _switchSource(int index) async {
    if (index == _selectedSource) return;
    await _openResolvedSource(index, keepPosition: true);
  }

  Future<void> _openSourcesSheet() async {
    final List<PlaybackSource> sources = _sources;
    if (sources.isEmpty) return;
    final int? selected = await _showPlayerSheet<int>(
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.72,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: AppSpacing.x4),
            children: <Widget>[
              _sheetHeading(
                'Sources',
                subtitle: '${sources.length} mirrors in this ladder',
              ),
              for (int index = 0; index < sources.length; index++)
                ListTile(
                  key: ValueKey<String>('player-source-$index'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  leading: Icon(
                    index == _selectedSource
                        ? Icons.check_circle_rounded
                        : Icons.play_circle_outline_rounded,
                    color: index == _selectedSource
                        ? AppColors.accent
                        : Colors.white38,
                    size: 21,
                  ),
                  title: Text(
                    sources[index].detailLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    sources[index].name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 11,
                    ),
                  ),
                  onTap: () => Navigator.of(context).pop(index),
                ),
            ],
          ),
        ),
      ),
    );
    if (selected == null || !mounted) return;
    await _switchSource(selected);
  }

  Future<void> _openQualitySheet() async {
    final List<PlaybackSource> sources = _sources;
    if (sources.isEmpty) return;
    final List<String> ladder = PlaybackSource.qualityLadder(sources);
    final String? selected = await _showPlayerSheet<String>(
      child: SafeArea(
        top: false,
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: AppSpacing.x4),
          children: <Widget>[
            _sheetHeading(
              'Quality',
            ),
            ListTile(
              key: const ValueKey<String>('player-quality-auto'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              leading: const Icon(
                Icons.auto_awesome_mosaic_outlined,
                color: Colors.white54,
                size: 21,
              ),
              title: const Text(
                'Auto',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () => Navigator.of(context).pop('Auto'),
            ),
            for (final String quality in ladder)
              ListTile(
                key: ValueKey<String>('player-quality-$quality'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading: Icon(
                  _currentSource?.qualityLabel == quality
                      ? Icons.check_circle_rounded
                      : Icons.high_quality_rounded,
                  color: _currentSource?.qualityLabel == quality
                      ? AppColors.accent
                      : Colors.white38,
                  size: 21,
                ),
                title: Text(
                  PlaybackSource.qualityDisplay(quality),
                  style: TextStyle(
                    color: _currentSource?.qualityLabel == quality
                        ? Colors.white
                        : Colors.white70,
                    fontSize: 13.5,
                    fontWeight: _currentSource?.qualityLabel == quality
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
                trailing: PlaybackSource.heightOf(quality) != null &&
                        PlaybackSource.heightOf(quality)! >= 2000
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'UHD',
                          style: TextStyle(
                            color: AppColors.accent,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                      )
                    : null,
                onTap: () => Navigator.of(context).pop(quality),
              ),
          ],
        ),
      ),
    );
    if (selected == null || !mounted) return;
    final String? audio = _currentSource?.audioLabel;
    final int index = PlaybackSource.bestMatchIndex(
      sources,
      quality: selected == 'Auto' ? null : selected,
      audio: audio,
    );
    if (index >= 0) await _switchSource(index);
  }

  Future<T?> _showPlayerSheet<T>({required Widget child}) {
    return showModalBottomSheet<T>(
      context: context,
      backgroundColor: const Color(0xFF121217),
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => child,
    );
  }

  /// Closes the current player sheet and opens [action] after its exit
  /// animation. Opening a second modal in the same tap used to pop the player
  /// route on the A21s; waiting one frame keeps the player alive.
  void _afterSheetClosed(
    BuildContext sheetContext,
    Future<void> Function() action,
  ) {
    Navigator.of(sheetContext).pop();
    Future<void>.delayed(const Duration(milliseconds: 320), () {
      if (mounted) unawaited(action());
    });
  }

  Future<void> _openAiUpscaleSheet() async {
    final PlayerAiUpscale current = PlayerSettings.aiUpscale(_settings);
    final PlayerAiUpscale? selected = await _showPlayerSheet<PlayerAiUpscale>(
      child: SafeArea(
        top: false,
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: AppSpacing.x4),
          children: <Widget>[
            _sheetHeading(
              'AI 4K Enhancer',
              subtitle: 'Bundled Anime4K shaders · applied live by libmpv',
            ),
            for (final PlayerAiUpscale mode in PlayerAiUpscale.values)
              ListTile(
                key: ValueKey<String>('player-ai-upscale-${mode.name}'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading: Icon(
                  mode == PlayerAiUpscale.off
                      ? Icons.hide_image_outlined
                      : Icons.auto_awesome_rounded,
                  color: mode == current ? AppColors.accent : Colors.white54,
                  size: 21,
                ),
                title: Text(
                  switch (mode) {
                    PlayerAiUpscale.off => 'Off',
                    PlayerAiUpscale.fast => 'Mode A · Fast',
                    PlayerAiUpscale.quality => 'Mode B · High quality',
                  },
                  style: TextStyle(
                    color: mode == current ? Colors.white : Colors.white70,
                    fontSize: 13.5,
                    fontWeight:
                        mode == current ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                subtitle: Text(
                  switch (mode) {
                    PlayerAiUpscale.off =>
                      'Untouched source · lowest battery use',
                    PlayerAiUpscale.fast =>
                      '1080p→4K CNN-M chain · best balance',
                    PlayerAiUpscale.quality =>
                      'Soft restore + VL upscale · heavy on this GPU',
                  },
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.4),
                    fontSize: 11,
                  ),
                ),
                trailing: mode == current
                    ? const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.accent,
                        size: 21,
                      )
                    : null,
                onTap: () => Navigator.of(context).pop(mode),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
              child: Text(
                'Mode B runs two large neural passes on the GPU. If the '
                'picture stutters, switch to Mode A or Off. The shader chain '
                'can change without interrupting playback.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.38),
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (!mounted || selected == null) return;
    _settings.setPrefString(
      'player.aiUpscale',
      PlayerSettings.aiUpscaleStored(selected),
    );
    await _applyAiUpscale(selected);
    if (mounted) setState(() {});
  }

  Future<void> _openDecoderSheet() async {
    final PlayerDecoder current = PlayerSettings.decoder(_settings);
    final PlayerDecoder? selected = await _showPlayerSheet<PlayerDecoder>(
      child: SafeArea(
        top: false,
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: AppSpacing.x4),
          children: <Widget>[
            _sheetHeading(
              'Decoder',
              subtitle: 'MX Player-style backend · switches without leaving '
                  'playback',
            ),
            for (final PlayerDecoder mode in PlayerDecoder.values)
              ListTile(
                key: ValueKey<String>('player-decoder-${mode.name}'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading: Icon(
                  mode == current
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: mode == current ? AppColors.accent : Colors.white54,
                  size: 21,
                ),
                title: Text(
                  PlayerSettings.decoderLabel(mode),
                  style: TextStyle(
                    color: mode == current ? Colors.white : Colors.white70,
                    fontSize: 13.5,
                    fontWeight:
                        mode == current ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                subtitle: Text(
                  PlayerSettings.decoderDescription(mode),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.4),
                    fontSize: 11,
                  ),
                ),
                trailing: mode == current
                    ? const Icon(
                        Icons.check_rounded,
                        color: AppColors.accent,
                        size: 21,
                      )
                    : null,
                onTap: () => Navigator.of(context).pop(mode),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
              child: Text(
                'If the picture freezes or stays black, try another decoder. '
                'SW is the most compatible but uses the most battery; HW+ is '
                'the fastest but some phones show a black texture with it.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.38),
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (!mounted || selected == null) return;
    _settings.setPrefString(
      'player.decoder',
      PlayerSettings.decoderLabel(selected),
    );
    await _applyDecoder(selected);
    if (mounted) setState(() {});
  }

  Future<void> _openOpenSubtitlesSheet() async {
    final OpenSubtitlePayload? payload =
        await showModalBottomSheet<OpenSubtitlePayload>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (_) => OpenSubtitlesSheet(
        initialQuery: _subtitleQuery,
        year: widget.entry?.title.year,
        settings: _settings,
        onDownloaded: _saveDownloadedSubtitle,
      ),
    );
    if (payload == null || !mounted) return;
    await _applyOpenSubtitle(payload);
  }

  Widget _sheetHeading(String title, {String? subtitle}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          if (subtitle != null) ...<Widget>[
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.45),
                fontSize: 11.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sheetSection(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.38),
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
        ),
      ),
    );
  }

  Widget _sheetAction({
    required Key key,
    required IconData icon,
    required String title,
    String? subtitle,
    bool accent = false,
    required VoidCallback onTap,
  }) {
    return ListTile(
      key: key,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      leading: Icon(
        icon,
        color: accent ? AppColors.accent : Colors.white70,
        size: 21,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: accent ? AppColors.accent : Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.4),
                fontSize: 11,
              ),
            ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: Colors.white.withValues(alpha: 0.3),
        size: 20,
      ),
      onTap: onTap,
    );
  }

  Widget _embeddedAudioTile(
    BuildContext sheetContext,
    AudioTrack track,
    int index,
    String activeTrackId,
  ) {
    final String label = audioTrackLabel(track, index: index);
    final bool selected = activeTrackId == track.id;
    return ListTile(
      key: ValueKey<String>('player-audio-track-${track.id}'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      leading: Icon(
        selected ? Icons.check_circle_rounded : Icons.volume_up_outlined,
        color: selected ? AppColors.accent : Colors.white54,
        size: 21,
      ),
      title: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      onTap: () async {
        Navigator.of(sheetContext).pop();
        await _selectEmbeddedAudioTrack(track, label);
      },
    );
  }

  Future<void> _openTracksSheet() async {
    final List<PlaybackSource> sources = _sources;
    final Player? player = _player;
    final List<AudioTrack> embeddedTracks = player == null
        ? const <AudioTrack>[]
        : player.state.tracks.audio
            .where(
              (AudioTrack track) => track.id != 'auto' && track.id != 'no',
            )
            .toList(growable: false);
    final Set<String> embeddedLabels = <String>{
      for (int index = 0; index < embeddedTracks.length; index++)
        audioTrackLabel(embeddedTracks[index], index: index).toLowerCase(),
    };
    final List<String> audioTracks = PlaybackSource.audioTracks(sources)
        .where(
          (String label) =>
              !embeddedLabels.contains(label.toLowerCase()) &&
              !(embeddedTracks.isNotEmpty &&
                  label.toLowerCase() == 'original'),
        )
        .toList(growable: false);
    final String activeTrackId = player?.state.track.audio.id ?? '';
    await _showPlayerSheet<void>(
      child: StatefulBuilder(
        builder: (BuildContext sheetContext, StateSetter setSheetState) {
          final double delay =
              _settings.getPref<double>('player.subtitleDelay', 0);
          void updateDelay(double value) {
            _settings.setPrefDouble(
              'player.subtitleDelay',
              value.clamp(-10, 10).toDouble(),
            );
            setSheetState(() {});
            if (mounted) setState(() {});
          }

          return SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.82,
              ),
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: AppSpacing.x4),
                children: <Widget>[
                  _sheetHeading('Audio & subtitles'),
                  _sheetSection('Audio'),
                  if (audioTracks.isEmpty && embeddedTracks.isEmpty)
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                      ),
                      leading: const Icon(
                        Icons.volume_up_outlined,
                        color: Colors.white54,
                        size: 21,
                      ),
                      title: const Text(
                        'Single audio track',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13.5,
                        ),
                      ),
                    )
                  else ...<Widget>[
                    for (final String audio in audioTracks)
                      ListTile(
                        key: ValueKey<String>('player-audio-$audio'),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                        ),
                        leading: Icon(
                          _currentSource?.audioLabel == audio
                              ? Icons.check_circle_rounded
                              : Icons.volume_up_outlined,
                          color: _currentSource?.audioLabel == audio
                              ? AppColors.accent
                              : Colors.white54,
                          size: 21,
                        ),
                        title: Text(
                          audio,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onTap: () async {
                          final int index = PlaybackSource.bestMatchIndex(
                            sources,
                            audio: audio,
                          );
                          Navigator.of(sheetContext).pop();
                          if (index >= 0) {
                            _manualAudioChoice = audio;
                            await _switchSource(index);
                          }
                        },
                      ),
                    for (int index = 0;
                        index < embeddedTracks.length;
                        index++)
                      _embeddedAudioTile(
                        sheetContext,
                        embeddedTracks[index],
                        index,
                        activeTrackId,
                      ),
                  ],
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Divider(
                      height: 20,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  _sheetSection('Subtitles'),
                  ListTile(
                    key: const ValueKey<String>('player-subtitle-off'),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                    leading: Icon(
                      _subtitleName == null
                          ? Icons.check_circle_rounded
                          : Icons.subtitles_off_outlined,
                      color: _subtitleName == null
                          ? AppColors.accent
                          : Colors.white54,
                      size: 21,
                    ),
                    title: const Text(
                      'Off',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () async {
                      Navigator.of(sheetContext).pop();
                      await _selectSubtitle(null);
                    },
                  ),
                  for (int index = 0; index < _tracks.length; index++)
                    ListTile(
                      key: ValueKey<String>('player-subtitle-track-$index'),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                      ),
                      leading: Icon(
                        _selectedSubtitle == index
                            ? Icons.check_circle_rounded
                            : Icons.subtitles_outlined,
                        color: _selectedSubtitle == index
                            ? AppColors.accent
                            : Colors.white54,
                        size: 21,
                      ),
                      title: Text(
                        _tracks[index].label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: () async {
                        Navigator.of(sheetContext).pop();
                        await _selectSubtitle(index);
                      },
                    ),
                  _sheetAction(
                    key: const ValueKey<String>('player-subtitle-file'),
                    icon: Icons.folder_open_rounded,
                    title: 'Load subtitle file',
                    subtitle: 'SRT or VTT from this device',
                    onTap: () => _afterSheetClosed(
                      sheetContext,
                      _pickSubtitle,
                    ),
                  ),
                  _sheetAction(
                    key: const ValueKey<String>('player-opensub'),
                    icon: Icons.cloud_download_outlined,
                    title: 'Search OpenSubtitles',
                    accent: true,
                    subtitle: OpenSubtitlesCredentials.isConfigured(_settings)
                        ? 'Download from opensubtitles.com'
                        : 'Add an API key in the next screen',
                    onTap: () => _afterSheetClosed(
                      sheetContext,
                      _openOpenSubtitlesSheet,
                    ),
                  ),
                  _sheetAction(
                    key: const ValueKey<String>('player-subtitle-style'),
                    icon: Icons.palette_outlined,
                    title: 'Subtitle style',
                    subtitle: 'Size, colour, outline, background and position',
                    onTap: () => _afterSheetClosed(
                      sheetContext,
                      _openSubtitleStyleSheet,
                    ),
                  ),
                  if (_storedSubtitles.isNotEmpty) ...<Widget>[
                    _sheetSection('Saved subtitles'),
                    for (final StoredSubtitle saved in _storedSubtitles)
                      ListTile(
                        key: ValueKey<String>(
                          'player-subtitle-saved-${saved.id}',
                        ),
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 20),
                        leading: Icon(
                          _activeStoredId == saved.id
                              ? Icons.check_circle_rounded
                              : Icons.subtitles_outlined,
                          color: _activeStoredId == saved.id
                              ? AppColors.accent
                              : Colors.white54,
                          size: 21,
                        ),
                        title: Text(
                          saved.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          _activeStoredId == saved.id
                              ? 'Loaded · saved on this device'
                              : 'Saved on this device',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.4),
                            fontSize: 11,
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            TextButton(
                              key: ValueKey<String>(
                                'player-subtitle-saved-load-${saved.id}',
                              ),
                              onPressed: () {
                                Navigator.of(sheetContext).pop();
                                unawaited(_loadStoredSubtitle(saved));
                              },
                              child: const Text('Load'),
                            ),
                            IconButton(
                              key: ValueKey<String>(
                                'player-subtitle-saved-delete-${saved.id}',
                              ),
                              tooltip: 'Delete saved subtitle',
                              visualDensity: VisualDensity.compact,
                              onPressed: () async {
                                await _subtitleStore.delete(saved);
                                if (!mounted) return;
                                if (_activeStoredId == saved.id) {
                                  _activeStoredId = null;
                                }
                                await _loadStoredSubtitles();
                                setSheetState(() {});
                              },
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: Colors.white38,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          unawaited(_loadStoredSubtitle(saved));
                        },
                      ),
                  ],
                  _sheetSection('Sync'),
                  Container(
                    margin: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.045),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.07),
                      ),
                    ),
                    child: Column(
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            const Expanded(
                              child: Text(
                                'Subtitle delay',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              '${delay >= 0 ? '+' : ''}'
                              '${delay.toStringAsFixed(1)} s',
                              style: const TextStyle(
                                color: AppColors.accent,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            IconButton.filledTonal(
                              key: const ValueKey<String>('player-delay-minus'),
                              tooltip: 'Subtitles earlier',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => updateDelay(delay - 0.5),
                              icon: const Icon(
                                Icons.remove_rounded,
                                size: 19,
                              ),
                            ),
                            TextButton(
                              key: const ValueKey<String>('player-delay-reset'),
                              onPressed: () => updateDelay(0),
                              child: const Text('Reset'),
                            ),
                            IconButton.filledTonal(
                              key: const ValueKey<String>('player-delay-plus'),
                              tooltip: 'Subtitles later',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => updateDelay(delay + 0.5),
                              icon: const Icon(Icons.add_rounded, size: 19),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openSubtitleStyleSheet() async {
    await _showPlayerSheet<void>(
      child: StatefulBuilder(
        builder: (BuildContext sheetContext, StateSetter setSheetState) {
          final double size = PlayerSettings.subtitleSize(_settings);
          final Color colour = PlayerSettings.subtitleColour(_settings);
          final SubtitleOutline outline =
              PlayerSettings.subtitleOutline(_settings);
          final SubtitleBackground background =
              PlayerSettings.subtitleBackground(_settings);
          final SubtitlePosition position =
              PlayerSettings.subtitlePosition(_settings);
          final String sizeLabel =
              _settings.getPref<String>('player.subtitleSize', 'Medium');
          final String colourLabel =
              _settings.getPref<String>('player.subtitleColour', 'White');
          final String outlineLabel =
              _settings.getPref<String>('player.subtitleOutline', 'Outline');
          final String backgroundLabel = _settings.getPref<String>(
            'player.subtitleBackground',
            'Translucent',
          );
          final String positionLabel =
              _settings.getPref<String>('player.subtitlePosition', 'Bottom');
          void update(VoidCallback change) {
            change();
            setSheetState(() {});
            if (mounted) setState(() {});
          }

          return SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.86,
              ),
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: AppSpacing.x4),
                children: <Widget>[
                  _sheetHeading(
                    'Subtitle style',
                    subtitle: 'Applied live · works for every subtitle track',
                  ),
                  Container(
                    margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.045),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.07),
                      ),
                    ),
                    alignment: position == SubtitlePosition.top
                        ? Alignment.topCenter
                        : position == SubtitlePosition.lower
                            ? Alignment.center
                            : Alignment.bottomCenter,
                    child: Container(
                      padding: background == SubtitleBackground.off
                          ? EdgeInsets.zero
                          : const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                      decoration: background == SubtitleBackground.off
                          ? null
                          : BoxDecoration(
                              color: Colors.black.withValues(
                                alpha: background == SubtitleBackground.solid
                                    ? 0.82
                                    : 0.48,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                      child: Text(
                        'Subtitle preview · dialogue yahan dikhega',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: colour,
                          fontSize: size,
                          fontWeight: FontWeight.w600,
                          shadows: switch (outline) {
                            SubtitleOutline.none => null,
                            SubtitleOutline.shadow => const <Shadow>[
                                Shadow(blurRadius: 4, color: Colors.black),
                              ],
                            SubtitleOutline.outline => const <Shadow>[
                                Shadow(
                                  offset: Offset(-1.4, -1.4),
                                  color: Colors.black,
                                ),
                                Shadow(
                                  offset: Offset(1.4, -1.4),
                                  color: Colors.black,
                                ),
                                Shadow(
                                  offset: Offset(-1.4, 1.4),
                                  color: Colors.black,
                                ),
                                Shadow(
                                  offset: Offset(1.4, 1.4),
                                  color: Colors.black,
                                ),
                              ],
                          },
                        ),
                      ),
                    ),
                  ),
                  _sheetSection('Size'),
                  _subtitleStyleChoices(
                    options: const <String>['Small', 'Medium', 'Large'],
                    selected: sizeLabel,
                    onSelected: (String value) => update(
                      () => _settings.setPrefString(
                        'player.subtitleSize',
                        value,
                      ),
                    ),
                  ),
                  _sheetSection('Colour'),
                  _subtitleStyleChoices(
                    options: const <String>['White', 'Yellow', 'Cyan'],
                    selected: colourLabel,
                    onSelected: (String value) => update(
                      () => _settings.setPrefString(
                        'player.subtitleColour',
                        value,
                      ),
                    ),
                  ),
                  _sheetSection('Outline'),
                  _subtitleStyleChoices(
                    options: const <String>['None', 'Shadow', 'Outline'],
                    selected: outlineLabel,
                    onSelected: (String value) => update(
                      () => _settings.setPrefString(
                        'player.subtitleOutline',
                        value,
                      ),
                    ),
                  ),
                  _sheetSection('Background'),
                  _subtitleStyleChoices(
                    options: const <String>['Off', 'Translucent', 'Solid'],
                    selected: backgroundLabel,
                    onSelected: (String value) => update(
                      () => _settings.setPrefString(
                        'player.subtitleBackground',
                        value,
                      ),
                    ),
                  ),
                  _sheetSection('Position'),
                  _subtitleStyleChoices(
                    options: const <String>['Bottom', 'Lower', 'Top'],
                    selected: positionLabel,
                    onSelected: (String value) => update(
                      () => _settings.setPrefString(
                        'player.subtitlePosition',
                        value,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        key: const ValueKey<String>('player-subtitle-reset'),
                        onPressed: () => update(
                          () => _settings.resetPrefs(
                            const <String>[
                              'player.subtitleSize',
                              'player.subtitleColour',
                              'player.subtitleOutline',
                              'player.subtitleBackground',
                              'player.subtitlePosition',
                            ],
                          ),
                        ),
                        icon: const Icon(Icons.restart_alt_rounded, size: 18),
                        label: const Text('Reset to defaults'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _subtitleStyleChoices({
    required List<String> options,
    required String selected,
    required ValueChanged<String> onSelected,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          for (final String option in options)
            ChoiceChip(
              key: ValueKey<String>('subtitle-style-$option'),
              label: Text(option),
              selected: option == selected,
              showCheckmark: false,
              onSelected: (_) => onSelected(option),
              labelStyle: TextStyle(
                color: option == selected ? Colors.white : Colors.white60,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              selectedColor: AppColors.accent.withValues(alpha: 0.28),
              backgroundColor: Colors.white.withValues(alpha: 0.05),
              side: BorderSide(
                color: option == selected
                    ? AppColors.accent.withValues(alpha: 0.6)
                    : Colors.white.withValues(alpha: 0.08),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ),
              visualDensity: VisualDensity.compact,
            ),
        ],
      ),
    );
  }

  Future<void> _openMoreSheet() async {
    final PlayerControlsConfig layout =
        PlayerControlsConfig.loadMigrated(_settings);
    final List<PlayerControl> hidden = _visibleControls(
      layout.hidden
          .where(
            (String id) => id != 'info' && id != 'aiUpscale' && id != 'opensub',
          )
          .toList(),
    );
    await _showPlayerSheet<void>(
      child: StatefulBuilder(
        builder: (BuildContext sheetContext, StateSetter setSheetState) {
          String sleepLabel = 'Off';
          if (_sleepAtEnd) {
            sleepLabel = 'End of video';
          } else if (_sleepAt != null) {
            final int minutes =
                _sleepAt!.difference(DateTime.now()).inMinutes + 1;
            sleepLabel = '$minutes min left';
          }
          return SafeArea(
            top: false,
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: AppSpacing.x4),
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: _sheetHeading(
                          'More',
                          subtitle: 'Player settings',
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          sleepLabel,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.55),
                            fontSize: 10.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _sheetSection('Playback'),
                SwitchListTile(
                  key: const ValueKey<String>('player-more-autonext'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  activeThumbColor: AppColors.accent,
                  secondary: const Icon(
                    Icons.skip_next_rounded,
                    color: Colors.white70,
                    size: 21,
                  ),
                  title: const Text(
                    'Auto next',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Play the next episode when this one ends',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 11,
                    ),
                  ),
                  value: PlayerSettings.autoplayNext(_settings),
                  onChanged: (bool value) {
                    _settings.setPrefBool('player.autoplayNext', value);
                    setSheetState(() {});
                    setState(() {});
                  },
                ),
                SwitchListTile(
                  key: const ValueKey<String>('player-more-companion'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  activeThumbColor: AppColors.accent,
                  secondary: Icon(
                    Icons.airline_seat_recline_normal_rounded,
                    color: _settings.getPref<bool>(
                      'companion.watchTogether',
                      false,
                    )
                        ? AppColors.accent
                        : Colors.white70,
                    size: 21,
                  ),
                  title: const Text(
                    'Sit & watch together',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Companion sits beside the video · drag to place',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 11,
                    ),
                  ),
                  value: _settings.getPref<bool>(
                    'companion.watchTogether',
                    false,
                  ),
                  onChanged: (bool value) {
                    _settings.setPrefBool('companion.watchTogether', value);
                    if (value) _settings.setCompanionEnabled(true);
                    setSheetState(() {});
                    setState(() {});
                  },
                ),
                _sheetSection('Tools'),
                ListTile(
                  key: const ValueKey<String>('player-more-rendering'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  leading: Icon(
                    Icons.movie_filter_outlined,
                    color: PlayerSettings.renderProfile(_settings) ==
                            PlayerRenderProfile.standard
                        ? Colors.white70
                        : AppColors.accent,
                    size: 21,
                  ),
                  title: const Text(
                    'Picture profile',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    PlayerSettings.renderProfileLabel(
                      PlayerSettings.renderProfile(_settings),
                    ),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 11,
                    ),
                  ),
                  onTap: () => _afterSheetClosed(
                    sheetContext,
                    _openRenderingSheet,
                  ),
                ),
                ListTile(
                  key: const ValueKey<String>('player-more-ai-upscale'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  leading: Icon(
                    Icons.auto_awesome_rounded,
                    color: PlayerSettings.aiUpscale(_settings) ==
                            PlayerAiUpscale.off
                        ? Colors.white70
                        : AppColors.accent,
                    size: 21,
                  ),
                  title: const Text(
                    'AI 4K Enhancer',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    '${PlayerSettings.aiUpscaleLabel(PlayerSettings.aiUpscale(_settings))}'
                    ' · real-time Anime4K shaders',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 11,
                    ),
                  ),
                  onTap: () => _afterSheetClosed(
                    sheetContext,
                    _openAiUpscaleSheet,
                  ),
                ),
                ListTile(
                  key: const ValueKey<String>('player-more-decoder'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  leading: Icon(
                    Icons.memory_rounded,
                    color:
                        PlayerSettings.decoder(_settings) == PlayerDecoder.auto
                            ? Colors.white70
                            : AppColors.accent,
                    size: 21,
                  ),
                  title: const Text(
                    'Decoder',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    '${PlayerSettings.decoderLabel(PlayerSettings.decoder(_settings))}'
                    ' · hardware / software decode',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 11,
                    ),
                  ),
                  onTap: () => _afterSheetClosed(
                    sheetContext,
                    _openDecoderSheet,
                  ),
                ),
                ListTile(
                  key: const ValueKey<String>('player-more-opensub'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  leading: const Icon(
                    Icons.cloud_download_outlined,
                    color: Colors.white70,
                    size: 21,
                  ),
                  title: const Text(
                    'OpenSubtitles',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    OpenSubtitlesCredentials.isConfigured(_settings)
                        ? 'Search and download subtitles'
                        : 'Add an API key once, no rebuild',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 11,
                    ),
                  ),
                  onTap: () => _afterSheetClosed(
                    sheetContext,
                    _openOpenSubtitlesSheet,
                  ),
                ),
                if (hidden.isNotEmpty) ...<Widget>[
                  _sheetSection('Hidden controls'),
                  for (final PlayerControl control in hidden)
                    ListTile(
                      key: ValueKey<String>(
                        'player-more-control-${control.id}',
                      ),
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 20),
                      leading: Icon(
                        control.icon,
                        color: Colors.white70,
                        size: 21,
                      ),
                      title: Text(
                        control.label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: control.id == 'sleep'
                          ? Text(
                              sleepLabel,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.4),
                                fontSize: 11,
                              ),
                            )
                          : Text(
                              'Not on the player bars',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.4),
                                fontSize: 11,
                              ),
                            ),
                      onTap: () => _afterSheetClosed(
                        sheetContext,
                        () async => _runControl(control.id),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.x2),
                ],
                _sheetSection('On-screen'),
                SwitchListTile(
                  key: const ValueKey<String>('player-quality-label-switch'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  activeThumbColor: AppColors.accent,
                  secondary: const Icon(
                    Icons.hd_outlined,
                    color: Colors.white70,
                    size: 21,
                  ),
                  title: const Text(
                    'Quality label',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Resolution on the Quality button',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 11,
                    ),
                  ),
                  value: PlayerSettings.showQualityLabel(_settings),
                  onChanged: (bool value) {
                    _settings.setPrefBool('player.showQualityLabel', value);
                    setSheetState(() {});
                    setState(() {});
                  },
                ),
                SwitchListTile(
                  key: const ValueKey<String>('player-info-overlay-switch'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  activeThumbColor: AppColors.accent,
                  secondary: const Icon(
                    Icons.info_outline_rounded,
                    color: Colors.white70,
                    size: 21,
                  ),
                  title: const Text(
                    'Player info overlay',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Source, format, audio and speed',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 11,
                    ),
                  ),
                  value: PlayerSettings.infoOverlay(_settings),
                  onChanged: (bool value) {
                    _settings.setPrefBool('player.infoOverlay', value);
                    setSheetState(() {});
                    setState(() {});
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  bool get _hasEpisodes => widget.episodes.isNotEmpty;

  Future<void> _openEpisodesPanel() async {
    if (!_hasEpisodes) return;
    final double width = MediaQuery.sizeOf(context).width * 0.5;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close episodes',
      barrierColor: Colors.black.withValues(alpha: 0.58),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (BuildContext dialogContext, Animation<double> animation,
          Animation<double> secondaryAnimation) {
        return Align(
          alignment: Alignment.centerRight,
          child: Material(
            key: const ValueKey<String>('player-episodes-panel'),
            color: const Color(0xF20D0D12),
            elevation: 24,
            child: Container(
              width: width,
              height: double.infinity,
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),
              child: SafeArea(
                left: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 6, 6),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                const Text(
                                  'Episodes',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                Text(
                                  '${widget.episodes.length} videos',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.45),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            key: const ValueKey<String>(
                              'player-episodes-close',
                            ),
                            tooltip: 'Close episodes',
                            onPressed: () => Navigator.of(dialogContext).pop(),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Colors.white70,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
                        itemCount: widget.episodes.length,
                        itemBuilder: (BuildContext context, int index) {
                          final PlayerEpisode episode = widget.episodes[index];
                          final bool current =
                              episode.number == _currentEpisode;
                          return _EpisodeRow(
                            episode: episode,
                            current: current,
                            onTap: () {
                              Navigator.of(dialogContext).pop();
                              unawaited(_switchEpisode(episode.number));
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
        Widget child,
      ) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          ),
          child: child,
        );
      },
    );
  }

  Future<void> _switchEpisode(int unit) async {
    if (unit == _currentEpisode) return;
    final Future<PlayerEpisodePlayback?> Function(int unit)? loader =
        widget.onLoadEpisode;
    if (loader == null) {
      _showHud('Episode links are unavailable');
      return;
    }
    _nextTimer?.cancel();
    if (_nextPending) {
      setState(() => _nextPending = false);
    }
    _showHud('Loading episode…');
    PlayerEpisodePlayback? playback;
    try {
      playback = await loader(unit);
    } catch (_) {
      playback = null;
    }
    if (!mounted) return;
    if (playback == null || playback.sources.isEmpty) {
      _showHud('Could not load that episode');
      return;
    }
    final PlayerEpisodePlayback resolved = playback;
    final int initial =
        resolved.initialSourceIndex.clamp(0, resolved.sources.length - 1);
    setState(() {
      _episodeSources = resolved.sources;
      _episodeSubtitles = resolved.subtitles;
      _episodeTitle = resolved.title;
      _currentEpisode = unit;
      _triedLinks.clear();
      _fallbackQueued = false;
      _error = null;
      _selectedSubtitle = null;
      _activeStoredId = null;
    });
    await _openResolvedSource(initial, manual: false, checkResume: false);
    unawaited(_loadStoredSubtitles());
    if (mounted) _showHud('Episode · $unit');
  }

  Future<void> _openRenderingSheet() async {
    final PlayerRenderProfile profile = PlayerSettings.renderProfile(_settings);
    await _showPlayerSheet<void>(
      child: SafeArea(
        top: false,
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: AppSpacing.x4),
          children: <Widget>[
            _sheetHeading(
              'Picture profile',
              subtitle: 'Applied live to the decoded texture',
            ),
            _sheetSection('Picture profile'),
            for (final PlayerRenderProfile value in PlayerRenderProfile.values)
              _RenderingOption(
                key: ValueKey<String>('player-profile-${value.name}'),
                icon: value == PlayerRenderProfile.mono
                    ? Icons.contrast_rounded
                    : Icons.palette_outlined,
                title: PlayerSettings.renderProfileLabel(value),
                subtitle: switch (value) {
                  PlayerRenderProfile.standard => 'Untouched source colour',
                  PlayerRenderProfile.vivid => 'Stronger saturation',
                  PlayerRenderProfile.warm => 'Warmer skin and highlights',
                  PlayerRenderProfile.cool => 'Cooler shadows',
                  PlayerRenderProfile.mono => 'Black and white',
                },
                selected: profile == value,
                onTap: () {
                  _settings.setPrefString(
                    'player.renderProfile',
                    PlayerSettings.renderProfileLabel(value),
                  );
                  Navigator.of(context).pop();
                  setState(() {});
                  _showHud(
                      'Picture · ${PlayerSettings.renderProfileLabel(value)}');
                },
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: Text(
                'Engine · media_kit/libmpv with a Flutter texture surface. '
                'The picture profile is a display grade and never changes '
                'the source file.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.38),
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openSleepSheet() async {
    final int? minutes = await _showPlayerSheet<int>(
      child: SafeArea(
        top: false,
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: AppSpacing.x4),
          children: <Widget>[
            _sheetHeading('Sleep timer',
                subtitle: 'Pause without leaving playback'),
            for (final int value in <int>[15, 30, 45, 60])
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading: const Icon(
                  Icons.bedtime_outlined,
                  color: Colors.white54,
                  size: 21,
                ),
                title: Text(
                  '$value minutes',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                  ),
                ),
                onTap: () => Navigator.of(context).pop(value),
              ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              leading: const Icon(
                Icons.movie_filter_outlined,
                color: Colors.white54,
                size: 21,
              ),
              title: const Text(
                'End of video',
                style: TextStyle(color: Colors.white, fontSize: 13.5),
              ),
              onTap: () => Navigator.of(context).pop(-1),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              leading: const Icon(
                Icons.timer_off_outlined,
                color: Colors.white54,
                size: 21,
              ),
              title: const Text(
                'Off',
                style: TextStyle(color: Colors.white, fontSize: 13.5),
              ),
              onTap: () => Navigator.of(context).pop(0),
            ),
          ],
        ),
      ),
    );
    if (!mounted || minutes == null) return;
    if (minutes == 0) {
      _setSleepTimer(null);
    } else if (minutes == -1) {
      _setSleepTimer(null, atEnd: true);
    } else {
      _setSleepTimer(Duration(minutes: minutes));
    }
  }

  Future<void> _toggleOrientation() async {
    final bool portrait =
        MediaQuery.orientationOf(context) != Orientation.portrait;
    await SystemChrome.setPreferredOrientations(
      portrait
          ? <DeviceOrientation>[DeviceOrientation.portraitUp]
          : <DeviceOrientation>[
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ],
    );
    if (!mounted) return;
    _showHud(portrait ? 'Portrait' : 'Landscape');
    _scheduleHide();
  }

  void _toggleInfo() {
    final bool next = !PlayerSettings.infoOverlay(_settings);
    _settings.setPrefBool('player.infoOverlay', next);
    setState(() {});
    _showHud(next ? 'Player info on' : 'Player info off');
    _scheduleHide();
  }

  void _goNext() {
    if (!_canAutoAdvance) return;
    _hideTimer?.cancel();
    _startNext();
  }

  /// Controls whose button has something to do right now. Next episode only
  /// appears while an episode really follows, so the arranged layout never
  /// shows a dead button.
  List<PlayerControl> _visibleControls(List<String> ids) {
    return <PlayerControl>[
      for (final String id in ids)
        if (playerControlById(id) case final PlayerControl control)
          if (id != 'next' || _canAutoAdvance) control,
    ];
  }

  void _runControl(String id) {
    switch (id) {
      case 'speed':
        unawaited(_openSpeedSheet());
      case 'tracks':
        unawaited(_openTracksSheet());
      case 'quality':
        unawaited(_openQualitySheet());
      case 'aiUpscale':
        unawaited(_openAiUpscaleSheet());
      case 'opensub':
        unawaited(_openOpenSubtitlesSheet());
      case 'sources':
        unawaited(_openSourcesSheet());
      case 'more':
        unawaited(_openMoreSheet());
      case 'rotate':
        unawaited(_toggleOrientation());
      case 'fit':
        _cycleAspect();
      case 'info':
        _toggleInfo();
      case 'sleep':
        unawaited(_openSleepSheet());
      case 'next':
        _goNext();
    }
  }

  /// A live value shown beside the icon for controls that have one.
  String? _controlValue(String id) {
    return switch (id) {
      'speed' => PlayerSettings.speedLabel(_speed),
      'quality' => PlayerSettings.showQualityLabel(_settings)
          ? PlaybackSource.qualityDisplay(
              _currentSource?.qualityLabel ?? 'Auto',
            )
          : null,
      'aiUpscale' => PlayerSettings.aiUpscaleLabel(
          PlayerSettings.aiUpscale(_settings),
        ),
      'opensub' => 'OpenSub',
      _ => null,
    };
  }

  bool _controlActive(String id) {
    return switch (id) {
      'info' => PlayerSettings.infoOverlay(_settings),
      'sleep' => _sleepAt != null || _sleepAtEnd,
      'aiUpscale' => PlayerSettings.aiUpscale(_settings) != PlayerAiUpscale.off,
      _ => false,
    };
  }

  void _setSleepTimer(Duration? duration, {bool atEnd = false}) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepAtEnd = atEnd;
    _sleepAt = duration == null ? null : DateTime.now().add(duration);
    if (duration != null) {
      _sleepTimer = Timer(duration, () {
        if (!mounted) return;
        unawaited(_player?.pause());
        setState(() {
          _sleepAt = null;
          _sleepAtEnd = false;
          _controls = true;
        });
        _showHud('Sleep timer · paused');
      });
    }
    _showHud(atEnd
        ? 'Sleep at end of video'
        : duration == null
            ? 'Sleep timer off'
            : 'Sleep in ${duration.inMinutes} min');
  }

  @override
  void dispose() {
    _disposed = true;
    _saveProgress(finalSave: true);
    _hideTimer?.cancel();
    _unlockTimer?.cancel();
    _hudTimer?.cancel();
    _batteryTimer?.cancel();
    _sleepTimer?.cancel();
    _nextTimer?.cancel();
    _exitTimer?.cancel();
    _diagnoseTimer?.cancel();
    for (final StreamSubscription<dynamic> subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    unawaited(_player?.dispose());
    _uiValue.dispose();
    _videoSize.dispose();
    unawaited(_restoreSystemUi());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Player? player = _player;
    final bool hasMedia = _sources.isNotEmpty || widget.filePath != null;
    if (!hasMedia && !_loading) {
      return Scaffold(
        key: const ValueKey<String>('local-player-no-source'),
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Center(
            child: AppErrorView(
              title: 'No video source',
              message: 'Open a download or a resolved stream to start '
                  'playback.',
              retryLabel: 'Close',
              onRetry: () => Navigator.of(context).maybePop(),
            ),
          ),
        ),
      );
    }
    if (_loading || player == null) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: AppErrorView(
            title: 'Playback stopped',
            message: _error!,
            retryLabel: 'Close',
            onRetry: () => Navigator.of(context).maybePop(),
          ),
        ),
      );
    }
    final PlayerControlsConfig layout =
        PlayerControlsConfig.loadMigrated(_settings);
    final bool subtitleFallback =
        PlayerSettings.showSubtitlesControl(_settings) &&
            layout.slotOf('tracks') == PlayerControlSlot.hidden;
    final bool infoShowSource = PlayerSettings.infoField(_settings, 'source');
    final bool infoShowFormat = PlayerSettings.infoField(_settings, 'format');
    final bool infoShowSpeed = PlayerSettings.infoField(_settings, 'speed');
    final bool infoShowSleep = PlayerSettings.infoField(_settings, 'sleep');
    final bool infoVisible = PlayerSettings.infoOverlay(_settings) &&
        _currentSource != null &&
        (infoShowSource || infoShowFormat || infoShowSpeed || infoShowSleep);

    return Scaffold(
      key: const ValueKey<String>('local-video-player'),
      backgroundColor: Colors.black,
      body: PopScope(
        canPop: !PlayerSettings.closeConfirmation(_settings) || _exitArmed,
        onPopInvokedWithResult: (bool didPop, Object? result) {
          _saveProgress(finalSave: true);
          if (didPop) return;
          setState(() => _exitArmed = true);
          _exitTimer?.cancel();
          _exitTimer = Timer(const Duration(seconds: 2), () {
            if (mounted) setState(() => _exitArmed = false);
          });
          _showHud('Press back again to exit');
        },
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            RepaintBoundary(
              child: ColoredBox(
                color: Colors.black,
                child: _video(),
              ),
            ),
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _handleSurfaceTap,
                onDoubleTapDown: _onDoubleTap,
                onDoubleTap: () {},
                onLongPressStart: (_) => _startLongPress(),
                onLongPressEnd: (_) => _endLongPress(),
                onHorizontalDragUpdate: _onHorizontalDrag,
                onHorizontalDragEnd: (_) => _endHorizontalDrag(),
                onVerticalDragUpdate: (DragUpdateDetails details) =>
                    _onVerticalDrag(details, MediaQuery.sizeOf(context).width),
                child: const SizedBox.expand(),
              ),
            ),
            _subtitle(),
            if (infoVisible && !_locked)
              Positioned(
                left: AppSpacing.x3,
                top: MediaQuery.paddingOf(context).top +
                    (_controls ? 76 : AppSpacing.x3),
                child: IgnorePointer(
                  child: Container(
                    key: const ValueKey<String>('player-info-overlay'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (infoShowFormat)
                          Text(
                            _currentSource!.detailLabel,
                            style:
                                AppText.caption.copyWith(color: Colors.white),
                          ),
                        if (infoShowSource)
                          Text(
                            _currentSource!.name,
                            style: AppText.caption.copyWith(
                              color: Colors.white70,
                            ),
                          ),
                        if (infoShowSpeed)
                          Text(
                            'Speed · ${PlayerSettings.speedLabel(_speed)}',
                            style: AppText.caption.copyWith(
                              color: Colors.white70,
                            ),
                          ),
                        if (infoShowSleep && (_sleepAt != null || _sleepAtEnd))
                          Text(
                            _sleepAtEnd
                                ? 'Sleep · end of video'
                                : 'Sleep · ${_sleepAt!.difference(DateTime.now()).inMinutes + 1} min left',
                            style: AppText.caption.copyWith(
                              color: Colors.white70,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            IgnorePointer(
              child: ValueListenableBuilder<PlayerSnapshot>(
                valueListenable: _uiValue,
                builder: (
                  BuildContext context,
                  PlayerSnapshot value,
                  Widget? child,
                ) {
                  if (!value.isBuffering) return const SizedBox.shrink();
                  return const Center(
                    child: SizedBox(
                      width: 42,
                      height: 42,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.6,
                        color: Colors.white,
                      ),
                    ),
                  );
                },
              ),
            ),
            IgnorePointer(
              child: ValueListenableBuilder<String?>(
                valueListenable: _hudValue,
                builder: (
                  BuildContext context,
                  String? text,
                  Widget? child,
                ) {
                  if (text == null) return const SizedBox.shrink();
                  return Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xE61A1A20),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.1),
                        ),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.35),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.x4,
                          vertical: 10,
                        ),
                        child: Text(
                          text,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_nextPending && !_locked)
              Positioned(
                left: AppSpacing.x4,
                right: AppSpacing.x4,
                bottom: MediaQuery.paddingOf(context).bottom +
                    (_controls ? 318 : AppSpacing.x4),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: _UpNextCard(
                      title: _nextEpisodeLabel,
                      countdown: _nextCountdown,
                      onCancel: _cancelNext,
                      onPlay: _startNext,
                    ),
                  ),
                ),
              ),
            if (_controls && !_locked) ...<Widget>[
              _TopBar(
                title: _title,
                subtitleName: _subtitleName,
                showClock: PlayerSettings.showClock(_settings),
                showBattery: PlayerSettings.showBattery(_settings),
                battery: _battery,
                onBack: () => Navigator.of(context).maybePop(),
                onSubtitle: () => unawaited(_openTracksSheet()),
                canSubtitles: subtitleFallback,
                controls: _visibleControls(layout.top),
                onControl: _runControl,
                activeFor: _controlActive,
                showEpisodes: _hasEpisodes,
                onEpisodes: () => unawaited(_openEpisodesPanel()),
              ),
              _BottomBar(
                valueListenable: _uiValue,
                showRemaining: PlayerSettings.showRemaining(_settings),
                onPlay: _togglePlay,
                onSeek: (Duration value) => player.seek(value),
                onBack10: () => _seekRelative(-10),
                onForward10: () => _seekRelative(10),
                onMegaSkip: () => _seekRelative(
                  PlayerSettings.megaSkipSeconds(_settings),
                ),
                megaSkipLabel: '+${PlayerSettings.megaSkipSeconds(_settings)}s',
                left: _visibleControls(layout.left),
                right: _visibleControls(layout.right),
                onControl: _runControl,
                valueFor: _controlValue,
                activeFor: _controlActive,
                showSeekButtons: PlayerSettings.seekButtons(_settings),
              ),
              // Kept last so the bottom bar's full-width gradient (which is
              // hit-testable) cannot swallow taps on the left-middle lock on
              // short landscape screens.
              if (PlayerSettings.lockControls(_settings))
                PlayerLockOverlay(onLock: _lockControls),
            ],
            if (_locked && _unlockVisible)
              PlayerUnlockOverlay(onUnlock: _unlockControls),
          ],
        ),
      ),
    );
  }

  Widget _video() {
    final VideoController? controller = _videoController;
    if (controller == null) return const ColoredBox(color: Colors.black);
    return ValueListenableBuilder<Size>(
      valueListenable: _videoSize,
      builder: (BuildContext context, Size size, Widget? _) {
        final double videoWidth = size.width <= 0 ? 16 : size.width;
        final double videoHeight = size.height <= 0 ? 9 : size.height;
        final double aspect = size.width <= 0 || size.height <= 0
            ? 16 / 9
            : size.width / size.height;
        Widget surface({double? width, double? height}) => Video(
              controller: controller,
              width: width,
              height: height,
              controls: NoVideoControls,
              wakelock: false,
              // The Flutter subtitle overlay draws styled cues; libmpv must not
              // paint its own copy on top of it.
              subtitleViewConfiguration:
                  const SubtitleViewConfiguration(visible: false),
            );
        final Widget player = surface(width: videoWidth, height: videoHeight);
        final Widget view = switch (PlayerSettings.aspect(_settings)) {
          PlayerAspect.fit => Center(
              child: AspectRatio(
                aspectRatio: aspect,
                child: surface(),
              ),
            ),
          PlayerAspect.fill => SizedBox.expand(
              child: FittedBox(fit: BoxFit.cover, child: player),
            ),
          PlayerAspect.stretch => SizedBox.expand(
              child: FittedBox(fit: BoxFit.fill, child: player),
            ),
          PlayerAspect.ratio169 => Center(
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: FittedBox(fit: BoxFit.contain, child: player),
              ),
            ),
          PlayerAspect.ratio43 => Center(
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: FittedBox(fit: BoxFit.contain, child: player),
              ),
            ),
        };
        final PlayerRenderProfile profile =
            PlayerSettings.renderProfile(_settings);
        if (profile == PlayerRenderProfile.standard) {
          return view;
        }
        return ColorFiltered(
          colorFilter: ColorFilter.matrix(_renderMatrix(profile)),
          child: view,
        );
      },
    );
  }

  /// Row-major 4×5 colour matrices. They only grade the decoded texture; the
  /// original link and container stay untouched.
  List<double> _renderMatrix(PlayerRenderProfile profile) {
    switch (profile) {
      case PlayerRenderProfile.standard:
        return const <double>[
          1,
          0,
          0,
          0,
          0,
          0,
          1,
          0,
          0,
          0,
          0,
          0,
          1,
          0,
          0,
          0,
          0,
          0,
          1,
          0,
        ];
      case PlayerRenderProfile.vivid:
        return const <double>[
          1.18,
          0,
          0,
          0,
          -12,
          0,
          1.12,
          0,
          0,
          -8,
          0,
          0,
          1.06,
          0,
          -4,
          0,
          0,
          0,
          1,
          0,
        ];
      case PlayerRenderProfile.warm:
        return const <double>[
          1.08,
          0,
          0,
          0,
          8,
          0,
          1.01,
          0,
          0,
          2,
          0,
          0,
          0.9,
          0,
          -4,
          0,
          0,
          0,
          1,
          0,
        ];
      case PlayerRenderProfile.cool:
        return const <double>[
          0.92,
          0,
          0,
          0,
          -4,
          0,
          1.0,
          0,
          0,
          1,
          0,
          0,
          1.1,
          0,
          9,
          0,
          0,
          0,
          1,
          0,
        ];
      case PlayerRenderProfile.mono:
        return const <double>[
          0.299,
          0.587,
          0.114,
          0,
          0,
          0.299,
          0.587,
          0.114,
          0,
          0,
          0.299,
          0.587,
          0.114,
          0,
          0,
          0,
          0,
          0,
          1,
          0,
        ];
    }
  }

  Widget _subtitle() {
    if (_cues.isEmpty) return const SizedBox.shrink();
    final SubtitlePosition position =
        PlayerSettings.subtitlePosition(_settings);
    final double inset = MediaQuery.paddingOf(context).bottom;
    final double bottom = position == SubtitlePosition.bottom
        ? (_controls ? 244 + inset : 28 + inset)
        : position == SubtitlePosition.lower
            ? (_controls ? 338 + inset : 120 + inset)
            : 0;
    final double top = position == SubtitlePosition.top ? 84 : 0;
    final SubtitleBackground background =
        PlayerSettings.subtitleBackground(_settings);
    final SubtitleOutline outline = PlayerSettings.subtitleOutline(_settings);
    final Duration delay = Duration(
      milliseconds: (PlayerSettings.subtitleDelay(_settings) * 1000).round(),
    );
    return Positioned(
      left: AppSpacing.pageInset,
      right: AppSpacing.pageInset,
      bottom: position == SubtitlePosition.top ? null : bottom,
      top: position == SubtitlePosition.top ? top : null,
      child: IgnorePointer(
        child: ValueListenableBuilder<PlayerSnapshot>(
          valueListenable: _uiValue,
          builder: (BuildContext context, PlayerSnapshot value, Widget? _) {
            final SubtitleCue? cue = SubtitleParser.activeAt(
              _cues,
              value.position,
              offset: delay,
            );
            if (cue == null) return const SizedBox.shrink();
            return Center(
              child: Container(
                padding: background == SubtitleBackground.off
                    ? EdgeInsets.zero
                    : const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: background == SubtitleBackground.off
                    ? null
                    : BoxDecoration(
                        color: Colors.black.withValues(
                          alpha: background == SubtitleBackground.solid
                              ? 0.82
                              : 0.48,
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                child: Text(
                  cue.text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: PlayerSettings.subtitleColour(_settings),
                    fontSize: PlayerSettings.subtitleSize(_settings),
                    fontWeight: FontWeight.w600,
                    shadows: switch (outline) {
                      SubtitleOutline.none => null,
                      SubtitleOutline.shadow => const <Shadow>[
                          Shadow(blurRadius: 4, color: Colors.black),
                        ],
                      SubtitleOutline.outline => const <Shadow>[
                          Shadow(
                              offset: Offset(-1.4, -1.4), color: Colors.black),
                          Shadow(
                              offset: Offset(1.4, -1.4), color: Colors.black),
                          Shadow(
                              offset: Offset(-1.4, 1.4), color: Colors.black),
                          Shadow(offset: Offset(1.4, 1.4), color: Colors.black),
                        ],
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.subtitleName,
    required this.showClock,
    required this.showBattery,
    required this.battery,
    required this.onBack,
    required this.onSubtitle,
    required this.canSubtitles,
    required this.controls,
    required this.onControl,
    required this.activeFor,
    required this.showEpisodes,
    required this.onEpisodes,
  });

  final String title;
  final String? subtitleName;
  final bool showClock;
  final bool showBattery;
  final int? battery;
  final VoidCallback onBack;
  final VoidCallback onSubtitle;
  final bool canSubtitles;
  final List<PlayerControl> controls;
  final ValueChanged<String> onControl;
  final bool Function(String id) activeFor;
  final bool showEpisodes;
  final VoidCallback onEpisodes;

  @override
  Widget build(BuildContext context) {
    final TimeOfDay now = TimeOfDay.now();
    final String clock =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Color(0xCC000000), Color(0x00000000)],
          ),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.x2,
          MediaQuery.paddingOf(context).top + AppSpacing.x1,
          AppSpacing.x2,
          AppSpacing.x6,
        ),
        child: Row(
          children: <Widget>[
            IconButton(
              key: const ValueKey<String>('player-back'),
              tooltip: 'Back',
              style: IconButton.styleFrom(
                minimumSize: const Size(46, 46),
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                foregroundColor: Colors.white,
              ),
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_rounded, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                  if (subtitleName != null)
                    Text(
                      'Subtitles · $subtitleName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.accent.withValues(alpha: 0.9),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
            if (showClock || (showBattery && battery != null)) ...<Widget>[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (showClock)
                      Text(
                        clock,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (showClock && showBattery && battery != null)
                      const SizedBox(width: 8),
                    if (showBattery && battery != null) ...<Widget>[
                      Icon(
                        Icons.battery_std_rounded,
                        size: 15,
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '$battery%',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (controls.isNotEmpty)
              Flexible(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      for (final PlayerControl control in controls)
                        Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: IconButton(
                            key: ValueKey<String>(
                              'player-control-${control.id}',
                            ),
                            tooltip: control.label,
                            style: IconButton.styleFrom(
                              minimumSize: const Size(46, 46),
                              backgroundColor: Colors.white.withValues(
                                alpha: activeFor(control.id) ? 0.16 : 0.07,
                              ),
                              foregroundColor: activeFor(control.id)
                                  ? AppColors.accent
                                  : Colors.white,
                            ),
                            onPressed: () => onControl(control.id),
                            icon: Icon(control.icon, size: 22),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            if (canSubtitles)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: IconButton(
                  key: const ValueKey<String>('player-subtitle'),
                  tooltip: 'Load subtitles',
                  style: IconButton.styleFrom(
                    minimumSize: const Size(46, 46),
                    backgroundColor: Colors.white.withValues(alpha: 0.07),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: onSubtitle,
                  icon: const Icon(Icons.subtitles_outlined, size: 22),
                ),
              ),
            if (showEpisodes)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: IconButton(
                  key: const ValueKey<String>('player-episodes'),
                  tooltip: 'Episodes',
                  style: IconButton.styleFrom(
                    minimumSize: const Size(46, 46),
                    backgroundColor: Colors.white.withValues(alpha: 0.07),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: onEpisodes,
                  icon: const Icon(Icons.video_library_outlined, size: 22),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.valueListenable,
    required this.showRemaining,
    required this.onPlay,
    required this.onSeek,
    required this.onBack10,
    required this.onForward10,
    required this.onMegaSkip,
    required this.megaSkipLabel,
    required this.left,
    required this.right,
    required this.onControl,
    required this.valueFor,
    required this.activeFor,
    required this.showSeekButtons,
  });

  final ValueListenable<PlayerSnapshot> valueListenable;
  final bool showRemaining;
  final VoidCallback onPlay;
  final ValueChanged<Duration> onSeek;
  final VoidCallback onBack10;
  final VoidCallback onForward10;
  final VoidCallback onMegaSkip;
  final String megaSkipLabel;
  final List<PlayerControl> left;
  final List<PlayerControl> right;
  final ValueChanged<String> onControl;
  final String? Function(String id) valueFor;
  final bool Function(String id) activeFor;
  final bool showSeekButtons;

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.paddingOf(context).bottom;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: <Color>[Color(0x99000000), Color(0x00000000)],
          ),
        ),
        padding: EdgeInsets.fromLTRB(14, 64, 14, bottomInset + 8),
        child: ValueListenableBuilder<PlayerSnapshot>(
          valueListenable: valueListenable,
          builder: (BuildContext context, PlayerSnapshot value, Widget? _) {
            final Duration position = value.position;
            final Duration duration = value.duration;
            final Duration total =
                showRemaining ? duration - position : duration;
            final double max = duration.inMilliseconds.toDouble();
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        SizedBox(
                          width: 66,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              showRemaining
                                  ? '-${SubtitleParser.format(total)}'
                                  : SubtitleParser.format(position),
                              maxLines: 1,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                shadows: <Shadow>[
                                  Shadow(blurRadius: 3, color: Colors.black),
                                ],
                                fontFeatures: <FontFeature>[
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 3,
                              activeTrackColor: AppColors.accent,
                              inactiveTrackColor:
                                  Colors.white.withValues(alpha: 0.22),
                              thumbColor: Colors.white,
                              thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 6.5,
                              ),
                              overlayColor:
                                  AppColors.accent.withValues(alpha: 0.18),
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 17,
                              ),
                            ),
                            child: Slider(
                              key: const ValueKey<String>(
                                'player-seek-slider',
                              ),
                              value: max <= 0
                                  ? 0
                                  : position.inMilliseconds
                                      .clamp(0, duration.inMilliseconds)
                                      .toDouble(),
                              max: max <= 0 ? 1 : max,
                              onChanged: (double value) => onSeek(
                                Duration(milliseconds: value.round()),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 66,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              SubtitleParser.format(duration),
                              maxLines: 1,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                shadows: const <Shadow>[
                                  Shadow(blurRadius: 3, color: Colors.black),
                                ],
                                fontFeatures: const <FontFeature>[
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Tooltip(
                          message: 'Skip ahead',
                          child: Material(
                            color: Colors.white.withValues(alpha: 0.07),
                            borderRadius: BorderRadius.circular(99),
                            child: InkWell(
                              key: const ValueKey<String>(
                                'player-mega-skip',
                              ),
                              borderRadius: BorderRadius.circular(99),
                              onTap: onMegaSkip,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 6,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    const Icon(
                                      Icons.fast_forward_rounded,
                                      size: 15,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      megaSkipLabel,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        if (showSeekButtons) ...<Widget>[
                          _TransportButton(
                            tooltip: 'Back 10 seconds',
                            icon: Icons.replay_10_rounded,
                            onPressed: onBack10,
                          ),
                          const SizedBox(width: 22),
                        ],
                        _BigPlayButton(
                          playing: value.isPlaying,
                          onPressed: onPlay,
                        ),
                        if (showSeekButtons) ...<Widget>[
                          const SizedBox(width: 22),
                          _TransportButton(
                            tooltip: 'Forward 10 seconds',
                            icon: Icons.forward_10_rounded,
                            onPressed: onForward10,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                if (left.isNotEmpty || right.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              for (final PlayerControl control in left)
                                Padding(
                                  padding: const EdgeInsets.only(right: 7),
                                  child: _PlayerControlChip(
                                    control: control,
                                    value: valueFor(control.id),
                                    active: activeFor(control.id),
                                    onPressed: () => onControl(control.id),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (right.isNotEmpty) ...<Widget>[
                        const SizedBox(width: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            for (int index = 0; index < right.length; index++)
                              Padding(
                                padding: EdgeInsets.only(
                                  left: index == 0 ? 0 : 7,
                                ),
                                child: _PlayerControlChip(
                                  control: right[index],
                                  value: valueFor(right[index].id),
                                  active: activeFor(right[index].id),
                                  onPressed: () => onControl(right[index].id),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Circular glassy skip button either side of the main play button.
class _TransportButton extends StatelessWidget {
  const _TransportButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.08),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 50,
            height: 50,
            child: Icon(icon, size: 25, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

/// The oversized play/pause button. The accent glow marks the primary action
/// without making the whole dock noisy.
class _BigPlayButton extends StatelessWidget {
  const _BigPlayButton({required this.playing, required this.onPressed});

  final bool playing;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: playing ? 'Pause' : 'Play',
      child: Ink(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFF7C5CFF), AppColors.accent],
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: AppColors.accent.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: InkWell(
          key: const ValueKey<String>('player-play'),
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 64,
            height: 64,
            child: Icon(
              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: 38,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

/// A pill-shaped bottom-bar button. Controls with a live value (speed,
/// quality) show it beside the icon as compact chips; the rest stay
/// icon-only so five of them still fit above the seek bar.
class _PlayerControlChip extends StatelessWidget {
  const _PlayerControlChip({
    required this.control,
    required this.value,
    required this.active,
    required this.onPressed,
  });

  final PlayerControl control;
  final String? value;
  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final String? label = value == null || value!.trim().isEmpty ? null : value;
    return Tooltip(
      message: control.label,
      child: Material(
        color: active
            ? AppColors.accent.withValues(alpha: 0.2)
            : Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: ValueKey<String>('player-control-${control.id}'),
          borderRadius: BorderRadius.circular(14),
          onTap: onPressed,
          child: Container(
            constraints: const BoxConstraints(minHeight: 46),
            padding: EdgeInsets.fromLTRB(
              label == null ? 14 : 12,
              11,
              label == null ? 14 : 13,
              11,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: active
                    ? AppColors.accent.withValues(alpha: 0.45)
                    : Colors.white.withValues(alpha: 0.07),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  control.icon,
                  size: 21,
                  color: active ? AppColors.accent : Colors.white,
                ),
                if (label != null) ...<Widget>[
                  const SizedBox(width: 7),
                  Text(
                    label,
                    style: TextStyle(
                      color: active ? AppColors.accent : Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.1,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The Up Next card. It shows this instead of jumping episodes the moment
/// the credits start; Play now skips the wait and Cancel stays on the video.
class _UpNextCard extends StatelessWidget {
  const _UpNextCard({
    required this.title,
    required this.countdown,
    required this.onCancel,
    required this.onPlay,
  });

  final String title;
  final int countdown;
  final VoidCallback onCancel;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const ValueKey<String>('player-next-card'),
      color: const Color(0xF216161B),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: AppColors.accent.withValues(alpha: 0.38)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.skip_next_rounded,
                  size: 20,
                  color: AppColors.accent,
                ),
                const SizedBox(width: AppSpacing.x2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Up next · in ${countdown}s',
                        style: AppText.caption.copyWith(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.rowLabel,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.x2),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                TextButton(
                  key: const ValueKey<String>('player-next-cancel'),
                  onPressed: onCancel,
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: AppSpacing.x2),
                FilledButton(
                  key: const ValueKey<String>('player-next-now'),
                  onPressed: onPlay,
                  child: const Text('Play now'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EpisodeRow extends StatelessWidget {
  const _EpisodeRow({
    required this.episode,
    required this.current,
    required this.onTap,
  });

  final PlayerEpisode episode;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String? poster = episode.posterUrl;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: current
            ? AppColors.accent.withValues(alpha: 0.13)
            : Colors.white.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey<String>('player-episode-${episode.number}'),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: current
                    ? AppColors.accent.withValues(alpha: 0.55)
                    : Colors.white.withValues(alpha: 0.05),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 78,
                    height: 48,
                    child: poster == null || poster.isEmpty
                        ? _posterFallback()
                        : Image.network(
                            poster,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _posterFallback(),
                          ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              'Episode ${episode.number}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: current
                                    ? AppColors.accent
                                    : Colors.white.withValues(alpha: 0.5),
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                          if (current) ...<Widget>[
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.play_arrow_rounded,
                              size: 13,
                              color: AppColors.accent,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        episode.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          height: 1.25,
                        ),
                      ),
                      if (episode.description != null &&
                          episode.description!.trim().isNotEmpty) ...<Widget>[
                        const SizedBox(height: 3),
                        Text(
                          episode.description!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.42),
                            fontSize: 10.5,
                            height: 1.3,
                          ),
                        ),
                      ],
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

  Widget _posterFallback() {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            AppColors.accent.withValues(alpha: 0.35),
            const Color(0xFF24202F),
          ],
        ),
      ),
      child: const Center(
        child: Icon(
          Icons.movie_outlined,
          color: Colors.white70,
          size: 20,
        ),
      ),
    );
  }
}

class _RenderingOption extends StatelessWidget {
  const _RenderingOption({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      leading: Icon(
        icon,
        color: selected ? AppColors.accent : Colors.white70,
        size: 21,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: selected ? AppColors.accent : Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.4),
          fontSize: 11,
        ),
      ),
      trailing: selected
          ? const Icon(
              Icons.check_circle_rounded,
              color: AppColors.accent,
              size: 20,
            )
          : const Icon(
              Icons.circle_outlined,
              color: Colors.white24,
              size: 20,
            ),
      onTap: onTap,
    );
  }
}
