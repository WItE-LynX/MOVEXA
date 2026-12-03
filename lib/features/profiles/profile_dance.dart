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
    final bool next = TickerMode.valuesOf(context).enabled;
    if (next != _tickerMode) {
      _tickerMode = next;
      _sync();
    } else {
      _sync();
    }
  }

  @override
  void didUpdateWidget(covariant ProfileDance oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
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
    _frames.removeWhere((int key, ui.Image image) {
      if (keep.contains(key)) return false;
      image.dispose();
      return true;
    });
    _ensure(a);
    _ensure(b);
    _ensure(c);
  }

  Future<void> _ensure(int index) async {
    if (_frames.containsKey(index) || _loading.contains(index)) return;
    _loading.add(index);
    try {
      final ByteData data =
          await rootBundle.load(profileDanceFrameAsset(index));
      final ui.Codec codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
      );
      final ui.FrameInfo info = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) {
        info.image.dispose();
        return;
      }
      _frames[index] = info.image;
      if (index == _frame) setState(() {});
    } on Exception {
      // A missing frame leaves the transparent placeholder; the caption and
      // share action stay usable.
    } finally {
      _loading.remove(index);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller
      ..removeListener(_onTick)
      ..dispose();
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
