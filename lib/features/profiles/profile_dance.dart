import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// CR-53 dance manifest. The clip is 20.1 s; 240 frames at 12 fps give a
/// 20 s loop. See `docs/BATCH_A3_DECISIONS.md` A3-D13 for the cut and budget.
const int profileDanceFrameCount = 240;
const double profileDanceFps = 12;
const int profileDanceStillFrame = 60;
const double profileDanceAspect = 386 / 360;

String profileDanceFrameAsset(int index) {
  final int frame = index % profileDanceFrameCount;
  return 'assets/dance/f_${(frame + 1).toString().padLeft(3, '0')}.webp';
}

/// Character-only dance loop from the supplied green-screen clip.
///
/// One controller, one [RepaintBoundary] and a bounded decoded-frame cache:
/// only the current frame, the two frames ahead and the still frame are kept.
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
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 20000),
  );
  final Map<int, ui.Image> _frames = <int, ui.Image>{};
  final Set<int> _loading = <int>{};
  final Set<int> _wanted = <int>{};
  final List<ui.Image> _retired = <ui.Image>[];
  bool _disposeScheduled = false;
  bool _disposed = false;
  int _frame = 0;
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
    _loadAround(0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerMode = TickerMode.valuesOf(context).enabled;
    _sync();
  }

  @override
  void didUpdateWidget(covariant ProfileDance oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled ||
        oldWidget.reduceMotion != widget.reduceMotion ||
        oldWidget.stillFrame != widget.stillFrame) {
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
      if (!_controller.isAnimating) _controller.repeat();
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
    final int a = index % profileDanceFrameCount;
    final int b = (a + 1) % profileDanceFrameCount;
    final int c = (a + 2) % profileDanceFrameCount;
    final Set<int> keep = <int>{a, b, c};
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
    _ensure(a);
    _ensure(b);
    _ensure(c);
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

  Future<void> _ensure(int index) async {
    if (_frames.containsKey(index) || _loading.contains(index)) return;
    _loading.add(index);
    ui.Codec? codec;
    try {
      final ByteData data =
          await rootBundle.load(profileDanceFrameAsset(index));
      codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
      );
      final ui.FrameInfo info = await codec.getNextFrame();
      codec.dispose();
      codec = null;
      if (!mounted ||
          _disposed ||
          !_wanted.contains(index) ||
          _frames.containsKey(index)) {
        info.image.dispose();
        return;
      }
      _frames[index] = info.image;
      if (index == _frame) setState(() {});
    } catch (_) {
      // A missing frame leaves the transparent placeholder; the caption and
      // share action stay usable.
    } finally {
      codec?.dispose();
      _loading.remove(index);
    }
  }

  @override
  void dispose() {
    _disposed = true;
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
    final ui.Image? image = _frames[_frame];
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
                  key: ValueKey<String>('profile-dance-frame-$_frame'),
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
