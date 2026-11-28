import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'profile_backgrounds.dart';

/// Rotating Who's watching background (CR-14).
///
/// Behaviour:
/// - random first picture, shuffled without an immediate repeat;
/// - 5 s kit hero interval, 700 ms crossfade;
/// - optional gentle Ken Burns zoom;
/// - reduce motion or the Appearance toggle gives one static picture;
/// - the timer stops when the tab is off-screen (`TickerMode`) or the app is
///   in the background;
/// - only the current and next pictures are decoded at screen width;
/// - corrupt files are skipped.
class RotatingProfileBackground extends StatefulWidget {
  const RotatingProfileBackground({
    super.key,
    this.assets = profileBackgroundAssets,
    this.interval = AppDurations.heroRotation,
    this.crossfade = AppDurations.backgroundCrossfade,
    this.enabled = true,
    this.kenBurns = true,
    this.reduceMotion = false,
    this.cacheWidth,
  });

  final List<String> assets;
  final Duration interval;
  final Duration crossfade;
  final bool enabled;
  final bool kenBurns;
  final bool reduceMotion;
  final int? cacheWidth;

  @override
  State<RotatingProfileBackground> createState() =>
      RotatingProfileBackgroundState();
}

class RotatingProfileBackgroundState extends State<RotatingProfileBackground>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late ProfileBackgroundSequence _sequence;
  late final AnimationController _fade;
  late final AnimationController _kenBurnsController;
  Timer? _timer;
  int? _current;
  int? _previous;
  bool _active = true;
  bool _lifecycleActive = true;
  bool _exhausted = false;
  bool _timerSynced = false;
  int? _preloaded;

  bool get _animated =>
      widget.enabled && !widget.reduceMotion && widget.assets.length > 1;

  /// Test/introspection hooks. They do not affect production behaviour.
  int? get currentIndex => _current;
  bool get timerActive => _timer?.isActive ?? false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sequence = ProfileBackgroundSequence(widget.assets.length);
    _current = _sequence.next();
    _fade = AnimationController(
      vsync: this,
      duration: widget.crossfade,
      value: 1,
    )..addStatusListener(_onFadeStatus);
    _kenBurnsController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    if (_animated) _kenBurnsController.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) => _preloadNext());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool active = TickerMode.valuesOf(context).enabled;
    if (active != _active || !_timerSynced) {
      _active = active;
      _timerSynced = true;
      _syncTimer();
    }
  }

  @override
  void didUpdateWidget(covariant RotatingProfileBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.assets.length != widget.assets.length) {
      _sequence = ProfileBackgroundSequence(widget.assets.length);
      _current = _sequence.next();
      _previous = null;
      _exhausted = false;
      _fade.value = 1;
      _preloaded = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => _preloadNext());
    }
    if (oldWidget.interval != widget.interval ||
        oldWidget.enabled != widget.enabled ||
        oldWidget.reduceMotion != widget.reduceMotion) {
      _syncTimer();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _fade.dispose();
    _kenBurnsController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bool active = state == AppLifecycleState.resumed;
    if (active == _lifecycleActive) return;
    _lifecycleActive = active;
    _syncTimer();
  }

  void _onFadeStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    if (_previous != null) {
      setState(() => _previous = null);
    }
    _preloadNext();
  }

  void _syncTimer() {
    _timer?.cancel();
    _timer = null;
    if (!_animated || !_active || !_lifecycleActive || _exhausted) return;
    _timer = Timer.periodic(widget.interval, (_) => _advance());
  }

  void _advance() {
    if (!mounted || !_animated || !_active || !_lifecycleActive) return;
    final int? next = _sequence.next();
    if (next == null) {
      setState(() => _exhausted = true);
      _syncTimer();
      return;
    }
    if (next == _current) return;
    setState(() {
      _previous = _current;
      _current = next;
    });
    _fade.forward(from: 0);
    if (widget.kenBurns) _kenBurnsController.forward(from: 0);
  }

  void _preloadNext() {
    if (!mounted || !_animated) return;
    final int? next = _sequence.peekNext();
    if (next == null || next == _current || next == _preloaded) return;
    _preloaded = next;
    final String asset = widget.assets[next];
    precacheImage(
      ResizeImage(AssetImage(asset), width: _cacheWidth),
      context,
      onError: (Object error, StackTrace? stack) => _markBad(next),
    );
  }

  void _markBad(int index) {
    if (!mounted || _sequence.isBad(index)) return;
    _sequence.markBad(index);
    final String asset = widget.assets[index];
    ResizeImage(AssetImage(asset), width: _cacheWidth).evict();
    if (_sequence.usableCount == 0) {
      setState(() => _exhausted = true);
      _syncTimer();
      return;
    }
    if (index == _current) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _advance();
      });
    }
  }

  void _onImageError(int index) {
    // errorBuilder runs during build; defer the state change.
    WidgetsBinding.instance.addPostFrameCallback((_) => _markBad(index));
  }

  int get _cacheWidth {
    if (widget.cacheWidth != null) return widget.cacheWidth!;
    final MediaQueryData media = MediaQuery.of(context);
    final int width =
        (media.size.width * media.devicePixelRatio).round().clamp(360, 1440);
    return width;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.assets.isEmpty) {
      return const _MistyFallback();
    }
    if (_exhausted) {
      return const _MistyFallback();
    }
    final int current = _current ?? 0;
    if (!_animated) {
      return _BackgroundImage(
        key: const ValueKey<String>('profile-background-static'),
        asset: widget.assets[current],
        cacheWidth: _cacheWidth,
        onError: () => _onImageError(current),
      );
    }
    final int? previous = _previous;
    final Widget currentImage = _BackgroundImage(
      key: ValueKey<String>('profile-background-image-$current'),
      asset: widget.assets[current],
      cacheWidth: _cacheWidth,
      onError: () => _onImageError(current),
    );
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        if (previous != null)
          _BackgroundImage(
            key: ValueKey<String>('profile-background-previous-$previous'),
            asset: widget.assets[previous],
            cacheWidth: _cacheWidth,
            onError: () => _onImageError(previous),
          ),
        FadeTransition(
          // [DERIVED] CR-14 allows 600–900 ms; 700 ms is the midpoint. The
          // kit has no crossfade curve, so easeInOut is used.
          opacity: CurvedAnimation(
            parent: _fade,
            curve: Curves.easeInOut,
          ),
          child: widget.kenBurns
              ? AnimatedBuilder(
                  animation: _kenBurnsController,
                  builder: (BuildContext context, Widget? child) {
                    final double t = Curves.easeOut.transform(
                      _kenBurnsController.value,
                    );
                    return Transform.scale(
                      scale: 1 + t * 0.06,
                      alignment: current.isEven
                          ? Alignment.topLeft
                          : Alignment.bottomRight,
                      child: child,
                    );
                  },
                  child: currentImage,
                )
              : currentImage,
        ),
      ],
    );
  }
}

class _BackgroundImage extends StatelessWidget {
  const _BackgroundImage({
    super.key,
    required this.asset,
    required this.cacheWidth,
    required this.onError,
  });

  final String asset;
  final int cacheWidth;
  final VoidCallback onError;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      fit: BoxFit.cover,
      cacheWidth: cacheWidth,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      errorBuilder: (BuildContext context, Object error, StackTrace? stack) {
        onError();
        return const _MistyFallback();
      },
    );
  }
}

class _MistyFallback extends StatelessWidget {
  const _MistyFallback();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: const ValueKey<String>('profile-background-fallback'),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFF2A1745),
            Color(0xFF120C1E),
            Color(0xFF000000),
          ],
        ),
      ),
    );
  }
}
