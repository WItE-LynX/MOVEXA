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
import 'player_settings.dart';
import 'subtitle_parser.dart';

/// S31 - local media player (CR-43c).
///
/// The only source is a video file the user picks with the Android system
/// picker. There is no provider, resolver, scraper or network request.
class LocalVideoPlayerScreen extends StatefulWidget {
  const LocalVideoPlayerScreen({
    super.key,
    this.entry,
    this.filePath,
    this.title,
  });

  final CatalogueEntry? entry;
  final String? filePath;
  final String? title;

  @override
  State<LocalVideoPlayerScreen> createState() =>
      _LocalVideoPlayerScreenState();
}

class _LocalVideoPlayerScreenState extends State<LocalVideoPlayerScreen> {
  VideoPlayerController? _controller;
  Timer? _hideTimer;
  Timer? _hudTimer;
  Timer? _batteryTimer;
  final List<SubtitleCue> _cues = <SubtitleCue>[];

  String? _filePath;
  String? _fileName;
  String? _subtitleName;
  bool _loading = false;
  String? _error;
  bool _controls = true;
  bool _locked = false;
  double _speed = 1;
  double _brightness = 0.9;
  double _volume = 0.5;
  int? _battery;
  String? _hud;
  Duration? _dragTarget;
  double? _preLongSpeed;
  DateTime _lastFrame = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastSave = DateTime.fromMillisecondsSinceEpoch(0);
  bool _resumeChecked = false;
  AppSettingsController? _settingsCache;

  AppSettingsController get _settings => _settingsCache!;
  String get _title =>
      widget.title ?? widget.entry?.title.title ?? _fileName ?? 'Local video';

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
      if (widget.filePath != null) {
        _openFile(widget.filePath!);
      } else {
        _pickVideo();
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

  Future<void> _pickVideo() async {
    try {
      final PlatformFile? file = await FilePicker.pickFile(
        type: FileType.video,
        dialogTitle: 'Choose a video',
      );
      if (file == null) return;
      final String? path = file.path;
      if (path != null) {
        await _openFile(path, name: file.name);
        return;
      }
      // Android's Storage Access Framework may grant a content:// URI instead
      // of a filesystem path. video_player reads it without a storage
      // permission, so the picker result is still playable.
      final Uri uri = file.uri;
      if (uri.scheme == 'content') {
        await _openUri(uri, name: file.name);
        return;
      }
      if (mounted) {
        setState(() => _error = 'That file has no readable local path.');
      }
    } on PlatformException {
      if (mounted) setState(() => _error = 'The system picker is unavailable.');
    } on UnimplementedError {
      // Widget tests and platforms without the plugin still render the picker
      // screen instead of failing the route.
      if (mounted) setState(() => _error = 'The system picker is unavailable.');
    }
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
      sourceLabel: path,
      controller: () => VideoPlayerController.file(File(path)),
    );
  }

  Future<void> _openUri(Uri uri, {String? name}) async {
    await _openSource(
      name: name ?? uri.pathSegments.lastOrNull ?? 'Local video',
      sourceLabel: uri.toString(),
      controller: () => VideoPlayerController.contentUri(uri),
    );
  }

