import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/network/hero_artwork.dart';
import '../../core/network/network_allowlist.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/artwork.dart';
import '../catalogue/data/mock_catalogue.dart';
import '../metadata/data/metadata_service.dart';
import 'hero_trailer_policy.dart';
import 'trailer_embed.dart';

/// CR-50: the title hero. Shows the poster or banner for three seconds, then
/// hands the same rectangle to the official muted YouTube embed when the
/// autoplay policy allows. Every failure path leaves the poster in place.
class TitleHeroTrailer extends StatefulWidget {
  const TitleHeroTrailer({
    super.key,
    required this.entry,
    required this.onFullscreen,
    this.heroTag,
    this.heroVisible = true,
    this.parallax = 0,
    this.modeOverride,
    this.embedBuilder,
  });

  final CatalogueEntry entry;
  final VoidCallback onFullscreen;
  final String? heroTag;
  final bool heroVisible;
  final double parallax;

  /// Test seam: lets widget tests exercise the poster and play states without
  /// creating a platform WebView.
  @visibleForTesting
  final HeroTrailerMode? modeOverride;

  /// Test seam for the three-second hand-off. Production uses the official
  /// embed; tests substitute a plain widget and drive [onReady] themselves.
  @visibleForTesting
  final Widget Function(
    String videoId,
    bool muted,
    bool paused,
    VoidCallback onReady,
  )? embedBuilder;

  @override
  State<TitleHeroTrailer> createState() => _TitleHeroTrailerState();
}

