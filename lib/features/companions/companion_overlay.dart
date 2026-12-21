import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../senpai/senpai_screen.dart';
import 'companion_behavior.dart';
import 'companion_blink.dart';
import 'companion_effects.dart';
import 'companion_physics.dart';
import 'data/companion_catalogue.dart';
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
/// and only its sprite rectangle and open pose panel participate in hit
/// testing.
class CompanionOverlay extends StatelessWidget {
  const CompanionOverlay({
    super.key,
    required this.child,
    this.tracker,
    this.motionEnabled = true,
    this.navigatorKey,
  });

  final Widget child;
  final CompanionRouteTracker? tracker;

  /// Widget tests and performance captures can hold the sprite on one frame.
  /// Production always leaves this on; a still frame still participates in
  /// tap/drag so the hide and accessibility rules remain testable.
  final bool motionEnabled;

  /// The app's root navigator, used by the pose panel's Companions action.
  /// The overlay lives above the Navigator, so it cannot use `Navigator.of`.
  final GlobalKey<NavigatorState>? navigatorKey;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        child,
        _CompanionLayer(
          tracker: tracker ?? CompanionRouteTracker.instance,
          motionEnabled: motionEnabled,
          navigatorKey: navigatorKey,
        ),
      ],
    );
  }
}

class _CompanionLayer extends StatefulWidget {
  const _CompanionLayer({
    required this.tracker,
    required this.motionEnabled,
    this.navigatorKey,
  });

  final CompanionRouteTracker tracker;
  final bool motionEnabled;
  final GlobalKey<NavigatorState>? navigatorKey;

  @override
  State<_CompanionLayer> createState() => _CompanionLayerState();
}

class _CompanionLayerState extends State<_CompanionLayer>
    with WidgetsBindingObserver {
  bool _resumed = true;
  AppSettingsController? _settings;
  _CompanionSnapshot? _snapshot;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.tracker.addListener(_refresh);
    CompanionCatalogue.instance.addListener(_refresh);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final AppSettingsController? settings = AppSettingsScope.maybeRead(context);
    if (settings != null) _attachSettings(settings);
  }

  @override
  void didUpdateWidget(covariant _CompanionLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tracker != widget.tracker) {
      oldWidget.tracker.removeListener(_refresh);
      widget.tracker.addListener(_refresh);
    }
    final AppSettingsController? settings = AppSettingsScope.maybeRead(context);
    if (settings != null) _attachSettings(settings);
  }

  @override
  void dispose() {
    _settings?.removeListener(_onSettingsChanged);
    widget.tracker.removeListener(_refresh);
    CompanionCatalogue.instance.removeListener(_refresh);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _attachSettings(AppSettingsController settings) {
    if (identical(_settings, settings)) return;
    _settings?.removeListener(_onSettingsChanged);
    _settings = settings;
    _snapshot = _CompanionSnapshot.from(settings);
    settings.addListener(_onSettingsChanged);
  }

  void _onSettingsChanged() {
    final AppSettingsController? settings = _settings;
    if (settings == null || !mounted) return;
    final _CompanionSnapshot next = _CompanionSnapshot.from(settings);
    if (next == _snapshot) return;
    _snapshot = next;
    setState(() {});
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
    final AppSettingsController settings = AppSettingsScope.read(context);
    _attachSettings(settings);
    final CompanionLibrary library = CompanionLibrary(settings: settings);
    final bool watchTogether = library.watchTogether &&
        CompanionVisibilityPolicy.isPlayerRoute(widget.tracker.routeName);
    final bool show = CompanionVisibilityPolicy.shouldShow(
      routeName: widget.tracker.routeName,
      popupOpen: widget.tracker.popupOpen,
      scope: library.scope,
      enabled: settings.companionEnabled,
      unlocked: library.activeIsUnlocked,
      appResumed: _resumed,
      watchTogether: watchTogether,
    );
    return Positioned.fill(
      child: IgnorePointer(
        ignoring: !show,
        child: Offstage(
          offstage: !show,
          child: CompanionStage(
            library: library,
            active: show,
            watchOnly: show && watchTogether,
            motionEnabled: widget.motionEnabled,
            settings: settings,
            navigatorKey: widget.navigatorKey,
          ),
        ),
      ),
    );
  }
}

/// The only settings fields that can change what the companion layer draws
/// or how the stage animates. Unrelated settings notifications (playback,
/// filters, downloads, bookkeeping prefs) are ignored instead of rebuilding
/// the overlay and stage.
@immutable
class _CompanionSnapshot {
  const _CompanionSnapshot({
    required this.companionEnabled,
    required this.activeCompanionId,
    required this.scope,
    required this.watchTogether,
    required this.size,
    required this.speed,
    required this.roamAnywhere,
    required this.reactions,
    required this.idleBehaviour,
    required this.frameRateCap,
    required this.effects,
    required this.performanceModeOn,
    required this.motionDisabled,
  });

