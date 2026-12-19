import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'core/navigation/app_page_transitions.dart';
import 'core/services/app_cache.dart';

import 'core/diagnostics/frame_timing_recorder.dart';
import 'core/services/launcher_icon.dart';
import 'core/settings/app_settings.dart';
import 'core/theme/app_theme.dart';
import 'core/ui/app_messenger.dart';
import 'core/update/update_center.dart';
import 'features/companions/companion_overlay.dart';
import 'features/sources/source_host.dart';
import 'features/sources/source_language_harvester.dart';
import 'features/sources/source_library.dart';
import 'features/startup/splash_screen.dart';

class MovexaApp extends StatefulWidget {
  const MovexaApp({
    super.key,
    required this.settings,
    this.home,
    this.companionMotion = true,
  });

  final AppSettingsController settings;
  final Widget? home;

  /// Tests hold the companion on one frame so `pumpAndSettle` cannot chase a
  /// perpetual ticker. Production keeps the default.
  final bool companionMotion;

  @override
  State<MovexaApp> createState() => _MovexaAppState();
}

class _MovexaAppState extends State<MovexaApp> with WidgetsBindingObserver {
  late final CompanionRouteTracker _companionTracker = CompanionRouteTracker();
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final List<NavigatorObserver> _navigatorObservers = <NavigatorObserver>[
    if (kProfileMode) FrameTimingNavigatorObserver(),
    _companionTracker,
  ];
  AppSettingsController? _listenedSettings;
  late _RootAppearanceSnapshot _appearance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _appearance = _RootAppearanceSnapshot.from(widget.settings);
    _attachSettings(widget.settings);
    // Language evidence starts filling on the first launch, even before the
    // viewer picks a content language. The harvester reads its persisted
    // index first, so a relaunch paints known badges immediately and only the
    // unfinished/stale work reaches the network.
    if (SourceHost.supported) {
      SourceLanguageHarvester.forSettings(widget.settings).start();
      // Adds the official MOVEXA providers manifest once; providers
      // themselves are only downloaded when the user installs one.
      unawaited(SourceLibrary(widget.settings).ensureOfficialMovexaRepo());
    }
    // One silent GitHub release check per session; the popup only appears
    // when a newer release (not skipped, not snoozed) is available.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final BuildContext? navigatorContext = _navigatorKey.currentContext;
      if (navigatorContext == null) return;
      unawaited(
        UpdateCenter.maybeShowAtStartup(navigatorContext, widget.settings),
      );
    });
  }

  @override
  void didUpdateWidget(covariant MovexaApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settings != widget.settings) {
      _attachSettings(widget.settings);
      _appearance = _RootAppearanceSnapshot.from(widget.settings);
    }
  }

  @override
  void dispose() {
    _listenedSettings?.removeListener(_onSettingsChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _attachSettings(AppSettingsController settings) {
    if (identical(_listenedSettings, settings)) return;
    _listenedSettings?.removeListener(_onSettingsChanged);
    _listenedSettings = settings;
    settings.addListener(_onSettingsChanged);
  }

  void _onSettingsChanged() {
    final AppSettingsController settings = widget.settings;
    final _RootAppearanceSnapshot next = _RootAppearanceSnapshot.from(settings);
    if (next == _appearance) return;
    _appearance = next;
    if (mounted) setState(() {});
  }

  @override
  void didChangePlatformBrightness() {
    super.didChangePlatformBrightness();
    final _RootAppearanceSnapshot next =
        _RootAppearanceSnapshot.from(widget.settings);
    if (next == _appearance) return;
    _appearance = next;
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Switch the launcher alias only after the user has left MOVEXA. Disabling
    // the alias that launched the current task while it is still foreground
    // would finish the task, so the preview must be allowed to play first.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(LauncherIcon.apply(widget.settings.appFace));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = widget.settings;
    final _RootAppearanceSnapshot appearance = _appearance;
    AppCache.applyImageLimit(appearance.cacheSize);
    return AppSettingsScope(
      settings: settings,
      child: MaterialApp(
        title: 'MOVEXA',
        debugShowCheckedModeBanner: false,
        navigatorKey: _navigatorKey,
        navigatorObservers: _navigatorObservers,
        scaffoldMessengerKey: appMessengerKey,
        theme: AppTheme.build(
          light: appearance.light,
          dim: appearance.dim,
          amoled: appearance.amoled,
          accent: appearance.accent,
          accentSecond: appearance.accentSecond,
          gradientAccent: appearance.gradientAccent,
          surfaceStyle: appearance.surfaceStyle,
          cardStyle: appearance.cardStyle,
          corners: appearance.cornerStyle,
          posterCorner: appearance.posterCorner,
          density: appearance.textDensity,
          textScale: appearance.textScale,
          glassIntensity: appearance.glassIntensity,
          glassTint: appearance.glassTintColor,
          fontFamily:
              appearance.fontFamily == 'System' ? null : appearance.fontFamily,
          highContrast: appearance.highContrast,
          boldText: appearance.boldText,
          largeTapTargets: appearance.largeTapTargets,
        ).copyWith(
          pageTransitionsTheme: const PageTransitionsTheme(
            builders: <TargetPlatform, PageTransitionsBuilder>{
              TargetPlatform.android: AppPageTransitionsBuilder(),
              TargetPlatform.iOS: AppPageTransitionsBuilder(),
              TargetPlatform.fuchsia: AppPageTransitionsBuilder(),
              TargetPlatform.linux: AppPageTransitionsBuilder(),
              TargetPlatform.macOS: AppPageTransitionsBuilder(),
              TargetPlatform.windows: AppPageTransitionsBuilder(),
            },
          ),
        ),
        builder: (BuildContext context, Widget? child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(appearance.textScale),
            ),
            child: CompanionOverlay(
              tracker: _companionTracker,
              motionEnabled: widget.companionMotion,
              navigatorKey: _navigatorKey,
              child: child ?? const SizedBox.shrink(),
            ),
          );
        },
        home: widget.home ?? const SplashScreen(),
      ),
    );
  }
}

