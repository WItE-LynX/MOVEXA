import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../core/settings/app_settings.dart';
import 'companion_behavior.dart';
import 'data/companion_library.dart';
import 'data/companion_models.dart';

/// Tracks the visible route stack so the global companion can obey the hide
/// rules. Popup routes (dialogs, sheets) temporarily hide it, which keeps the
/// layer visually below dialogs without blocking them.
class CompanionRouteTracker extends NavigatorObserver with ChangeNotifier {
  CompanionRouteTracker();

  static final CompanionRouteTracker instance = CompanionRouteTracker();

  final List<Route<dynamic>> _stack = <Route<dynamic>>[];
  int _popups = 0;

  String? get routeName => _stack.isEmpty ? null : _stack.last.settings.name;

  bool get popupOpen => _popups > 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute) {
      _popups++;
    } else {
      _stack.add(route);
    }
    notifyListeners();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute) {
      if (_popups > 0) _popups--;
    } else {
      _stack.remove(route);
    }
    notifyListeners();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute) {
      if (_popups > 0) _popups--;
    } else {
      _stack.remove(route);
    }
    notifyListeners();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute is PopupRoute && newRoute is! PopupRoute) {
      if (_popups > 0) _popups--;
    } else if (newRoute is PopupRoute && oldRoute is! PopupRoute) {
      _popups++;
    }
    if (newRoute != null && newRoute is! PopupRoute) {
      final int index = oldRoute == null ? -1 : _stack.indexOf(oldRoute);
      if (index >= 0) {
        _stack[index] = newRoute;
      } else {
        _stack.add(newRoute);
      }
    }
    notifyListeners();
  }
}

/// The global Senpai layer. It sits above app content, below popup routes,
/// and only its sprite rectangle participates in hit testing.
class CompanionOverlay extends StatelessWidget {
  const CompanionOverlay({
    super.key,
    required this.child,
    this.tracker,
    this.motionEnabled = true,
  });

  final Widget child;
  final CompanionRouteTracker? tracker;

  /// Widget tests and performance captures can hold the sprite on one frame.
  /// Production always leaves this on; a still frame still participates in
  /// tap/drag so the hide and accessibility rules remain testable.
  final bool motionEnabled;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        child,
        _CompanionLayer(
          tracker: tracker ?? CompanionRouteTracker.instance,
          motionEnabled: motionEnabled,
        ),
      ],
    );
  }
}

class _CompanionLayer extends StatefulWidget {
  const _CompanionLayer({
    required this.tracker,
    required this.motionEnabled,
  });

  final CompanionRouteTracker tracker;
  final bool motionEnabled;

  @override
  State<_CompanionLayer> createState() => _CompanionLayerState();
}

