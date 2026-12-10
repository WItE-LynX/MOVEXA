import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../core/services/player_platform.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/mock_catalogue.dart';
import 'playback_source.dart';
import 'player_controls_config.dart';
import 'player_settings.dart';
import 'subtitle_parser.dart';
import 'wavy_seekbar.dart';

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

  @override
  State<LocalVideoPlayerScreen> createState() => _LocalVideoPlayerScreenState();
}

class _LocalVideoPlayerScreenState extends State<LocalVideoPlayerScreen> {
  VideoPlayerController? _controller;
  Timer? _hideTimer;
  Timer? _hudTimer;
  Timer? _batteryTimer;
  Timer? _sleepTimer;
  Timer? _exitTimer;
  final List<SubtitleCue> _cues = <SubtitleCue>[];

  String? _fileName;
  String? _subtitleName;
  int? _selectedSubtitle;
  int _selectedSource = 0;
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
  String? _hud;
  Duration? _dragTarget;
  double? _preLongSpeed;
  DateTime _lastSave = DateTime.fromMillisecondsSinceEpoch(0);
  // Playback position ticks arrive many times per second. Rebuilding the whole
  // player at that rate causes visible stutter on mid-range devices, so the
  // progress UI refreshes at most five times a second.
  DateTime _lastFrame = DateTime.fromMillisecondsSinceEpoch(0);
  bool _resumeChecked = false;
  AppSettingsController? _settingsCache;

  AppSettingsController get _settings => _settingsCache!;
  String get _title =>
      widget.title ?? widget.entry?.title.title ?? _fileName ?? 'Local video';

  /// The ladder under playback. A single `networkUrl` is wrapped so the player
  /// always has one consistent source model.
  List<PlaybackSource> get _sources {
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
  }