  factory _CompanionSnapshot.from(AppSettingsController settings) {
    final CompanionLibrary library = CompanionLibrary(settings: settings);
    return _CompanionSnapshot(
      companionEnabled: settings.companionEnabled,
      activeCompanionId: library.activeCompanion.id,
      scope: library.scope,
      watchTogether: library.watchTogether,
      size: library.size,
      speed: library.speed,
      roamAnywhere: library.roamAnywhere,
      reactions: library.reactions,
      idleBehaviour: library.idleBehaviour,
      frameRateCap: library.frameRateCap,
      effects: library.effects,
      performanceModeOn: settings.performanceModeOn,
      motionDisabled: settings.motionDisabled,
    );
  }

  final bool companionEnabled;
  final String activeCompanionId;
  final CompanionShowScope scope;
  final bool watchTogether;
  final CompanionSize size;
  final CompanionSpeed speed;
  final bool roamAnywhere;
  final bool reactions;
  final CompanionIdleBehaviour idleBehaviour;
  final int frameRateCap;
  final bool effects;
  final bool performanceModeOn;
  final bool motionDisabled;

  @override
  bool operator ==(Object other) {
    return other is _CompanionSnapshot &&
        other.companionEnabled == companionEnabled &&
        other.activeCompanionId == activeCompanionId &&
        other.scope == scope &&
        other.watchTogether == watchTogether &&
        other.size == size &&
        other.speed == speed &&
        other.roamAnywhere == roamAnywhere &&
        other.reactions == reactions &&
        other.idleBehaviour == idleBehaviour &&
        other.frameRateCap == frameRateCap &&
        other.effects == effects &&
        other.performanceModeOn == performanceModeOn &&
        other.motionDisabled == motionDisabled;
  }

  @override
  int get hashCode => Object.hash(
        companionEnabled,
        activeCompanionId,
        scope,
        watchTogether,
        size,
        speed,
        roamAnywhere,
        reactions,
        idleBehaviour,
        frameRateCap,
        effects,
        performanceModeOn,
        motionDisabled,
      );
}

/// One ticker, one RepaintBoundary, sprite frames decoded near display size.
class CompanionStage extends StatefulWidget {
  const CompanionStage({
    super.key,
    required this.library,
    required this.active,
    this.watchOnly = false,
    this.motionEnabled = true,
    required this.settings,
    this.navigatorKey,
    this.onOpenGallery,
  });

  final CompanionLibrary library;
  final bool active;

  /// Player-only mode: hold a seated pose and never wander. Dragging still
  /// works, and the pose panel is limited to Sit, Sleep and Close.
  final bool watchOnly;
  final bool motionEnabled;
  final AppSettingsController settings;
  final GlobalKey<NavigatorState>? navigatorKey;
  final VoidCallback? onOpenGallery;

  @override
  State<CompanionStage> createState() => _CompanionStageState();
}

