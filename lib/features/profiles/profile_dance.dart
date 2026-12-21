import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// CR-53 dance manifest. The clip is 20.1 s; 240 frames at 12 fps give a
/// 20 s loop.
const int profileDanceFrameCount = 240;
const double profileDanceFps = 12;
const int profileDanceStillFrame = 60;
const double profileDanceAspect = 386 / 360;
const int _profileDanceNativeWidth = 360;
const int _profileDanceNativeHeight = 386;

String profileDanceFrameAsset(int index) {
  final int frame = index % profileDanceFrameCount;
  return 'assets/dance/f_${(frame + 1).toString().padLeft(3, '0')}.webp';
}

/// Character-only dance loop from the supplied green-screen clip.
///
/// One controller, one [RepaintBoundary] and a bounded sliding window of
/// decoded frames: the frames ahead of the playhead are decoded before they
/// are needed, so a slow WebP decode never blanks or stalls the loop. Only
/// the current frame, the frames in the window around it and the last frame
/// that was actually painted (as a fallback while the next one decodes) are
/// kept in memory.
/// Playback pauses whenever the tab is not the active dock tab (`TickerMode`),
/// the app is backgrounded, Reduce motion is on, Performance mode is on or the
/// Settings toggle is off. In those cases a single still frame is shown.
class ProfileDance extends StatefulWidget {
  const ProfileDance({
    super.key,
    this.enabled = true,
    this.reduceMotion = false,
    this.width = 260,
    this.stillFrame = profileDanceStillFrame,
  });

  final bool enabled;
  final bool reduceMotion;
  final double width;
  final int stillFrame;

  @override
  State<ProfileDance> createState() => _ProfileDanceState();
}