  Future<void> _openSource({
    required String name,
    required String sourceLabel,
    required VideoPlayerController Function() controller,
  }) async {
    final VideoPlayerController? old = _controller;
    _controller = null;
    await old?.dispose();
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
      _resumeChecked = false;
      _cues.clear();
      _subtitleName = null;
      _fileName = name;
      _filePath = sourceLabel;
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
      // it, and keep playback paused while the resume prompt is open.
      await _maybeResume(player);
      if (!mounted) return;
      await player.play();
      _scheduleHide();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'This file could not be opened. Pick another local video.';
      });
    }
  }

  void _onController() {
    final VideoPlayerController? controller = _controller;
    if (controller == null || !mounted) return;
    final DateTime now = DateTime.now();
    if (controller.value.hasError && _error == null) {
      setState(() => _error = controller.value.errorDescription ?? 'Playback error');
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
  }

  String _resumeKey() {
    final String id = widget.entry?.id ?? _fileName ?? 'local';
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
    final Duration target = controller.value.position +
        Duration(seconds: seconds);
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
      final double sensitivity = PlayerSettings.brightnessSensitivity(_settings);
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
    if (!PlayerSettings.gestures(_settings) || _locked) return;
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
    if (!PlayerSettings.gestures(_settings) || _locked) return;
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
    const List<String> modes = <String>['Fit', 'Fill', 'Stretch', '16:9', '4:3'];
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
                trailing: value == _speed
                    ? const Icon(Icons.check_rounded)
                    : null,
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

  @override
  void dispose() {
    _saveProgress(finalSave: true);
    _hideTimer?.cancel();
    _hudTimer?.cancel();
    _batteryTimer?.cancel();
    _controller?.removeListener(_onController);
    _controller?.dispose();
    unawaited(_restoreSystemUi());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final VideoPlayerController? controller = _controller;
    if (_filePath == null && !_loading) {
      return _PickerScaffold(
        title: _title,
        error: _error,
        onPick: _pickVideo,
        onBack: () => Navigator.of(context).maybePop(),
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
            retryLabel: 'Pick another file',
            onRetry: _pickVideo,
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

    return Scaffold(
      key: const ValueKey<String>('local-video-player'),
      backgroundColor: Colors.black,
      body: PopScope(
        onPopInvokedWithResult: (bool didPop, Object? result) {
          if (!didPop) _saveProgress(finalSave: true);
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
            if (_controls && !_locked) ...<Widget>[
              _TopBar(
                title: _title,
                subtitleName: _subtitleName,
                showClock: PlayerSettings.showClock(_settings),
                showBattery: PlayerSettings.showBattery(_settings),
                battery: _battery,
                onBack: () => Navigator.of(context).maybePop(),
                onSubtitle: _pickSubtitle,
                canSubtitles: PlayerSettings.showSubtitlesControl(_settings),
                onSpeed: _openSpeedSheet,
                onAspect: _cycleAspect,
                aspect: _settings.getPref<String>('player.aspect', 'Fit'),
                speed: _speed,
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
    final double videoWidth = controller.value.size.width <= 0
        ? 16
        : controller.value.size.width;
    final double videoHeight = controller.value.size.height <= 0
        ? 9
        : controller.value.size.height;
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
    final SubtitlePosition position = PlayerSettings.subtitlePosition(_settings);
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
      milliseconds:
          (PlayerSettings.subtitleDelay(_settings) * 1000).round(),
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
                          Shadow(offset: Offset(-1.4, -1.4), color: Colors.black),
                          Shadow(offset: Offset(1.4, -1.4), color: Colors.black),
                          Shadow(offset: Offset(-1.4, 1.4), color: Colors.black),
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

class _PickerScaffold extends StatelessWidget {
  const _PickerScaffold({
    required this.title,
    required this.error,
    required this.onPick,
    required this.onBack,
  });

  final String title;
  final String? error;
  final VoidCallback onPick;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey<String>('local-player-picker'),
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                IconButton(
                  tooltip: 'Back',
                  onPressed: onBack,
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.rowTitle,
                  ),
                ),
              ],
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.x6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.video_library_outlined,
                        size: 56,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(height: AppSpacing.x4),
                      Text(
                        'Play a local video',
                        textAlign: TextAlign.center,
                        style: AppText.title,
                      ),
                      const SizedBox(height: AppSpacing.x2),
                      Text(
                        'MOVEXA plays only the video file you pick with the '
                        'system picker. Nothing is uploaded or resolved from '
                        'the internet.',
                        textAlign: TextAlign.center,
                        style: AppText.body,
                      ),
                      if (error != null) ...<Widget>[
                        const SizedBox(height: AppSpacing.x3),
                        Text(
                          error!,
                          textAlign: TextAlign.center,
                          style: AppText.caption.copyWith(
                            color: AppColors.warning,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.x5),
                      FilledButton.icon(
                        key: const ValueKey<String>('player-pick-video'),
                        onPressed: onPick,
                        icon: const Icon(Icons.folder_open_rounded),
                        label: const Text('Choose video file'),
                      ),
                      const SizedBox(height: AppSpacing.x2),
                      Text(
                        'Subtitle files can be added from the player controls.',
                        textAlign: TextAlign.center,
                        style: AppText.caption.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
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
    required this.onSpeed,
    required this.onAspect,
    required this.aspect,
    required this.speed,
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
  final VoidCallback onSpeed;
  final VoidCallback onAspect;
  final String aspect;
  final double speed;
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
              Icon(Icons.battery_std_rounded, size: 16, color: AppColors.textSecondary),
              Text('$battery%', style: AppText.caption),
            ],
            if (canSubtitles)
              IconButton(
                key: const ValueKey<String>('player-subtitle'),
                tooltip: 'Load subtitles',
                onPressed: onSubtitle,
                icon: const Icon(Icons.subtitles_outlined),
              ),
            TextButton(
              key: const ValueKey<String>('player-aspect'),
              onPressed: onAspect,
              child: Text(aspect),
            ),
            TextButton(
              key: const ValueKey<String>('player-speed'),
              onPressed: onSpeed,
              child: Text(PlayerSettings.speedLabel(speed)),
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
  });

  final VideoPlayerController controller;
  final bool showRemaining;
  final VoidCallback onPlay;
  final ValueChanged<Duration> onSeek;
  final VoidCallback onBack10;
  final VoidCallback onForward10;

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
                      child: Slider(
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
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    IconButton(
                      tooltip: 'Back 10 seconds',
                      onPressed: onBack10,
                      icon: const Icon(Icons.replay_10_rounded),
                    ),
                    const SizedBox(width: AppSpacing.x3),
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
                    const SizedBox(width: AppSpacing.x3),
                    IconButton(
                      tooltip: 'Forward 10 seconds',
                      onPressed: onForward10,
                      icon: const Icon(Icons.forward_10_rounded),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