class _TitleHeroTrailerState extends State<TitleHeroTrailer>
    with WidgetsBindingObserver {
  static const Duration _posterHold = Duration(seconds: 3);

  HeroTrailerMode _mode = HeroTrailerMode.none;
  bool _resolved = false;
  bool _started = false;
  bool _ready = false;
  bool _failed = false;
  bool _appActive = true;
  bool _audio = HeroTrailerSession.audioEnabled;

  Timer? _holdTimer;
  Timer? _failTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_resolved) return;
    _resolved = true;
    _resolve();
  }

  Future<void> _resolve() async {
    _resolved = true;
    final HeroTrailerMode? override = widget.modeOverride;
    if (override != null) {
      _mode = override;
      if (override == HeroTrailerMode.autoplay) _armHoldTimer();
      return;
    }
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    final bool reduceMotion = settings?.reduceMotion ?? false;
    final bool kidsBlocked = (settings?.profileKidsMode ?? false) &&
        (widget.entry.title.adultRated || widget.entry.title.providerAdult);
    final TrailerAutoplayPolicy policy =
        settings?.autoplayTrailers ?? TrailerAutoplayPolicy.always;
    if (!isValidTrailerId(widget.entry.title.trailerId)) {
      _applyMode(HeroTrailerMode.none);
      return;
    }
    final MetadataService metadata = MetadataService.instance;
    final bool configured = metadata.isConfigured;
    bool online = false;
    bool onWifi = false;
    if (configured) {
      online = await metadata.connectivity.isOnline();
      onWifi = await metadata.connectivity.isWifi();
    }
    if (!mounted) return;
    _applyMode(
      resolveHeroTrailerMode(
        trailerId: widget.entry.title.trailerId,
        configured: configured,
        reduceMotion: reduceMotion,
        kidsBlocked: kidsBlocked,
        policy: policy,
        online: online,
        onWifi: onWifi,
      ),
    );
  }

  void _applyMode(HeroTrailerMode mode) {
    if (!mounted) return;
    setState(() => _mode = mode);
    if (mode == HeroTrailerMode.autoplay) _armHoldTimer();
  }

  void _armHoldTimer() {
    _holdTimer?.cancel();
    _holdTimer = Timer(_posterHold, () {
      if (!mounted) return;
      if (!widget.heroVisible) {
        _holdTimer = Timer(_posterHold, () {
          if (mounted && widget.heroVisible) _start();
        });
        return;
      }
      _start();
    });
  }

  void _start() {
    if (_started || !isValidTrailerId(widget.entry.title.trailerId)) return;
    setState(() {
      _started = true;
      _failed = false;
    });
    _failTimer?.cancel();
    _failTimer = Timer(const Duration(seconds: 15), () {
      if (mounted && !_ready) _fail();
    });
  }

  void _fail() {
    _failTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _failed = true;
      _started = false;
      _ready = false;
      if (_mode == HeroTrailerMode.autoplay) {
        _mode = HeroTrailerMode.posterWithPlay;
      }
    });
  }

  void _onReady() {
    _failTimer?.cancel();
    if (!mounted) return;
    setState(() => _ready = true);
  }

  void _toggleAudio() {
    setState(() => _audio = !_audio);
    HeroTrailerSession.audioEnabled = _audio;
  }

  @override
  void didUpdateWidget(TitleHeroTrailer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool trailerChanged = oldWidget.entry.title.trailerId !=
            widget.entry.title.trailerId ||
        oldWidget.entry.title.adultRated != widget.entry.title.adultRated ||
        oldWidget.entry.title.providerAdult != widget.entry.title.providerAdult;
    if (trailerChanged) {
      _holdTimer?.cancel();
      _failTimer?.cancel();
      _mode = HeroTrailerMode.none;
      _resolved = false;
      _started = false;
      _ready = false;
      _failed = false;
      _resolve();
    }
    if (oldWidget.heroVisible != widget.heroVisible) {
      setState(() {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bool active = state == AppLifecycleState.resumed;
    if (_appActive == active) return;
    setState(() => _appActive = active);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _holdTimer?.cancel();
    _failTimer?.cancel();
    super.dispose();
  }

  bool get _paused => !widget.heroVisible || !_appActive;

  @override
  Widget build(BuildContext context) {
    final bool hasTrailer = _mode != HeroTrailerMode.none;
    final bool showPlayButton = hasTrailer && !_started;
    final bool loading = _started && !_ready;
    final String? trailerId = widget.entry.title.trailerId;
    // CR-77: the same Zangetsu-style decode as the Home hero. TMDB artwork is
    // upgraded to the `original` file and bounded by both edges, so the detail
    // hero is sharp without decoding a 4K bitmap for a 320 dp slot.
    final int heroCacheWidth = HeroArtwork.decodeWidth(context);
    final int heroCacheHeight =
        HeroArtwork.decodeHeight(context, AppSizes.detailHeroHeight);

    Widget artwork = Artwork(
      artIndex: widget.entry.title.artIndex,
      seed: widget.entry.title.title,
      asset: widget.entry.title.artAsset,
      imageUrl: HeroArtwork.resolved(
        banner: widget.entry.title.bannerUrl,
        poster: widget.entry.title.posterUrl,
      ),
      imageCacheWidth: heroCacheWidth,
      imageCacheHeight: heroCacheHeight,
      imageResizePolicy: ResizeImagePolicy.fit,
      imageAlignment: Alignment.topCenter,
      glyphSize: AppSizes.heroGlyph,
      glyphOpacity: 0.10,
      glyphAlignment: Alignment.topRight,
    );
    if (widget.heroTag != null) {
      artwork = Hero(tag: widget.heroTag!, child: artwork);
    }
    artwork = Transform.translate(
      offset: Offset(0, widget.parallax * 36),
      child: Transform.scale(scale: 1.06, child: artwork),
    );

    return Stack(
      key: const ValueKey<String>('hero-trailer-poster'),
      fit: StackFit.expand,
      children: <Widget>[
        ColoredBox(color: AppColors.bg, child: artwork),
        if (_started && trailerId != null)
          IgnorePointer(
            child: AnimatedOpacity(
              opacity: _ready ? 1 : 0,
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOut,
              child: widget.embedBuilder != null
                  ? widget.embedBuilder!(
                      trailerId,
                      !_audio,
                      _paused,
                      _onReady,
                    )
                  : OfficialTrailerView(
                      key: const ValueKey<String>('hero-trailer-embed'),
                      videoId: trailerId,
                      muted: !_audio,
                      paused: _paused,
                      onReady: _onReady,
                      onError: _fail,
                    ),
            ),
          ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                AppColors.overlaySoft,
                AppColors.overlayMedium,
                AppColors.bg,
              ],
              stops: <double>[0, 0.55, 1],
            ),
          ),
        ),
        if (hasTrailer)
          Positioned(
            top: MediaQuery.paddingOf(context).top + 56,
            right: AppSpacing.pageInset,
            child: Row(
              children: <Widget>[
                _GlassButton(
                  key: const ValueKey<String>('hero-trailer-audio'),
                  tooltip: _audio ? 'Mute trailer' : 'Unmute trailer',
                  icon: _audio
                      ? Icons.volume_up_rounded
                      : Icons.volume_off_rounded,
                  onTap: _toggleAudio,
                ),
                const SizedBox(width: AppSpacing.x2),
                _GlassButton(
                  key: const ValueKey<String>('hero-trailer-fullscreen'),
                  tooltip: 'Full-screen trailer',
                  icon: Icons.fullscreen_rounded,
                  onTap: widget.onFullscreen,
                ),
              ],
            ),
          ),
        if (showPlayButton || loading)
          Center(
            child: GestureDetector(
              key: const ValueKey<String>('hero-trailer-play'),
              onTap: showPlayButton && !loading ? _start : null,
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.glassStrong,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.glassBorder),
                ),
                child: loading
                    ? const Padding(
                        padding: EdgeInsets.all(20),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        _failed
                            ? Icons.refresh_rounded
                            : Icons.play_arrow_rounded,
                        size: 36,
                        color: AppColors.textPrimary,
                      ),
              ),
            ),
          ),
        Positioned(
          left: AppSpacing.pageInset,
          right: AppSpacing.pageInset,
          bottom: AppSpacing.x4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                widget.entry.title.tagline,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.headline.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.x1),
              Text(
                widget.entry.title.type.toUpperCase(),
                style: AppText.overline.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if (hasTrailer) ...<Widget>[
                const SizedBox(height: AppSpacing.x1),
                Row(
                  children: <Widget>[
                    const Icon(
                      Icons.smart_display_outlined,
                      size: 12,
                      color: AppColors.textTertiary,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        _mode == HeroTrailerMode.autoplay
                            ? 'Official trailer · muted'
                            : 'Official trailer available',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (_failed)
          Positioned(
            left: AppSpacing.pageInset,
            right: AppSpacing.pageInset,
            bottom: AppSpacing.x4 + 46,
            child: Text(
              'Trailer unavailable. The poster stays.',
              key: const ValueKey<String>('hero-trailer-error'),
              style: AppText.caption.copyWith(color: AppColors.textTertiary),
            ),
          ),
        if (NetworkAllowlist.isAniListId(widget.entry.id))
          Positioned(
            left: AppSpacing.pageInset,
            bottom: AppSpacing.x1,
            child: Text(
              'Metadata provided by AniList',
              style: AppText.overline.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
          ),
        if (NetworkAllowlist.isTmdbId(widget.entry.id))
          Positioned(
            left: AppSpacing.pageInset,
            bottom: AppSpacing.x1,
            child: Text(
              'Metadata provided by TMDB',
              style: AppText.overline.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
          ),
      ],
    );
  }
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.glassStrong,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: Icon(icon, size: 20, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}