class _ProfileDanceState extends State<ProfileDance>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  /// Frames decoded ahead of the playhead. At 12 fps this is a little over a
  /// second of buffer, enough to ride out slow decodes and tab resumes.
  static const int _aheadFrames = 14;

  /// Frames kept behind the playhead so the previous frame stays available if
  /// the next tick arrives before its successor has finished decoding.
  static const int _behindFrames = 2;

  /// Parallel decodes. Keeps the first wave of a resume short without flooding
  /// the UI thread with a dozen simultaneous WebP decodes.
  static const int _maxConcurrentLoads = 4;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 20000),
  );
  final Map<int, ui.Image> _frames = <int, ui.Image>{};
  final Set<int> _loading = <int>{};
  final List<int> _queue = <int>[];
  final Set<int> _wanted = <int>{};
  final List<ui.Image> _retired = <ui.Image>[];
  bool _disposeScheduled = false;
  bool _disposed = false;
  int _frame = 0;
  int _lastRendered = 0;
  int? _decodeWidth;
  int? _decodeHeight;
  bool _tickerMode = true;
  bool _resumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _resumed = WidgetsBinding.instance.lifecycleState !=
            AppLifecycleState.paused &&
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.detached;
    _controller.addListener(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerMode = TickerMode.valuesOf(context).enabled;
    _updateDecodeSize();
    _sync();
  }

  /// Bounds the decoded bitmaps to the pixels the sprite can actually occupy.
  /// Frames are never upscaled past their native size.
  void _updateDecodeSize() {
    final double pixelRatio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    final int target = (widget.width * pixelRatio).ceil();
    if (target <= 0 || target >= _profileDanceNativeWidth) {
      _decodeWidth = null;
      _decodeHeight = null;
      return;
    }
    _decodeWidth = target;
    _decodeHeight = (target * profileDanceAspect)
        .round()
        .clamp(1, _profileDanceNativeHeight);
  }

  @override
  void didUpdateWidget(covariant ProfileDance oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled ||
        oldWidget.reduceMotion != widget.reduceMotion ||
        oldWidget.stillFrame != widget.stillFrame ||
        oldWidget.width != widget.width) {
      if (oldWidget.width != widget.width) _updateDecodeSize();
      _sync();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    _sync();
  }

  bool get _shouldPlay =>
      widget.enabled && !widget.reduceMotion && _tickerMode && _resumed;

  void _sync() {
    if (!mounted) return;
    if (!widget.enabled) {
      if (_controller.isAnimating) _controller.stop();
      return;
    }
    if (_shouldPlay) {
      if (!_controller.isAnimating) {
        // Resume from the frame that is actually on screen (the still frame
        // after a pause) and fill the lookahead window before restarting, so
        // playback never jumps ahead of the decoded frames.
        final double start = (_frame + 0.5) / profileDanceFrameCount;
        if ((_controller.value - start).abs() > 1e-9) {
          _controller.value = start;
        }
        _loadAround(_frame);
        _controller.repeat();
      }
    } else {
      if (_controller.isAnimating) _controller.stop();
      final int still = widget.stillFrame % profileDanceFrameCount;
      if (_frame != still) {
        setState(() => _frame = still);
      }
      _loadAround(still);
    }
  }

  void _onTick() {
    if (!mounted || !widget.enabled || !_shouldPlay) return;
    final int next = (_controller.value * profileDanceFrameCount)
            .floor()
            .clamp(0, profileDanceFrameCount - 1) %
        profileDanceFrameCount;
    if (next == _frame) return;
    setState(() => _frame = next);
    _loadAround(next);
  }

  void _loadAround(int index) {
    final int current = index % profileDanceFrameCount;
    final List<int> order;
    if (widget.enabled && _shouldPlay) {
      order = <int>[
        current,
        for (int offset = 1; offset <= _aheadFrames; offset++)
          (current + offset) % profileDanceFrameCount,
        for (int offset = 1; offset <= _behindFrames; offset++)
          (current - offset) % profileDanceFrameCount,
      ];
    } else {
      final int still = widget.stillFrame % profileDanceFrameCount;
      order = <int>[
        still,
        (still + 1) % profileDanceFrameCount,
        (still + 2) % profileDanceFrameCount,
      ];
    }
    final Set<int> keep = order.toSet();
    // Keep the last painted frame as a fallback until a fresh one replaces it.
    if (_frames.containsKey(_lastRendered)) keep.add(_lastRendered);
    _wanted
      ..clear()
      ..addAll(keep);
    _frames.removeWhere((int key, ui.Image image) {
      if (keep.contains(key)) return false;
      // The old frame may still be referenced by the widget tree for the rest
      // of this frame. Retire it and dispose only after the replacement has
      // been built and painted, otherwise RawImage paints a disposed image
      // and the dance freezes.
      _retire(image);
      return true;
    });
    for (final int frame in order) {
      _ensure(frame);
    }
    _pumpQueue(urgent: current);
  }

  void _retire(ui.Image image) {
    if (_disposed) {
      image.dispose();
      return;
    }
    _retired.add(image);
    if (_disposeScheduled) return;
    _disposeScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _disposeRetired());
  }

  void _disposeRetired() {
    _disposeScheduled = false;
    if (_retired.isEmpty) return;
    final List<ui.Image> images = List<ui.Image>.of(_retired);
    _retired.clear();
    for (final ui.Image image in images) {
      image.dispose();
    }
  }

  /// Queues [index] for decoding when it is not cached or already in flight.
  void _ensure(int index) {
    if (_frames.containsKey(index) ||
        _loading.contains(index) ||
        _queue.contains(index)) {
      return;
    }
    _queue.add(index);
  }

  void _pumpQueue({int? urgent}) {
    if (_disposed || !mounted) return;
    _queue.removeWhere(
      (int index) => !_wanted.contains(index) || _frames.containsKey(index),
    );
    // The frame that belongs on screen right now jumps the queue even when the
    // prefetch slots are still busy with frames from an older position (for
    // example after a fast scrub, tab resume or a dropped tick). Otherwise the
    // visible frame waits behind prefetches that are no longer relevant.
    if (urgent != null &&
        _wanted.contains(urgent) &&
        !_frames.containsKey(urgent) &&
        !_loading.contains(urgent)) {
      _queue.remove(urgent);
      _loading.add(urgent);
      unawaited(_decode(urgent));
    }
    while (_loading.length < _maxConcurrentLoads && _queue.isNotEmpty) {
      _queue.sort(
        (int a, int b) => _loadPriority(a).compareTo(_loadPriority(b)),
      );
      final int index = _queue.removeAt(0);
      _loading.add(index);
      unawaited(_decode(index));
    }
  }

  /// Frames closest ahead of the playhead decode first; the few frames behind
  /// it only fill idle slots.
  int _loadPriority(int index) {
    final int delta = (index - _frame) % profileDanceFrameCount;
    return delta <= _aheadFrames ? delta : 1000 + delta;
  }

  Future<void> _decode(int index) async {
    ui.Codec? codec;
    try {
      final ByteData data =
          await rootBundle.load(profileDanceFrameAsset(index));
      codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
        targetWidth: _decodeWidth,
        targetHeight: _decodeHeight,
      );
      final ui.FrameInfo info = await codec.getNextFrame();
      codec.dispose();
      codec = null;
      if (!mounted ||
          _disposed ||
          _frames.containsKey(index) ||
          !_wanted.contains(index)) {
        info.image.dispose();
        return;
      }
      _frames[index] = info.image;
      if (index == _frame) setState(() {});
    } catch (_) {
      // A transient decode failure must not poison the frame: it stays out of
      // the cache and is queued again by the next window update.
    } finally {
      codec?.dispose();
      _loading.remove(index);
      _pumpQueue();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _queue.clear();
    _loading.clear();
    _wanted.clear();
    WidgetsBinding.instance.removeObserver(this);
    _controller
      ..removeListener(_onTick)
      ..dispose();
    for (final ui.Image image in _retired) {
      image.dispose();
    }
    _retired.clear();
    for (final ui.Image image in _frames.values) {
      image.dispose();
    }
    _frames.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return const SizedBox.shrink();
    int shown = _frame;
    if (!_frames.containsKey(shown) && _frames.containsKey(_lastRendered)) {
      shown = _lastRendered;
    }
    final ui.Image? image = _frames[shown];
    if (image != null) _lastRendered = shown;
    final double height = widget.width * profileDanceAspect;
    return RepaintBoundary(
      key: const ValueKey<String>('profile-dance'),
      child: SizedBox(
        width: widget.width,
        height: height,
        child: Semantics(
          image: true,
          label: 'Anime character dance animation',
          child: image == null
              ? const SizedBox.shrink()
              : RawImage(
                  key: ValueKey<String>('profile-dance-frame-$shown'),
                  image: image,
                  width: widget.width,
                  height: height,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                ),
        ),
      ),
    );
  }
}