class _CompanionStageState extends State<CompanionStage>
    with SingleTickerProviderStateMixin {
  static const Duration _holdDuration = Duration(milliseconds: 550);

  late final Ticker _ticker;
  late CompanionBehavior _behavior;
  final CompanionBlink _blink = CompanionBlink();
  final CompanionEffectSystem _effects = CompanionEffectSystem();
  final ValueNotifier<int> _visualRevision = ValueNotifier<int>(0);
  final math.Random _random = math.Random();

  Duration _lastElapsed = Duration.zero;
  double _accumulator = 0;
  double _x = 0;
  double _y = 0;
  double _targetX = 0;
  double _targetY = 0;
  double _velocityX = 0;
  double _velocityY = 0;
  double _pendingVelocityX = 0;
  double _pendingVelocityY = 0;
  bool _airborne = false;
  bool _pendingThrow = false;
  bool _dragging = false;
  bool _initialised = false;
  bool _verticalWalk = false;
  bool _panelOpen = false;
  bool _panelFading = false;
  bool _holdFired = false;
  Timer? _holdTimer;
  Timer? _panelFadeTimer;
  String _lastPrecacheKey = '';
  CompanionSeed? _shownSeed;
  String _pose = 'idle';
  int _frameIndex = 0;
  double _clipSeconds = 0;
  double _facing = 1;
  double _transition = 1;
  double _landing = 0;
  double _bounce = 0;
  double _breath = 0;
  double _anticipation = 0;
  double _reactionPulse = 0;
  double _ambientEffectTimer = 0;

  CompanionSeed get _seed => widget.library.activeCompanion;

  bool get _staticMode =>
      !widget.motionEnabled ||
      widget.settings.performanceModeOn ||
      widget.settings.motionDisabled;

  bool get _effectsEnabled => widget.library.effects && !_staticMode;

  int get _fpsCap =>
      widget.settings.performanceModeOn ? 12 : widget.library.frameRateCap;

  /// The verified reference is 96 px on a phone and 120 px on desktop, before
  /// the user's Small/Medium/Large choice.
  double get _baseSpriteSize {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.fuchsia:
        return 96;
      case TargetPlatform.linux:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
        return 120;
    }
  }

  double get _spriteSize => _baseSpriteSize * widget.library.size.scale;

  @override
  void initState() {
    super.initState();
    _shownSeed = _seed;
    _behavior = CompanionBehavior(
      idleBehaviour: widget.library.idleBehaviour,
      reactionsEnabled: widget.library.reactions,
    );
    _ticker = createTicker(_onTick);
    _syncTicker();
    if (widget.watchOnly) {
      _behavior.watchPose('sit');
      _applyPoseNow();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _precacheActive();
    if (!_initialised) {
      _placeAtStart();
      _initialised = true;
      if (widget.watchOnly) {
        _behavior.watchPose('sit');
        _applyPoseNow();
      }
    }
  }

  @override
  void didUpdateWidget(covariant CompanionStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _behavior.idleBehaviour = widget.library.idleBehaviour;
    _behavior.reactionsEnabled = widget.library.reactions;
    // Compare against the seed this state last drew rather than
    // oldWidget.library: the old library shares the same settings controller,
    // so it would already resolve the newly selected companion.
    final CompanionSeed seed = _seed;
    final bool companionChanged =
        _shownSeed != null && !identical(_shownSeed, seed);
    _shownSeed = seed;
    if (companionChanged || oldWidget.library.size != widget.library.size) {
      _behavior.reset();
      _blink.reset();
      _effects.clear();
      _placeAtStart();
      _lastPrecacheKey = '';
    } else if (oldWidget.library.roamAnywhere && !widget.library.roamAnywhere) {
      final Rect bounds = _boundsFor(MediaQuery.sizeOf(context));
      _y = bounds.bottom;
      _targetY = bounds.bottom;
    }
    if (widget.watchOnly) {
      _behavior.watchPose(_behavior.pose == 'sleep' ? 'sleep' : 'sit');
      _applyPoseNow();
    } else if (oldWidget.watchOnly) {
      _behavior.reset();
      _applyPoseNow();
    }
    if (!oldWidget.active && widget.active) {
      _precacheActive();
    }
    if (!widget.active) _closePosePanel(animate: false);
    if (!widget.library.effects) _effects.clear();
    if (!_staticMode) _precacheActive();
    _syncTicker();
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _panelFadeTimer?.cancel();
    _ticker.dispose();
    _visualRevision.dispose();
    _effects.dispose();
    super.dispose();
  }

  /// Tick-driven updates only move the sprite. Rebuilding the whole stage
  /// (effects layer, pose panel, Stack children) at 30 fps was the main source
  /// of jank while the rest of the app was idle.
  void _notifyVisual() {
    if (!mounted) return;
    _visualRevision.value++;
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
      _blink.reset();
      _effects.clear();
    }
  }

  Rect _boundsFor(Size screen) {
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final double size = _spriteSize;
    final double left = 8;
    final double right = math.max(left, screen.width - size - 8);
    final double top = math.max(8, safe.top + 8);
    // Reserve the dock floor for the whole roam box so spawn, wander targets,
    // throw bounces and drag settling share one baseline above the dock.
    final double bottom =
        math.max(top, screen.height - safe.bottom - size - 88);
    return Rect.fromLTRB(left, top, right, bottom);
  }

  Rect get _currentBounds => _boundsFor(MediaQuery.sizeOf(context));

  void _placeAtStart() {
    final Size screen = MediaQuery.sizeOf(context);
    final Rect bounds = _boundsFor(screen);
    _x = (screen.width * 0.18).clamp(bounds.left, bounds.right);
    // Spawn on the same dock-cleared baseline used by wander targets and drag
    // settling, so the companion never slides downward after launch.
    _y = bounds.bottom;
    _targetX = _x;
    _targetY = _y;
    _velocityX = 0;
    _velocityY = 0;
    _frameIndex = 0;
    _clipSeconds = 0;
    _pose = 'idle';
    _verticalWalk = false;
    _airborne = false;
    _pendingThrow = false;
    _dragging = false;
    _panelOpen = false;
    _panelFading = false;
    _holdFired = false;
    _holdTimer?.cancel();
    _panelFadeTimer?.cancel();
    _facing = 1;
    _transition = 1;
    _landing = 0;
    _bounce = 0;
    _breath = 0;
    _anticipation = 0;
    _reactionPulse = 0;
    _ambientEffectTimer = 0;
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
        if (!mounted || _lastPrecacheKey != key) return;
        try {
          await precacheImage(
            seed.frameImage(frame, decodePx: decodePx),
            context,
          );
        } catch (error, stack) {
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: error,
              stack: stack,
              library: 'MOVEXA companion',
              context: ErrorDescription('precache ${seed.frameSource(frame)}'),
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
    if (dt <= 0) return;
    final double frameTime = 1 / _fpsCap;
    _accumulator += dt;
    if (_accumulator < frameTime) return;
    // Fixed-step updates with the remainder carried over. Resetting the
    // accumulator to zero lost a few microseconds on 90/120 Hz displays, so
    // updates fell on irregular 4-5 vsync intervals and the sprite looked
    // choppy. A long stall (resume, heavy jank) drops the backlog instead of
    // replaying it all at once.
    if (_accumulator > frameTime * 4) _accumulator = frameTime;
    while (_accumulator >= frameTime) {
      _accumulator -= frameTime;
      _update(frameTime);
    }
  }

  void _update(double dt) {
    final Rect bounds = _currentBounds;

    // Visual timers run even while dragging or throwing.
    _transition = math.min(1, _transition + dt / 0.22);
    _landing = math.min(1, _landing + dt / 0.4);
    _bounce = math.max(0, _bounce - dt / 0.28);
    _reactionPulse = math.max(0, _reactionPulse - dt / 0.26);
    if (!_staticMode && _pose == 'idle' && !_dragging) {
      _breath += dt;
    }
    _updateAmbientEffects(dt);

    if (_dragging) {
      _advanceClip(dt);
      _notifyVisual();
      return;
    }

    if (_pendingThrow) {
      _anticipation = math.max(0, _anticipation - dt);
      _advanceClip(dt);
      if (_anticipation <= 0) {
        _pendingThrow = false;
        _airborne = true;
        _velocityX = _pendingVelocityX;
        _velocityY = _pendingVelocityY;
        _clipSeconds = 0;
      }
      _notifyVisual();
      return;
    }

    if (_airborne) {
      final CompanionThrowStep step = CompanionThrow.step(
        position: Offset(_x, _y),
        velocity: Offset(_velocityX, _velocityY),
        bounds: bounds,
        dt: dt,
      );
      _x = step.position.dx;
      _y = step.position.dy;
      _velocityX = step.velocity.dx;
      _velocityY = step.velocity.dy;
      if (step.bounced) _bounce = 1;
      if (step.settled) {
        _airborne = false;
        _landing = 0;
        _behavior.land();
        if (widget.watchOnly) _behavior.watchPose('sit');
        if (_effectsEnabled) {
          final Offset head = _headPosition();
          _effects.sparkles(head, count: 4, color: _sparkleColor);
          _effects.stars(head, count: 2, color: _sparkleColor);
        }
      }
      _advanceClip(dt);
      _notifyVisual();
      return;
    }

    _behavior.update(
      dt,
      canWander: !_panelOpen && !widget.watchOnly,
    );
    if (!widget.watchOnly && _behavior.consumeWalkRequest()) {
      _pickTarget(bounds, near: _behavior.consumeShuffleRequest());
    }
    if (_behavior.moving) {
      final double dx = _targetX - _x;
      final double dy = _targetY - _y;
      final double distance = math.sqrt(dx * dx + dy * dy);
      final double speed = 34 * widget.library.speed.scale;
      if (distance <= speed * dt || distance < 0.5) {
        _x = _targetX;
        _y = _targetY;
        _behavior.arrive();
        _verticalWalk = false;
      } else {
        _x += dx / distance * speed * dt;
        _y += dy / distance * speed * dt;
        _behavior.lookTowards(dx);
        _verticalWalk = dy.abs() > dx.abs() * 1.4;
      }
      _x = _x.clamp(bounds.left, bounds.right);
      _y = _y.clamp(bounds.top, bounds.bottom);
    }
    final double targetFacing = _behavior.facingRight ? 1 : -1;
    _facing += (targetFacing - _facing) * math.min(1, dt * 14);
    if ((_facing - targetFacing).abs() < 0.02) _facing = targetFacing;
    _advanceClip(dt);
    _notifyVisual();
  }

  void _updateAmbientEffects(double dt) {
    if (!_effectsEnabled) {
      _ambientEffectTimer = 0;
      return;
    }
    if (_pose != 'sleep' && _pose != 'joy' && _pose != 'smile') {
      _ambientEffectTimer = 0;
      return;
    }
    _ambientEffectTimer -= dt;
    if (_ambientEffectTimer > 0) return;
    final Offset head = _headPosition();
    if (_pose == 'sleep') {
      _effects.sleepZ(head, color: _sparkleColor);
      _ambientEffectTimer = 2.0;
    } else if (_pose == 'joy') {
      _effects.notes(head, count: 1, color: _sparkleColor);
      _ambientEffectTimer = 2.4;
    } else {
      _effects.notes(head, count: 1, color: _seed.accentColor);
      _ambientEffectTimer = 3.0;
    }
  }

  void _spawnForPose(String pose) {
    if (!_effectsEnabled) return;
    final Offset head = _headPosition();
    switch (pose) {
      case 'joy':
        _effects.sparkles(head, count: 5, color: _sparkleColor);
        _effects.stars(head, count: 3, color: _sparkleColor);
        _effects.confetti(head, count: 4, color: _seed.accentColor);
        _ambientEffectTimer = 1.4;
        break;
      case 'smile':
        _effects.notes(head, color: _sparkleColor);
        _ambientEffectTimer = 2.4;
        break;
      case 'sleep':
        _effects.sleepZ(head, count: 2, color: _sparkleColor);
        _ambientEffectTimer = 2.0;
        break;
      case 'sit':
        _effects.hearts(head, count: 1, color: _seed.accentColor);
        break;
    }
  }

  void _pickTarget(Rect bounds, {bool near = false}) {
    if (near) {
      _targetX = (_x + _random.nextDouble() * 120 - 60)
          .clamp(bounds.left, bounds.right);
      _targetY = (_y + _random.nextDouble() * 40 - 20)
          .clamp(bounds.top, bounds.bottom);
    } else {
      _targetX = bounds.left + _random.nextDouble() * bounds.width;
      if (widget.library.roamAnywhere) {
        _targetY = bounds.top + _random.nextDouble() * bounds.height;
      } else {
        _targetY = bounds.bottom;
      }
    }
    if ((_targetX - _x).abs() > 1) _behavior.facingRight = _targetX > _x;
  }

  void _advanceClip(double dt) {
    final String nextPose = _verticalWalk && _behavior.moving
        ? (_targetY > _y ? 'walk_front' : 'walk_back')
        : _behavior.pose;
    if (nextPose != _pose) {
      _pose = nextPose;
      _transition = 0;
      _spawnForPose(nextPose);
      if (_panelOpen || _panelFading) {
        // The open pose menu highlights the behaviour pose; refresh it when
        // the automatic behaviour changes while the menu is visible.
        if (mounted) setState(() {});
      }
    }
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
    _blink.update(
      dt,
      canBlink: _canBlink && _seed.eyesFor(_currentFrame).isNotEmpty,
    );
    _effects.update(dt);
  }

  bool get _canBlink =>
      _pose == 'idle' ||
      _pose == 'walk_side' ||
      _pose == 'walk_front' ||
      _pose == 'walk_back';

  int get _currentFrame {
    final CompanionClip clip = _seed.clip(_pose);
    return clip.frames[_frameIndex.clamp(0, clip.frames.length - 1)];
  }

  void _applyPoseNow() {
    _pose = _behavior.pose;
    _frameIndex = 0;
    _clipSeconds = 0;
    _transition = 0;
  }

  void _openPosePanel() {
    if (!mounted || !widget.active || _panelOpen) return;
    _holdTimer = null;
    _holdFired = true;
    _panelFadeTimer?.cancel();
    _haptic(HapticFeedback.mediumImpact);
    setState(() {
      _panelOpen = true;
      _panelFading = false;
    });
  }

  void _closePosePanel({bool animate = true}) {
    if (!_panelOpen && !_panelFading) return;
    _panelFadeTimer?.cancel();
    if (!animate) {
      setState(() {
        _panelOpen = false;
        _panelFading = false;
      });
      return;
    }
    setState(() {
      _panelOpen = false;
      _panelFading = true;
    });
    _panelFadeTimer = Timer(const Duration(milliseconds: 150), () {
      if (!mounted) return;
      setState(() => _panelFading = false);
    });
  }

  /// The pre-CR-54 touch map stays: hold opens the action menu, a tap pets,
  /// a double tap cheers, and a drag/throw moves the companion. While a
  /// deliberate pose is held a tap still gives a small in-place reaction so
  /// the pose is never cancelled by curiosity.
  void _onTapDown(TapDownDetails details) {
    if (!widget.active) return;
    _holdTimer?.cancel();
    _holdFired = false;
    _holdTimer = Timer(_holdDuration, _openPosePanel);
  }

  void _cancelHold() {
    _holdTimer?.cancel();
    _holdTimer = null;
  }

  void _onTap() {
    _cancelHold();
    if (_holdFired) {
      _holdFired = false;
      return;
    }
    if (!widget.active) return;
    if (_behavior.holdsPose) {
      _reactInPlace();
      return;
    }
    if (!widget.library.reactions) return;
    _haptic(HapticFeedback.selectionClick);
    if (_staticMode) return;
    _behavior.tap();
    _clipSeconds = 0;
    if (_effectsEnabled) {
      _effects.hearts(_headPosition(), color: _seed.accentColor);
    }
    _applyPoseNow();
    setState(() {});
    _syncTicker();
  }

  void _reactInPlace() {
    if (!widget.library.reactions) return;
    _haptic(HapticFeedback.selectionClick);
    if (_staticMode) return;
    _reactionPulse = 1;
    if (_effectsEnabled) {
      final Offset head = _headPosition();
      _effects.hearts(head, count: 2, color: _seed.accentColor);
      _effects.blush(head, color: _seed.accentColor);
    }
    setState(() {});
    _syncTicker();
  }

  void _onDoubleTap() {
    _cancelHold();
    _holdFired = false;
    if (!widget.library.reactions) return;
    _closePosePanel();
    if (widget.watchOnly) {
      _reactInPlace();
      return;
    }
    _haptic(HapticFeedback.lightImpact);
    if (_staticMode) return;
    _behavior.doubleTap();
    _clipSeconds = 0;
    if (_effectsEnabled) {
      final Offset head = _headPosition();
      _effects.sparkles(head, count: 8, color: _sparkleColor);
      _effects.hearts(head, count: 4, color: _seed.accentColor);
      _effects.stars(head, count: 3, color: _sparkleColor);
      _effects.confetti(head, count: 6, color: _seed.accentColor);
    }
    _applyPoseNow();
    setState(() {});
    _syncTicker();
  }

  Color get _sparkleColor {
    final AppPalette palette = AppPalette.of(context);
    return palette.accent;
  }

  Offset _headPosition() {
    final Rect bounds = _currentBounds;
    final double x = _x.clamp(bounds.left, bounds.right) + _spriteSize * 0.5;
    final double y = _y.clamp(bounds.top, bounds.bottom) + _spriteSize * 0.26;
    return Offset(x, y);
  }

  void _haptic(Future<void> Function() feedback) {
    if (widget.settings.hapticsEnabled) unawaited(feedback());
  }

  /// One option tap closes the menu immediately (short fade) and performs the
  /// action. There is no second confirmation and no double firing.
  void _selectPose(String key) {
    _haptic(HapticFeedback.selectionClick);
    _closePosePanel();
    if (widget.watchOnly) {
      _behavior.watchPose(key == 'sleep' ? 'sleep' : 'sit');
    } else {
      _behavior.setManualPose(key);
    }
    _applyPoseNow();
    _spawnForPose(_behavior.pose);
    setState(() {});
    _syncTicker();
  }

  void _openGallery() {
    _closePosePanel();
    final VoidCallback? callback = widget.onOpenGallery;
    if (callback != null) {
      callback();
      return;
    }
    final NavigatorState? navigator = widget.navigatorKey?.currentState;
    if (navigator == null) return;
    navigator.push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'SenpaiScreen'),
        builder: (_) => const SenpaiScreen(),
      ),
    );
  }

  void _onPanStart(DragStartDetails details) {
    _holdTimer?.cancel();
    if (_holdFired) return;
    _closePosePanel(animate: false);
    _dragging = true;
    _behavior.dragStart();
    _velocityX = 0;
    _velocityY = 0;
    _pendingThrow = false;
    _airborne = false;
    _clipSeconds = 0;
    if (_effectsEnabled) {
      _effects.sweat(_headPosition(), color: _sparkleColor);
    }
    _syncTicker();
    setState(() {});
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (!_dragging) return;
    final Rect bounds = _currentBounds;
    _x = (_x + details.delta.dx).clamp(bounds.left, bounds.right);
    _y = (_y + details.delta.dy).clamp(bounds.top, bounds.bottom);
    _notifyVisual();
  }

  void _onPanEnd(DragEndDetails details) {
    if (!_dragging) return;
    _finishDrag(details.velocity.pixelsPerSecond);
  }

  void _onPanCancel() {
    if (!_dragging) return;
    _finishDrag(Offset.zero);
  }

  void _finishDrag(Offset pixelsPerSecond) {
    _dragging = false;
    final Rect bounds = _currentBounds;
    if (_staticMode) {
      _y = bounds.bottom;
      _velocityX = 0;
      _velocityY = 0;
      _airborne = false;
      _behavior.land();
      if (widget.watchOnly) _behavior.watchPose('sit');
      _applyPoseNow();
      setState(() {});
      return;
    }
    final Offset velocity = CompanionThrow.velocityFromDrag(pixelsPerSecond);
    _pendingVelocityX = velocity.dx;
    _pendingVelocityY = velocity.dy;
    _behavior.dragEnd();
    _clipSeconds = 0;
    if (velocity == Offset.zero) {
      _pendingThrow = false;
      _airborne = true;
      _velocityX = 0;
      _velocityY = 0;
    } else {
      // CR-54b anticipation: a short squash before the throw leaves.
      _pendingThrow = true;
      _anticipation = 0.12;
      if (_effectsEnabled) {
        _effects.sweat(_headPosition(), color: _sparkleColor);
      }
    }
    _syncTicker();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final Size screen = MediaQuery.sizeOf(context);
    final Rect bounds = _boundsFor(screen);
    final double size = _spriteSize;
    final CompanionSeed seed = _seed;
    final double decodePx =
        (size * MediaQuery.devicePixelRatioOf(context)).clamp(48.0, 384.0);
    final AppPalette palette = AppPalette.of(context);

    return RepaintBoundary(
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: ValueListenableBuilder<int>(
                  valueListenable: _effects.revision,
                  builder: (BuildContext context, int revision, Widget? child) {
                    return CustomPaint(
                      key: const ValueKey<String>('companion-effects'),
                      painter: CompanionEffectsPainter(
                        particles: _effects.particles,
                        version: revision,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          ValueListenableBuilder<int>(
            valueListenable: _visualRevision,
            builder: (BuildContext context, int revision, Widget? child) {
              final double left = _x.clamp(bounds.left, bounds.right);
              final double top = _y.clamp(bounds.top, bounds.bottom);
              final CompanionClip clip = seed.clip(_pose);
              final int frame =
                  clip.frames[_frameIndex.clamp(0, clip.frames.length - 1)];
              final double canvasScale = size / seed.canvas;
              final double clipOffsetY = clip.y * canvasScale;
              final double frameShift = seed.frameShift(frame) * canvasScale;
              final List<CompanionEye> eyes = seed.eyesFor(frame);
              final double blinkAlpha = _blink.lidAlpha;

              final Widget spriteContent = SizedBox(
                width: size,
                height: size,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Image(
                      image: seed.frameImage(frame, decodePx: decodePx.round()),
                      width: size,
                      height: size,
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                      filterQuality: FilterQuality.medium,
                      semanticLabel:
                          '${seed.name}, ${_pose.replaceAll('_', ' ')}',
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          key: const ValueKey<String>('companion-blink'),
                          painter: _BlinkPainter(
                            eyes: eyes,
                            sourceCanvas: seed.canvas.toDouble(),
                            size: size,
                            alpha: blinkAlpha,
                            skin: seed.skinColor,
                            lash: seed.lashColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );

              final double transition = _staticMode ? 1.0 : _transition;
              final double landing = _staticMode ? 1.0 : _landing;
              final double transitionEase =
                  Curves.easeOutBack.transform(transition);
              final double anticipate =
                  (_anticipation / 0.12).clamp(0.0, 1.0);
              final double squash =
                  (1 - landing) * 0.12 + anticipate * 0.10;
              final double breath =
                  _staticMode ? 0 : math.sin(_breath * 2.4) * 0.008;
              final double pop = 0.92 + 0.08 * transitionEase;
              final double facing = _facing == 0 ? 1 : _facing;

              final Widget sprite = Opacity(
                opacity: (0.25 + 0.75 * transition).clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, _bounce * -4 - _reactionPulse * 2),
                  child: Transform.scale(
                    scaleX: facing * (pop + squash * 0.5 + breath),
                    scaleY: pop * (1 - squash) + breath,
                    alignment: Alignment.bottomCenter,
                    child: Transform.scale(
                      scale: clip.scale,
                      alignment: Alignment.bottomCenter,
                      child: Transform.translate(
                        offset: Offset(frameShift, clipOffsetY),
                        child: spriteContent,
                      ),
                    ),
                  ),
                ),
              );

              return Positioned(
                left: left,
                top: top,
                width: size,
                height: size,
                child: GestureDetector(
                  key: const ValueKey<String>('companion-sprite'),
                  behavior: HitTestBehavior.opaque,
                  onTapDown: _onTapDown,
                  onTapUp: (_) => _cancelHold(),
                  onTapCancel: _cancelHold,
                  onTap: _onTap,
                  onDoubleTap: _onDoubleTap,
                  onPanStart: _onPanStart,
                  onPanUpdate: _onPanUpdate,
                  onPanEnd: _onPanEnd,
                  onPanCancel: _onPanCancel,
                  child: RepaintBoundary(child: sprite),
                ),
              );
            },
          ),
          if (_panelOpen)
            Positioned.fill(
              child: GestureDetector(
                key: const ValueKey<String>('companion-menu-barrier'),
                behavior: HitTestBehavior.translucent,
                onTap: () => _closePosePanel(),
              ),
            ),
          if (_panelOpen || _panelFading)
            _PosePanel(
              seed: seed,
              currentPose: _behavior.pose,
              watchOnly: widget.watchOnly,
              onPose: _selectPose,
              onClose: () => _closePosePanel(),
              onGallery: _openGallery,
              palette: palette,
              opacity: _panelOpen ? 1 : 0,
              maxHeight: math.max(
                120,
                screen.height -
                    MediaQuery.paddingOf(context).top -
                    MediaQuery.paddingOf(context).bottom -
                    20,
              ),
            ),
        ],
      ),
    );
  }
}

class _PosePanel extends StatelessWidget {
  const _PosePanel({
    required this.seed,
    required this.currentPose,
    required this.watchOnly,
    required this.onPose,
    required this.onClose,
    required this.onGallery,
    required this.palette,
    required this.opacity,
    required this.maxHeight,
  });

  final CompanionSeed seed;
  final String currentPose;
  final bool watchOnly;
  final ValueChanged<String> onPose;
  final VoidCallback onClose;
  final VoidCallback onGallery;
  final AppPalette palette;
  final double opacity;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final double top = MediaQuery.paddingOf(context).top + 10;
    return Positioned(
      top: top,
      right: 10,
      child: AnimatedOpacity(
        opacity: opacity,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        child: IgnorePointer(
          ignoring: opacity < 1,
          child: TapRegion(
            onTapOutside: (_) => onClose(),
            child: Material(
              key: const ValueKey<String>('companion-pose-panel'),
              color: palette.surface.withValues(alpha: 0.97),
              elevation: 12,
              shadowColor: palette.shadow,
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 168,
                  maxHeight: math.max(180, maxHeight),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Wrap(
                        spacing: 4,
                        runSpacing: 3,
                        children: <Widget>[
                          for (final String key in watchOnly
                              ? const <String>['sit', 'sleep', 'close']
                              : CompanionBehavior.poseMenuOrder)
                            _PoseButton(
                              key: ValueKey<String>('companion-pose-$key'),
                              label: key == 'close'
                                  ? 'Close'
                                  : seed.poseLabel(
                                      key,
                                      CompanionBehavior
                                              .defaultPoseLabels[key] ??
                                          key,
                                    ),
                              selected: key == 'close'
                                  ? false
                                  : currentPose == key ||
                                      (key == 'walk' &&
                                          currentPose.startsWith('walk')),
                              onTap:
                                  key == 'close' ? onClose : () => onPose(key),
                              palette: palette,
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        width: double.infinity,
                        height: 32,
                        child: TextButton(
                          key: const ValueKey<String>('companion-pose-gallery'),
                          onPressed: onGallery,
                          style: TextButton.styleFrom(
                            backgroundColor:
                                palette.accent.withValues(alpha: 0.14),
                            foregroundColor: palette.accent,
                            padding: EdgeInsets.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text(
                            'Companions',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PoseButton extends StatelessWidget {
  const _PoseButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.palette,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 76,
      height: 32,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          backgroundColor: selected
              ? palette.accent.withValues(alpha: 0.20)
              : palette.surface2,
          foregroundColor: selected ? palette.accent : palette.textPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(7),
            side: BorderSide(
              color: selected ? palette.accent : palette.divider,
            ),
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ),
    );
  }
}

/// Draws skin-coloured lids and a lash line over the supplied eye boxes. The
/// painter lives inside the same transforms as the sprite, so flipping and
/// per-frame centring line up automatically.
class _BlinkPainter extends CustomPainter {
  const _BlinkPainter({
    required this.eyes,
    required this.sourceCanvas,
    required this.size,
    required this.alpha,
    required this.skin,
    required this.lash,
  });

  final List<CompanionEye> eyes;
  final double sourceCanvas;
  final double size;
  final double alpha;
  final Color skin;
  final Color lash;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    if (alpha <= 0.01 || eyes.isEmpty || sourceCanvas <= 0) return;
    final double scale = size / sourceCanvas;
    final Paint lid = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.fill
      ..color = skin.withValues(alpha: alpha);
    final Paint line = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = lash.withValues(alpha: alpha);
    for (final CompanionEye eye in eyes) {
      final double cx = (eye.left + eye.width * 0.5) * scale;
      final double cy = (eye.top + eye.height * 0.5) * scale;
      final double ew = eye.width * scale;
      final double eh = eye.height * scale;
      line.strokeWidth = math.max(1, ew * 0.10);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: ew,
          height: eh * 1.04,
        ),
        lid,
      );
      final Path lashPath = Path()
        ..moveTo(cx - ew * 0.44, cy - eh * 0.04)
        ..lineTo(cx, cy + eh * 0.16)
        ..lineTo(cx + ew * 0.44, cy - eh * 0.04);
      canvas.drawPath(lashPath, line);
    }
  }

  @override
  bool shouldRepaint(_BlinkPainter oldDelegate) =>
      oldDelegate.alpha != alpha ||
      oldDelegate.eyes != eyes ||
      oldDelegate.size != size ||
      oldDelegate.sourceCanvas != sourceCanvas;
}