/// Theme/cache/text-scale inputs that require rebuilding MaterialApp.
///
/// `AppSettingsScope` is an InheritedNotifier, so widgets that depend on
/// settings still update on their own. The root itself only needs to rebuild
/// when the theme, text scaler or image cache limit actually changes; every
/// other settings notification used to rebuild MaterialApp and its theme.
@immutable
class _RootAppearanceSnapshot {
  const _RootAppearanceSnapshot({
    required this.light,
    required this.dim,
    required this.amoled,
    required this.accent,
    required this.accentSecond,
    required this.gradientAccent,
    required this.surfaceStyle,
    required this.cardStyle,
    required this.cornerStyle,
    required this.posterCorner,
    required this.textDensity,
    required this.textScale,
    required this.glassIntensity,
    required this.glassTintColor,
    required this.fontFamily,
    required this.highContrast,
    required this.boldText,
    required this.largeTapTargets,
    required this.cacheSize,
  });

  factory _RootAppearanceSnapshot.from(AppSettingsController settings) {
    final Brightness platform =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    return _RootAppearanceSnapshot(
      light: settings.themeMode == AppThemeMode.light ||
          (settings.themeMode == AppThemeMode.system &&
              platform == Brightness.light),
      dim: settings.dim,
      amoled: settings.amoled,
      accent: settings.accent,
      accentSecond: settings.accentSecond,
      gradientAccent: settings.gradientAccent,
      surfaceStyle: settings.surfaceStyle,
      cardStyle: settings.cardStyle,
      cornerStyle: settings.cornerStyle,
      posterCorner: settings.posterCorner,
      textDensity: settings.textDensity,
      textScale: settings.textScale,
      glassIntensity: settings.glassIntensity,
      glassTintColor: settings.glassTintColor,
      fontFamily: settings.fontFamily,
      highContrast: settings.getPref<bool>('app.highContrast', false),
      boldText: settings.getPref<bool>('app.boldText', false),
      largeTapTargets: settings.getPref<bool>('app.largeTapTargets', false),
      cacheSize: settings.getPref<String>('app.cacheSize', '512 MB'),
    );
  }

  final bool light;
  final bool dim;
  final bool amoled;
  final Color accent;
  final Color? accentSecond;
  final bool gradientAccent;
  final SurfaceStyle surfaceStyle;
  final CardStyle cardStyle;
  final AppCornerStyle cornerStyle;
  final PosterCorner posterCorner;
  final TextDensity textDensity;
  final double textScale;
  final double glassIntensity;
  final Color glassTintColor;
  final String fontFamily;
  final bool highContrast;
  final bool boldText;
  final bool largeTapTargets;
  final String cacheSize;

  @override
  bool operator ==(Object other) {
    return other is _RootAppearanceSnapshot &&
        other.light == light &&
        other.dim == dim &&
        other.amoled == amoled &&
        other.accent == accent &&
        other.accentSecond == accentSecond &&
        other.gradientAccent == gradientAccent &&
        other.surfaceStyle == surfaceStyle &&
        other.cardStyle == cardStyle &&
        other.cornerStyle == cornerStyle &&
        other.posterCorner == posterCorner &&
        other.textDensity == textDensity &&
        other.textScale == textScale &&
        other.glassIntensity == glassIntensity &&
        other.glassTintColor == glassTintColor &&
        other.fontFamily == fontFamily &&
        other.highContrast == highContrast &&
        other.boldText == boldText &&
        other.largeTapTargets == largeTapTargets &&
        other.cacheSize == cacheSize;
  }

  @override
  int get hashCode => Object.hash(
        light,
        dim,
        amoled,
        accent,
        accentSecond,
        gradientAccent,
        surfaceStyle,
        cardStyle,
        cornerStyle,
        posterCorner,
        textDensity,
        textScale,
        glassIntensity,
        glassTintColor,
        fontFamily,
        highContrast,
        boldText,
        largeTapTargets,
        cacheSize,
      );
}