class _CompanionLayerState extends State<_CompanionLayer>
    with WidgetsBindingObserver {
  bool _resumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.tracker.addListener(_refresh);
  }

  @override
  void didUpdateWidget(covariant _CompanionLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tracker != widget.tracker) {
      oldWidget.tracker.removeListener(_refresh);
      widget.tracker.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    widget.tracker.removeListener(_refresh);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bool resumed = state == AppLifecycleState.resumed;
    if (_resumed != resumed) setState(() => _resumed = resumed);
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    return AnimatedBuilder(
      animation: settings,
      builder: (BuildContext context, Widget? _) {
        final CompanionLibrary library = CompanionLibrary(settings: settings);
        final bool show = CompanionVisibilityPolicy.shouldShow(
          routeName: widget.tracker.routeName,
          popupOpen: widget.tracker.popupOpen,
          scope: library.scope,
          enabled: settings.companionEnabled,
          unlocked: library.activeIsUnlocked,
          appResumed: _resumed,
        );
        return Positioned.fill(
          child: IgnorePointer(
            ignoring: !show,
            child: Offstage(
              offstage: !show,
              child: CompanionStage(
                library: library,
                active: show,
                motionEnabled: widget.motionEnabled,
                settings: settings,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// One ticker, one RepaintBoundary, sprite frames decoded near display size.
class CompanionStage extends StatefulWidget {
  const CompanionStage({
    super.key,
    required this.library,
    required this.active,
    this.motionEnabled = true,
    required this.settings,
  });

  final CompanionLibrary library;
  final bool active;
  final bool motionEnabled;
  final AppSettingsController settings;

  @override
  State<CompanionStage> createState() => _CompanionStageState();
}

class _CompanionStageState extends State<CompanionStage>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late CompanionBehavior _behavior;

  Duration _lastElapsed = Duration.zero;
  double _accumulator = 0;
  double _x = 0;
  double _y = 0;
  double _targetX = 0;
  double _targetY = 0;
  double _velocityY = 0;
  bool _falling = false;
  bool _dragging = false;
  bool _initialised = false;
  bool _verticalWalk = false;
  String _lastPrecacheKey = '';
  String _pose = 'idle';
  int _frameIndex = 0;
  double _clipSeconds = 0;

  CompanionSeed get _seed => widget.library.activeCompanion;

  bool get _staticMode =>
      !widget.motionEnabled ||
      widget.settings.performanceModeOn ||
      widget.settings.motionDisabled;

  int get _fpsCap =>
      widget.settings.performanceModeOn ? 12 : widget.library.frameRateCap;

  double get _spriteSize => 96 * widget.library.size.scale;

  @override
  void initState() {
    super.initState();
    _behavior = CompanionBehavior(
      idleBehaviour: widget.library.idleBehaviour,
      reactionsEnabled: widget.library.reactions,
    );
    _ticker = createTicker(_onTick);
    _syncTicker();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _precacheActive();
    if (!_initialised) {
      _placeAtStart();
      _initialised = true;
    }
  }

  @override
  void didUpdateWidget(covariant CompanionStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _behavior.idleBehaviour = widget.library.idleBehaviour;
    _behavior.reactionsEnabled = widget.library.reactions;
    if (oldWidget.library.activeCompanion.id !=
            widget.library.activeCompanion.id ||
        oldWidget.library.size != widget.library.size) {
      _behavior.reset();
      _placeAtStart();
      _lastPrecacheKey = '';
    }
    if (!oldWidget.active && widget.active) {
      _precacheActive();
    }
    _syncTicker();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _syncTicker() {
    final bool shouldRun = widget.active && !_staticMode;
    if (shouldRun) {
      if (!_ticker.isActive) {
        _lastElapsed = Duration.zero;
        _ticker.start();
      }
    } else if (_ticker.isActive) {
      _ticker.stop();
    }
  }

  void _placeAtStart() {
    final Size screen = MediaQuery.sizeOf(context);
    final double size = _spriteSize;
    final double floor = _floorFor(screen);
    _x = (screen.width - size) * 0.18;
    _y = floor;
    _targetX = _x;
    _targetY = floor;
    _frameIndex = 0;
    _clipSeconds = 0;
    _pose = 'idle';
    _verticalWalk = false;
    _falling = false;
    _dragging = false;
  }

  double _floorFor(Size screen) {
    final double size = _spriteSize;
    final double bottom = 88 + MediaQuery.paddingOf(context).bottom;
    return math.max(16, screen.height - size - bottom);
  }

  void _precacheActive() {
    if (!mounted || !widget.active || _staticMode) return;
    final CompanionSeed seed = _seed;
    final double px = (_spriteSize * MediaQuery.devicePixelRatioOf(context))
        .clamp(48.0, 384.0);
    final String key = '${seed.id}:${px.round()}';
    if (_lastPrecacheKey == key) return;
    _lastPrecacheKey = key;
    final int decodePx = px.round();
    final List<int> frames = seed.usedFrames;
    unawaited(() async {
      for (final int frame in frames) {
        if (!mounted) return;
        try {
          await precacheImage(
            ResizeImage(
              AssetImage(seed.frameAsset(frame)),
              width: decodePx,
              height: decodePx,
            ),
            context,
          );
        } catch (error, stack) {
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: error,
              stack: stack,
              library: 'MOVEXA companion',
              context: ErrorDescription('precache ${seed.frameAsset(frame)}'),
            ),
          );
        }
      }
      final int approximateKb =
          (frames.length * decodePx * decodePx * 4 / 1024).round();
      debugPrint(
        'MOVEXA_COMPANION id=${seed.id} frames=${frames.length} '
        'decodePx=$decodePx approxKb=$approximateKb '
        'fps=$_fpsCap size=${widget.library.size.name}',
      );
    }());
  }

  void _onTick(Duration elapsed) {
    if (_lastElapsed == Duration.zero) {
      _lastElapsed = elapsed;
      return;
    }
    final double dt = (elapsed - _lastElapsed).inMicroseconds /
        Duration.microsecondsPerSecond;
    _lastElapsed = elapsed;
    _accumulator += dt;
    final double frameTime = 1 / _fpsCap;
    if (_accumulator < frameTime) return;
    final double step = math.min(_accumulator, frameTime * 2);
    _accumulator = 0;
    _update(step);
  }

  void _update(double dt) {
    final Size screen = MediaQuery.sizeOf(context);
    final double size = _spriteSize;
    final double floor = _floorFor(screen);
    final double margin = 8;
    final double maxX = math.max(margin, screen.width - size - margin);

    if (_falling) {
      _velocityY += 760 * dt;
      _y += _velocityY * dt;
      if (_y >= floor) {
        _y = floor;
        _falling = false;
        _velocityY = 0;
        _syncTicker();
      }
      _advanceClip(dt);
      setState(() {});
      return;
    }

    _behavior.update(dt, canWander: !_dragging);
    if (_behavior.consumeWalkRequest()) {
      _pickTarget(screen, size, floor, maxX, margin);
    }
    if (_behavior.moving && !_dragging) {
      final double dx = _targetX - _x;
      final double dy = _targetY - _y;
      final double speed = 32 * widget.library.speed.scale;
      final double stepX = dx.abs() <= speed * dt
          ? dx
          : (dx.isNegative ? -speed * dt : speed * dt);
      final double stepY = dy.abs() <= speed * dt
          ? dy
          : (dy.isNegative ? -speed * dt : speed * dt);
      _x = (_x + stepX).clamp(margin, maxX);
      _y = (_y + stepY).clamp(16, floor);
      _behavior.lookTowards(dx);
      _verticalWalk = dy.abs() > dx.abs() * 1.4;
      if (dx.abs() < 0.6 && dy.abs() < 0.6) {
        _behavior.arrive();
        _verticalWalk = false;
      }
    }
    _advanceClip(dt);
    setState(() {});
  }

  void _pickTarget(
    Size screen,
    double size,
    double floor,
    double maxX,
    double margin,
  ) {
    final math.Random random = math.Random();
    _targetX = margin + random.nextDouble() * (maxX - margin);
    if (widget.library.roamAnywhere) {
      final double maxY = math.max(16, floor);
      final double top = 90;
      _targetY = top + random.nextDouble() * math.max(1, maxY - top);
    } else {
      _targetY = floor;
    }
    final double dx = _targetX - _x;
    if (dx.abs() > 1) _behavior.facingRight = dx > 0;
  }

  void _advanceClip(double dt) {
    _pose = _verticalWalk && _behavior.moving
        ? (_targetY > _y ? 'walk_front' : 'walk_back')
        : _behavior.pose;
    final CompanionClip clip = _seed.clip(_pose);
    final double speed = widget.library.speed.scale;
    _clipSeconds += dt * speed;
    final int length = clip.frames.length;
    int index = (_clipSeconds * clip.fps).floor();
    if (clip.hold && index >= length) {
      index = length - 1;
    } else {
      index %= length;
    }
    _frameIndex = index;
  }

  void _onTap() {
    if (!widget.library.reactions) return;
    _haptic(HapticFeedback.selectionClick);
    if (_staticMode) return;
    _behavior.tap();
    _clipSeconds = 0;
    setState(() {});
    _syncTicker();
  }

  void _onDoubleTap() {
    if (!widget.library.reactions) return;
    _haptic(HapticFeedback.lightImpact);
    if (_staticMode) return;
    _behavior.doubleTap();
    _clipSeconds = 0;
    setState(() {});
    _syncTicker();
  }

  void _onLongPress() {
    if (!widget.library.reactions) return;
    _haptic(HapticFeedback.mediumImpact);
    if (_staticMode) return;
    _behavior.longPress();
    _clipSeconds = 0;
    setState(() {});
    _syncTicker();
  }

  void _haptic(Future<void> Function() feedback) {
    if (widget.settings.hapticsEnabled) unawaited(feedback());
  }

  void _onPanStart(DragStartDetails details) {
    _dragging = true;
    _behavior.dragStart();
    _velocityY = 0;
    _falling = false;
    _clipSeconds = 0;
    _syncTicker();
    setState(() {});
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final Size screen = MediaQuery.sizeOf(context);
    final double size = _spriteSize;
    final double floor = _floorFor(screen);
    final double maxX = math.max(8, screen.width - size - 8);
    final double maxY = math.max(16, floor);
    setState(() {
      _x = (_x + details.delta.dx).clamp(8, maxX);
      _y = (_y + details.delta.dy).clamp(16, maxY);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    _dragging = false;
    if (_staticMode) {
      _y = _floorFor(MediaQuery.sizeOf(context));
      _velocityY = 0;
      _falling = false;
      _behavior.dragEnd();
      setState(() {});
      return;
    }
    _velocityY = (details.velocity.pixelsPerSecond.dy).clamp(-500, 900);
    _falling = true;
    _behavior.dragEnd();
    _clipSeconds = 0;
    _syncTicker();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final Size screen = MediaQuery.sizeOf(context);
    final double size = _spriteSize;
    final double floor = _floorFor(screen);
    final CompanionClip clip = _seed.clip(_pose);
    final int frame = clip.frames[_frameIndex.clamp(0, clip.frames.length - 1)];
    final double decodePx =
        (size * MediaQuery.devicePixelRatioOf(context)).clamp(48.0, 384.0);
    final double clipOffset = clip.y * size / _seed.canvas;
    final Widget sprite = Transform.translate(
      offset: Offset(0, clipOffset),
      child: Transform.scale(
        scale: clip.scale,
        alignment: Alignment.bottomCenter,
        child: Transform.scale(
          scaleX: _behavior.facingRight ? 1 : -1,
          child: Image.asset(
            _seed.frameAsset(frame),
            width: size,
            height: size,
            fit: BoxFit.contain,
            cacheWidth: decodePx.round(),
            cacheHeight: decodePx.round(),
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
            semanticLabel: '${_seed.name}, ${_pose.replaceAll('_', ' ')}',
          ),
        ),
      ),
    );

    return Stack(
      children: <Widget>[
        Positioned(
          left: _x,
          top: _y.clamp(8, math.max(8, floor)),
          width: size,
          height: size,
          child: GestureDetector(
            key: const ValueKey<String>('companion-sprite'),
            behavior: HitTestBehavior.opaque,
            onTap: _onTap,
            onDoubleTap: _onDoubleTap,
            onLongPress: _onLongPress,
            onPanStart: _onPanStart,
            onPanUpdate: _onPanUpdate,
            onPanEnd: _onPanEnd,
            child: RepaintBoundary(child: sprite),
          ),
        ),
      ],
    );
  }
}