  @override
  void initState() {
    super.initState();
    _locked = false;
    unawaited(_loadBattery());
    _batteryTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _loadBattery(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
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
        final String audio = PlayerSettings.defaultAudio(_settings);
        _selectedSource = widget.initialSourceIndex ??
            PlaybackSource.bestMatchIndex(
              sources,
              quality: quality == 'Auto' ? null : quality,
              audio: audio == 'Auto' ? null : audio,
            );
        unawaited(_openResolvedSource(_selectedSource));
      } else if (widget.filePath != null) {
        _openFile(widget.filePath!);
      }
    });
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

  Future<void> _openFile(String path, {String? name}) async {
    await _openSource(
      name: name ?? path.split(Platform.pathSeparator).last,
      controller: () => VideoPlayerController.file(File(path)),
    );
  }

  VideoFormat? _formatHint(PlaybackSource source) {
    final String lower = source.url.toLowerCase();
    if (source.isDash || lower.contains('.mpd')) return VideoFormat.dash;
    if (lower.contains('.m3u8')) return VideoFormat.hls;
    return null;
  }

  Future<void> _openResolvedSource(
    int index, {
    bool keepPosition = false,
    bool manual = true,
  }) async {
    final List<PlaybackSource> sources = _sources;
    if (index < 0 || index >= sources.length) return;
    final PlaybackSource source = sources[index];
    if (manual) {
      _triedLinks.clear();
      _error = null;
    }
    _triedLinks.add(source.identity);
    final Duration? position = keepPosition
        ? (_controller?.value.position ?? Duration.zero)
        : null;
    final Uri? uri = Uri.tryParse(source.url);
    if (uri == null || !uri.hasScheme) {
      _failCurrentSource();
      return;
    }
    _selectedSource = index;
    await _openSource(
      name: source.name,
      controller: () => VideoPlayerController.networkUrl(
        uri,
        httpHeaders: source.requestHeaders,
        // DASH needs an explicit hint: Android's player does not sniff a
        // manifest URL the way it detects HLS. HLS is hinted only when the
        // address really is a playlist so a mislabelled MP4 still plays.
        formatHint: _formatHint(source),
      ),
      startAt: position,
      keepSubtitles: keepPosition,
    );
    if (!mounted || _error != null) return;
    if (!keepPosition) {
      // First open: mirror the old single-subtitle behaviour and start with
      // the first track the extension returned.
      if (widget.subtitles.isNotEmpty) {
        await _selectSubtitle(0);
      } else if (widget.subtitleUrl != null) {
        await _loadRemoteSubtitle(widget.subtitleUrl!);
      }
    } else {
      _showHud('Source · ${source.detailLabel}');
    }
  }

  Future<void> _selectSubtitle(int? index) async {
    if (!mounted) return;
    setState(() {
      _selectedSubtitle = index;
      _subtitleName = null;
      _cues.clear();
    });
    if (index == null || index < 0 || index >= widget.subtitles.length) return;
    final PlaybackSubtitle subtitle = widget.subtitles[index];
    await _loadRemoteSubtitle(subtitle.url, label: subtitle.label);
  }

  Future<void> _loadRemoteSubtitle(String url, {String? label}) async {
    try {
      final HttpClient client = HttpClient();
      try {
        final HttpClientRequest request = await client.getUrl(Uri.parse(url));
        final Map<String, String> headers =
            _currentSource?.requestHeaders ?? widget.httpHeaders;
        headers.forEach(request.headers.set);
        final HttpClientResponse response = await request.close();
        if (response.statusCode < 200 || response.statusCode >= 300) return;
        final String raw = await response.transform(utf8.decoder).join();
        final List<SubtitleCue> cues = SubtitleParser.parse(raw);
        if (!mounted || cues.isEmpty) return;
        setState(() {
          _cues
            ..clear()
            ..addAll(cues);
          _subtitleName = label ?? 'Extension subtitle';
        });
        _showHud('${cues.length} subtitle cues');
      } finally {
        client.close();
      }
    } catch (_) {
      // Subtitles are best-effort; playback continues without them.
    }
  }

  Future<void> _openSource({
    required String name,
    required VideoPlayerController Function() controller,
    Duration? startAt,
    bool keepSubtitles = false,
  }) async {
    final VideoPlayerController? old = _controller;
    _controller = null;
    await old?.dispose();
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
      _resumeChecked = startAt != null;
      _endHandled = false;
      if (!keepSubtitles) {
        _cues.clear();
        _subtitleName = null;
      }
      _fileName = name;
    });
    _lastSave = DateTime.now();
    final VideoPlayerController player = controller();
    _controller = player;
    player.addListener(_onController);
    try {
      await player.initialize();
      await player.setLooping(false);
      await player.setPlaybackSpeed(_speed);
      if (!mounted) return;
      setState(() => _loading = false);
      // Read the saved position before the first position update can overwrite
      // it, and keep playback paused while the resume prompt is open. A source
      // switch supplies [startAt] and never prompts.
      if (startAt != null) {
        if (startAt > Duration.zero && startAt < player.value.duration) {
          await player.seekTo(startAt);
        }
      } else {
        await _maybeResume(player);
      }
      if (!mounted) return;
      await player.play();
      _scheduleHide();
    } catch (_) {
      if (!mounted) return;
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

  void _onController() {
    final VideoPlayerController? controller = _controller;
    if (controller == null || !mounted) return;
    final DateTime now = DateTime.now();
    if (controller.value.hasError && _error == null) {
      _failCurrentSource();
      return;
    }
    if (now.difference(_lastFrame) > const Duration(milliseconds: 220)) {
      _lastFrame = now;
      setState(() {});
    }
    if (now.difference(_lastSave) > const Duration(seconds: 5)) {
      _lastSave = now;
      _saveProgress();
    }
    final VideoPlayerValue value = controller.value;
    if (!_endHandled &&
        value.isInitialized &&
        value.duration > Duration.zero &&
        !value.isPlaying &&
        value.position >= value.duration - const Duration(milliseconds: 400)) {
      _endHandled = true;
      _handleEnd();
    }
  }

  void _handleEnd() {
    if (_sleepAtEnd) {
      _sleepAtEnd = false;
      _sleepAt = null;
      _showHud('Sleep timer · playback stopped');
      return;
    }
    if (!PlayerSettings.autoplayNext(_settings) ||
        widget.onNextEpisode == null) {
      return;
    }
    final String label = widget.nextEpisodeTitle == null
        ? 'Next episode'
        : 'Next · ${widget.nextEpisodeTitle}';
    if (!PlayerSettings.nextEpisodePopup(_settings)) {
      _showHud(label);
      widget.onNextEpisode!();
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
    final VoidCallback? next = widget.onNextEpisode;
    if (next == null) return;
    if (_nextPending) {
      setState(() => _nextPending = false);
    }
    _showHud('Loading next episode…');
    next();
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
    return 'player.resume.${Uri.encodeComponent(id)}';
  }

  Future<void> _maybeResume(VideoPlayerController controller) async {
    if (_resumeChecked) return;
    _resumeChecked = true;
    final int millis = _settings.getPref<int>(_resumeKey(), 0);
    if (millis <= 5000) return;
    final Duration saved = Duration(milliseconds: millis);
    final Duration duration = controller.value.duration;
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
        await controller.seekTo(saved);
      } else {
        _settings.setPrefInt(_resumeKey(), 0);
      }
      return;
    }
    await controller.seekTo(saved);
  }

  void _saveProgress({bool finalSave = false}) {
    if (!_resumeChecked) return;
    final VideoPlayerController? controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final Duration position = controller.value.position;
    final Duration duration = controller.value.duration;
    if (duration <= Duration.zero) return;
    _settings.setPrefInt(_resumeKey(), position.inMilliseconds);
    if (widget.entry == null || !finalSave) return;
    final double percent = (position.inMilliseconds / duration.inMilliseconds)
        .clamp(0.0, 1.0)
        .toDouble();
    _settings.recordProgress(
      titleId: widget.entry!.id,
      contentType: widget.entry!.contentType,
      unit: 'Episode 1 · local file',
      percent: percent,
      positionSeconds: position.inSeconds,
    );
  }

  void _togglePlay() {
    final VideoPlayerController? controller = _controller;
    if (controller == null) return;
    if (controller.value.isPlaying) {
      controller.pause();
      _saveProgress(finalSave: true);
      _showControls();
    } else {
      if (_controller!.value.position >= _controller!.value.duration) {
        controller.seekTo(Duration.zero);
      }
      controller.play();
      _scheduleHide();
    }
    setState(() {});
  }

  void _seekRelative(int seconds) {
    final VideoPlayerController? controller = _controller;
    if (controller == null) return;
    final Duration target =
        controller.value.position + Duration(seconds: seconds);
    final Duration clamped = target < Duration.zero
        ? Duration.zero
        : target > controller.value.duration
            ? controller.value.duration
            : target;
    controller.seekTo(clamped);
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
      final VideoPlayerController? controller = _controller;
      if (controller == null || !controller.value.isPlaying) return;
      setState(() => _controls = false);
    });
  }

  void _showHud(String text) {
    _hudTimer?.cancel();
    setState(() => _hud = text);
    _hudTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _hud = null);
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
    final VideoPlayerController? controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final Duration duration = controller.value.duration;
    final Duration delta = Duration(
      milliseconds: (details.delta.dx * 90).round(),
    );
    final Duration base = _dragTarget ?? controller.value.position;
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
    _controller?.seekTo(target);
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
    final VideoPlayerController? controller = _controller;
    if (controller == null || !controller.value.isPlaying) return;
    _preLongSpeed = controller.value.playbackSpeed;
    controller.setPlaybackSpeed(2);
    _showHud('2× speed');
  }

  void _endLongPress() {
    final double? previous = _preLongSpeed;
    _preLongSpeed = null;
    if (previous == null) return;
    _controller?.setPlaybackSpeed(previous);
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
    final double? selected = await showModalBottomSheet<double>(
      context: context,
      backgroundColor: const Color(0xFF16161B),
      builder: (BuildContext context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Playback speed', style: AppText.title),
            ),
            for (final double value in options)
              ListTile(
                title: Text(PlayerSettings.speedLabel(value)),
                trailing:
                    value == _speed ? const Icon(Icons.check_rounded) : null,
                onTap: () => Navigator.of(context).pop(value),
              ),
          ],
        ),
      ),
    );
    if (selected == null) return;
    _speed = selected;
    await _controller?.setPlaybackSpeed(selected);
    if (mounted) setState(() {});
  }

  Future<void> _switchSource(int index) async {
    if (index == _selectedSource) return;
    await _openResolvedSource(index, keepPosition: true);
  }

  Future<void> _openSourcesSheet() async {
    final List<PlaybackSource> sources = _sources;
    if (sources.isEmpty) return;
    final int? selected = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: const Color(0xFF16161B),
      isScrollControlled: true,
      builder: (BuildContext context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.72,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: AppSpacing.x4),
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Text('Sources', style: AppText.title),
              ),
              for (int index = 0; index < sources.length; index++)
                ListTile(
                  key: ValueKey<String>('player-source-$index'),
                  leading: Icon(
                    index == _selectedSource
                        ? Icons.check_circle_rounded
                        : Icons.play_circle_outline_rounded,
                    color: index == _selectedSource
                        ? AppColors.accent
                        : AppColors.textSecondary,
                  ),
                  title: Text(
                    sources[index].detailLabel,
                    style: AppText.rowTitle,
                  ),
                  subtitle: Text(
                    sources[index].name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.rowSubtitle,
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
    final String? selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF16161B),
      builder: (BuildContext context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: AppSpacing.x4),
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text('Quality', style: AppText.title),
            ),
            ListTile(
              key: const ValueKey<String>('player-quality-auto'),
              title: const Text('Auto'),
              subtitle: const Text('Best available source'),
              trailing: _currentSource?.qualityLabel == 'Auto'
                  ? const Icon(Icons.check_rounded)
                  : null,
              onTap: () => Navigator.of(context).pop('Auto'),
            ),
            for (final String quality in ladder)
              ListTile(
                key: ValueKey<String>('player-quality-$quality'),
                title: Text(quality),
                trailing: _currentSource?.qualityLabel == quality
                    ? const Icon(Icons.check_rounded)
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

  Future<void> _openTracksSheet() async {
    final List<PlaybackSource> sources = _sources;
    final List<String> audioTracks = PlaybackSource.audioTracks(sources);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF16161B),
      isScrollControlled: true,
      builder: (BuildContext sheetContext) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setSheetState) {
          final double delay =
              _settings.getPref<double>('player.subtitleDelay', 0);
          void updateDelay(double value) {
            _settings.setPrefDouble(
              'player.subtitleDelay',
              value.clamp(-10, 10).toDouble(),
            );
            setSheetState(() {});
            setState(() {});
          }

          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.82,
              ),
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: AppSpacing.x4),
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
                    child: Text('Audio & subtitles', style: AppText.title),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, 6),
                    child: Text('Audio tracks'),
                  ),
                  if (audioTracks.isEmpty)
                    const ListTile(
                      title: Text('The source returned one audio track'),
                    )
                  else
                    for (final String audio in audioTracks)
                      ListTile(
                        key: ValueKey<String>('player-audio-$audio'),
                        leading: Icon(
                          _currentSource?.audioLabel == audio
                              ? Icons.check_circle_rounded
                              : Icons.volume_up_outlined,
                          color: _currentSource?.audioLabel == audio
                              ? AppColors.accent
                              : AppColors.textSecondary,
                        ),
                        title: Text(audio),
                        subtitle: Text(
                          _currentSource?.formatLabel ?? 'Source',
                        ),
                        onTap: () async {
                          final int index = PlaybackSource.bestMatchIndex(
                            sources,
                            audio: audio,
                          );
                          Navigator.of(sheetContext).pop();
                          if (index >= 0) await _switchSource(index);
                        },
                      ),
                  const Divider(height: 1),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 12, 20, 6),
                    child: Text('Subtitles'),
                  ),
                  ListTile(
                    key: const ValueKey<String>('player-subtitle-off'),
                    leading: Icon(
                      _subtitleName == null
                          ? Icons.check_circle_rounded
                          : Icons.subtitles_off_outlined,
                      color: _subtitleName == null
                          ? AppColors.accent
                          : AppColors.textSecondary,
                    ),
                    title: const Text('Off'),
                    onTap: () async {
                      Navigator.of(sheetContext).pop();
                      await _selectSubtitle(null);
                    },
                  ),
                  for (int index = 0; index < widget.subtitles.length; index++)
                    ListTile(
                      key: ValueKey<String>('player-subtitle-track-$index'),
                      leading: Icon(
                        _selectedSubtitle == index
                            ? Icons.check_circle_rounded
                            : Icons.subtitles_outlined,
                        color: _selectedSubtitle == index
                            ? AppColors.accent
                            : AppColors.textSecondary,
                      ),
                      title: Text(widget.subtitles[index].label),
                      subtitle: const Text('Extension track'),
                      onTap: () async {
                        Navigator.of(sheetContext).pop();
                        await _selectSubtitle(index);
                      },
                    ),
                  ListTile(
                    key: const ValueKey<String>('player-subtitle-file'),
                    leading: const Icon(Icons.folder_open_rounded),
                    title: const Text('Load subtitle file'),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      unawaited(_pickSubtitle());
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Subtitle delay',
                            style: AppText.rowLabel,
                          ),
                        ),
                        Text(
                          '${delay >= 0 ? '+' : ''}${delay.toStringAsFixed(1)} s',
                          style: AppText.rowSubtitle.copyWith(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        IconButton(
                          key: const ValueKey<String>('player-delay-minus'),
                          tooltip: 'Subtitles earlier',
                          onPressed: () => updateDelay(delay - 0.5),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        TextButton(
                          key: const ValueKey<String>('player-delay-reset'),
                          onPressed: () => updateDelay(0),
                          child: const Text('Reset'),
                        ),
                        IconButton(
                          key: const ValueKey<String>('player-delay-plus'),
                          tooltip: 'Subtitles later',
                          onPressed: () => updateDelay(delay + 0.5),
                          icon: const Icon(Icons.add_circle_outline),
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

  Future<void> _openMoreSheet() async {
    final PlayerControlsConfig layout = PlayerControlsConfig.load(_settings);
    final List<PlayerControl> hidden = _visibleControls(
      layout.hidden.where((String id) => id != 'info').toList(),
    );
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF16161B),
      isScrollControlled: true,
      builder: (BuildContext sheetContext) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setSheetState) {
          String sleepLabel = 'Off';
          if (_sleepAtEnd) {
            sleepLabel = 'End of video';
          } else if (_sleepAt != null) {
            final int minutes =
                _sleepAt!.difference(DateTime.now()).inMinutes + 1;
            sleepLabel = '$minutes min left';
          }
          return SafeArea(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: AppSpacing.x4),
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text('More', style: AppText.title),
                      ),
                      Text(sleepLabel, style: AppText.caption),
                    ],
                  ),
                ),
                if (hidden.isNotEmpty) ...<Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 2),
                    child: Text(
                      'Hidden controls',
                      style: AppText.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  for (final PlayerControl control in hidden)
                    ListTile(
                      key: ValueKey<String>(
                        'player-more-control-${control.id}',
                      ),
                      leading: Icon(control.icon),
                      title: Text(control.label),
                      subtitle: control.id == 'sleep'
                          ? Text(sleepLabel)
                          : const Text('Not on the player bars'),
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        _runControl(control.id);
                      },
                    ),
                  const SizedBox(height: AppSpacing.x2),
                ],
                SwitchListTile(
                  key: const ValueKey<String>('player-quality-label-switch'),
                  secondary: const Icon(Icons.hd_outlined),
                  title: const Text('Quality label'),
                  subtitle: const Text('Chip with the current quality'),
                  value: PlayerSettings.showQualityLabel(_settings),
                  onChanged: (bool value) {
                    _settings.setPrefBool('player.showQualityLabel', value);
                    setSheetState(() {});
                    setState(() {});
                  },
                ),
                SwitchListTile(
                  key: const ValueKey<String>('player-info-overlay-switch'),
                  secondary: const Icon(Icons.info_outline_rounded),
                  title: const Text('Player info overlay'),
                  subtitle: const Text('Source, format, audio and speed'),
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

  Future<void> _openSleepSheet() async {
    final int? minutes = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: const Color(0xFF101014),
      builder: (BuildContext context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: <Widget>[
            const ListTile(title: Text('Sleep timer')),
            for (final int value in <int>[15, 30, 45, 60])
              ListTile(
                title: Text('$value minutes'),
                onTap: () => Navigator.of(context).pop(value),
              ),
            ListTile(
              title: const Text('End of video'),
              onTap: () => Navigator.of(context).pop(-1),
            ),
            ListTile(
              title: const Text('Off'),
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
    final VoidCallback? next = widget.onNextEpisode;
    if (next == null) return;
    _showHud('Finding next episode…');
    _hideTimer?.cancel();
    next();
  }

  /// Controls whose button has something to do right now. Next episode only
  /// appears while an episode really follows, so the arranged layout never
  /// shows a dead button.
  List<PlayerControl> _visibleControls(List<String> ids) {
    return <PlayerControl>[
      for (final String id in ids)
        if (playerControlById(id) case final PlayerControl control)
          if (id != 'next' || widget.onNextEpisode != null) control,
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
      'quality' => _currentSource?.qualityLabel ?? 'Auto',
      _ => null,
    };
  }

  bool _controlActive(String id) {
    return switch (id) {
      'info' => PlayerSettings.infoOverlay(_settings),
      'sleep' => _sleepAt != null || _sleepAtEnd,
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
        _controller?.pause();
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
    _saveProgress(finalSave: true);
    _hideTimer?.cancel();
    _hudTimer?.cancel();
    _batteryTimer?.cancel();
    _sleepTimer?.cancel();
    _nextTimer?.cancel();
    _exitTimer?.cancel();
    _controller?.removeListener(_onController);
    _controller?.dispose();
    unawaited(_restoreSystemUi());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final VideoPlayerController? controller = _controller;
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
    if (_loading || controller == null) {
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
    if (!controller.value.isInitialized) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final PlayerControlsConfig layout = PlayerControlsConfig.load(_settings);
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
            ColoredBox(color: Colors.black, child: _video(controller)),
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _locked ? null : _showControls,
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
            _subtitle(controller),
            if (PlayerSettings.showQualityLabel(_settings) &&
                _currentSource != null)
              Positioned(
                top: MediaQuery.paddingOf(context).top +
                    (_controls ? 64 : AppSpacing.x2),
                right: AppSpacing.x3,
                child: IgnorePointer(
                  child: DecoratedBox(
                    key: const ValueKey<String>('player-quality-label'),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      child: Text(
                        _currentSource!.qualityLabel == 'Auto'
                            ? _currentSource!.formatLabel
                            : _currentSource!.qualityLabel,
                        style: AppText.caption.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (infoVisible)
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
            if (_hud != null)
              Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.66),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.x4,
                      vertical: AppSpacing.x2,
                    ),
                    child: Text(_hud!, style: AppText.rowLabel),
                  ),
                ),
              ),
            if (_nextPending)
              Positioned(
                left: AppSpacing.x4,
                right: AppSpacing.x4,
                bottom: MediaQuery.paddingOf(context).bottom +
                    (_controls ? 200 : AppSpacing.x4),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: _UpNextCard(
                      title: widget.nextEpisodeTitle ?? 'Next episode',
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
                onSubtitle: _openTracksSheet,
                canSubtitles: subtitleFallback,
                controls: _visibleControls(layout.top),
                onControl: _runControl,
                activeFor: _controlActive,
                canLock: PlayerSettings.lockControls(_settings),
                onLock: () {
                  setState(() {
                    _locked = true;
                    _controls = false;
                  });
                  _hideTimer?.cancel();
                },
              ),
              _BottomBar(
                controller: controller,
                showRemaining: PlayerSettings.showRemaining(_settings),
                onPlay: _togglePlay,
                onSeek: (Duration value) => controller.seekTo(value),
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
                wavySeekbar: PlayerSettings.wavySeekbar(_settings),
              ),
            ],
            if (_locked)
              Positioned(
                left: AppSpacing.x4,
                top: MediaQuery.paddingOf(context).top + AppSpacing.x4,
                child: IconButton.filledTonal(
                  key: const ValueKey<String>('player-unlock'),
                  tooltip: 'Unlock controls',
                  onPressed: () {
                    setState(() {
                      _locked = false;
                      _controls = true;
                    });
                    _scheduleHide();
                  },
                  icon: const Icon(Icons.lock_outline_rounded),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _video(VideoPlayerController controller) {
    final double videoWidth =
        controller.value.size.width <= 0 ? 16 : controller.value.size.width;
    final double videoHeight =
        controller.value.size.height <= 0 ? 9 : controller.value.size.height;
    final Widget player = SizedBox(
      width: videoWidth,
      height: videoHeight,
      child: VideoPlayer(controller),
    );
    switch (PlayerSettings.aspect(_settings)) {
      case PlayerAspect.fit:
        return Center(
          child: AspectRatio(
            aspectRatio: controller.value.aspectRatio <= 0
                ? 16 / 9
                : controller.value.aspectRatio,
            child: VideoPlayer(controller),
          ),
        );
      case PlayerAspect.fill:
        return SizedBox.expand(
          child: FittedBox(fit: BoxFit.cover, child: player),
        );
      case PlayerAspect.stretch:
        return SizedBox.expand(
          child: FittedBox(fit: BoxFit.fill, child: player),
        );
      case PlayerAspect.ratio169:
        return Center(
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: FittedBox(fit: BoxFit.contain, child: player),
          ),
        );
      case PlayerAspect.ratio43:
        return Center(
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: FittedBox(fit: BoxFit.contain, child: player),
          ),
        );
    }
  }

  Widget _subtitle(VideoPlayerController controller) {
    if (_cues.isEmpty) return const SizedBox.shrink();
    final SubtitlePosition position =
        PlayerSettings.subtitlePosition(_settings);
    final double bottom = position == SubtitlePosition.bottom
        ? (_controls ? 108 : 28)
        : position == SubtitlePosition.lower
            ? (_controls ? 190 : 120)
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
        child: ValueListenableBuilder<VideoPlayerValue>(
          valueListenable: controller,
          builder: (BuildContext context, VideoPlayerValue value, Widget? _) {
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
    required this.canLock,
    required this.onLock,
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
  final bool canLock;
  final VoidCallback onLock;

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
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.rowLabel,
                  ),
                  if (subtitleName != null)
                    Text(
                      'Subtitles · $subtitleName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption,
                    ),
                ],
              ),
            ),
            if (showClock) Text(clock, style: AppText.caption),
            if (showBattery && battery != null) ...<Widget>[
              const SizedBox(width: AppSpacing.x2),
              Icon(Icons.battery_std_rounded,
                  size: 16, color: AppColors.textSecondary),
              Text('$battery%', style: AppText.caption),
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
                        IconButton(
                          key: ValueKey<String>('player-control-${control.id}'),
                          tooltip: control.label,
                          onPressed: () => onControl(control.id),
                          icon: Icon(
                            control.icon,
                            color: activeFor(control.id)
                                ? AppColors.accent
                                : Colors.white,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            if (canSubtitles)
              IconButton(
                key: const ValueKey<String>('player-subtitle'),
                tooltip: 'Load subtitles',
                onPressed: onSubtitle,
                icon: const Icon(Icons.subtitles_outlined),
              ),
            if (canLock)
              IconButton(
                key: const ValueKey<String>('player-lock'),
                tooltip: 'Lock controls',
                onPressed: onLock,
                icon: const Icon(Icons.lock_open_rounded),
              ),
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.controller,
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
    required this.wavySeekbar,
  });

  final VideoPlayerController controller;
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
  final bool wavySeekbar;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: <Color>[Color(0xCC000000), Color(0x00000000)],
          ),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.x4,
          AppSpacing.x6,
          AppSpacing.x4,
          MediaQuery.paddingOf(context).bottom + AppSpacing.x3,
        ),
        child: ValueListenableBuilder<VideoPlayerValue>(
          valueListenable: controller,
          builder: (BuildContext context, VideoPlayerValue value, Widget? _) {
            final Duration position = value.position;
            final Duration duration = value.duration;
            final Duration total =
                showRemaining ? duration - position : duration;
            final double max = duration.inMilliseconds.toDouble();
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      showRemaining
                          ? '-${SubtitleParser.format(total)}'
                          : SubtitleParser.format(position),
                      style: AppText.caption,
                    ),
                    Expanded(
                      child: wavySeekbar
                          ? WavySeekBar(
                              key: const ValueKey<String>('player-seek-slider'),
                              position: position,
                              duration: duration,
                              onSeek: onSeek,
                            )
                          : Slider(
                              key: const ValueKey<String>('player-seek-slider'),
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
                    Text(
                      SubtitleParser.format(duration),
                      style: AppText.caption,
                    ),
                    TextButton.icon(
                      key: const ValueKey<String>('player-mega-skip'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: onMegaSkip,
                      icon: const Icon(Icons.fast_forward_rounded, size: 17),
                      label: Text(megaSkipLabel, style: AppText.caption),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    if (showSeekButtons) ...<Widget>[
                      IconButton(
                        tooltip: 'Back 10 seconds',
                        onPressed: onBack10,
                        icon: const Icon(Icons.replay_10_rounded),
                      ),
                      const SizedBox(width: AppSpacing.x3),
                    ],
                    IconButton.filled(
                      key: const ValueKey<String>('player-play'),
                      tooltip: value.isPlaying ? 'Pause' : 'Play',
                      iconSize: 34,
                      onPressed: onPlay,
                      icon: Icon(
                        value.isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                    ),
                    if (showSeekButtons) ...<Widget>[
                      const SizedBox(width: AppSpacing.x3),
                      IconButton(
                        tooltip: 'Forward 10 seconds',
                        onPressed: onForward10,
                        icon: const Icon(Icons.forward_10_rounded),
                      ),
                    ],
                  ],
                ),
                if (left.isNotEmpty || right.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.x1),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: <Widget>[
                            for (final PlayerControl control in left)
                              _PlayerControlChip(
                                control: control,
                                value: valueFor(control.id),
                                active: activeFor(control.id),
                                onPressed: () => onControl(control.id),
                              ),
                          ],
                        ),
                      ),
                      if (right.isNotEmpty) ...<Widget>[
                        const SizedBox(width: 8),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: <Widget>[
                            for (final PlayerControl control in right)
                              _PlayerControlChip(
                                control: control,
                                value: valueFor(control.id),
                                active: activeFor(control.id),
                                onPressed: () => onControl(control.id),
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

/// A pill-shaped bottom-bar button. Controls with a live value (speed,
/// quality) show it beside the icon the way Zangetsu's chips do; the rest stay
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
    final String? label = value;
    return Tooltip(
      message: control.label,
      child: Material(
        color: active
            ? AppColors.accent.withValues(alpha: 0.22)
            : Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          key: ValueKey<String>('player-control-${control.id}'),
          borderRadius: BorderRadius.circular(18),
          onTap: onPressed,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              label == null ? 9 : 10,
              7,
              label == null ? 9 : 11,
              7,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  control.icon,
                  size: 18,
                  color: active ? AppColors.accent : Colors.white,
                ),
                if (label != null) ...<Widget>[
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: AppText.caption.copyWith(
                      color: active ? AppColors.accent : Colors.white,
                      fontWeight: FontWeight.w600,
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

/// The Up Next card. Zangetsu shows this instead of jumping episodes the moment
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
