import 'package:flutter/material.dart';

import '../../core/network/network_allowlist.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/artwork.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/fullscreen_landscape.dart';
import '../catalogue/data/mock_catalogue.dart';
import 'hero_trailer_policy.dart';
import 'trailer_embed.dart';

/// S30 — Trailer.
///
/// CR-50, CR-75: when the metadata provider supplied an official YouTube id,
/// the screen plays the official embed in landscape and restores portrait on
/// exit. Titles without a trailer keep the designed unavailable state; no
/// third-party stream is ever extracted or downloaded.
class TrailerScreen extends StatefulWidget {
  const TrailerScreen({super.key, required this.entry});

  final CatalogueEntry entry;

  @override
  State<TrailerScreen> createState() => _TrailerScreenState();
}

class _TrailerScreenState extends State<TrailerScreen> {
  late bool _audio = HeroTrailerSession.audioEnabled;
  bool _ready = false;
  bool _error = false;
  int _attempt = 0;

  String? get _trailerId => widget.entry.title.trailerId;

  bool get _hasTrailer => isValidTrailerId(_trailerId);

  void _toggleAudio() {
    setState(() => _audio = !_audio);
    HeroTrailerSession.audioEnabled = _audio;
  }

  void _retry() {
    setState(() {
      _ready = false;
      _error = false;
      _attempt++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return FullscreenLandscape(
      child: Scaffold(
        key: const ValueKey<String>('trailer-screen'),
        backgroundColor: AppColors.bg,
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (_hasTrailer && !_error)
              OfficialTrailerView(
                key: ValueKey<String>('trailer-embed-$_attempt'),
                videoId: _trailerId!,
                muted: !_audio,
                controls: true,
                onReady: () {
                  if (mounted) setState(() => _ready = true);
                },
                onError: () {
                  if (mounted) {
                    setState(() {
                      _ready = false;
                      _error = true;
                    });
                  }
                },
              )
            else
              _TrailerUnavailable(
                entry: widget.entry,
                hasTrailer: _hasTrailer,
              ),
            if (_hasTrailer && !_ready && !_error)
              const Center(child: CircularProgressIndicator()),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.x2,
                    vertical: AppSpacing.x1,
                  ),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.glassStrong,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.glassBorder),
                        ),
                        child: IconButton(
                          key: const ValueKey<String>('trailer-back'),
                          tooltip: 'Back',
                          padding: EdgeInsets.zero,
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back_rounded),
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      if (_hasTrailer)
                        _ChromeButton(
                          key: const ValueKey<String>('trailer-audio'),
                          tooltip: _audio ? 'Mute trailer' : 'Unmute trailer',
                          icon: _audio
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                          onTap: _toggleAudio,
                        ),
                      if (_hasTrailer && _error)
                        _ChromeButton(
                          key: const ValueKey<String>('trailer-retry'),
                          tooltip: 'Retry trailer',
                          icon: Icons.refresh_rounded,
                          onTap: _retry,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (_hasTrailer)
              Positioned(
                left: AppSpacing.pageInset,
                bottom: AppSpacing.x2,
                child: Text(
                  'Official YouTube embed · youtube-nocookie.com',
                  style: AppText.caption.copyWith(
                    color: palette.textTertiary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TrailerUnavailable extends StatelessWidget {
  const _TrailerUnavailable({required this.entry, required this.hasTrailer});

  final CatalogueEntry entry;
  final bool hasTrailer;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final bool tmdb = NetworkAllowlist.isTmdbId(entry.id);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.pageInset,
          vertical: AppSpacing.x8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    Artwork(
                      artIndex: entry.title.artIndex,
                      seed: entry.title.title,
                      asset: entry.title.artAsset,
                      glyphSize: 90,
                      glyphOpacity: 0.12,
                      dim: 0.25,
                    ),
                    const Center(
                      child: Icon(
                        Icons.movie_filter_outlined,
                        size: 48,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.x4),
            Text(
              hasTrailer
                  ? 'Trailer unavailable'
                  : 'No official trailer for this title',
              style: AppText.title,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.x2),
            Text(
              hasTrailer
                  ? 'The official embed could not load. The title stays fully '
                      'available and the poster remains in the hero.'
                  : tmdb
                      ? 'TMDB has not supplied an official trailer for this '
                          'title. The title stays fully available.'
                      : 'The provider has not supplied an official trailer id '
                          'for this title. The title stays fully available.',
              style: AppText.body,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.x4),
            MetaPill(
              label: 'Official embeds only',
              color: palette.warning,
              icon: Icons.verified_outlined,
            ),
            const SizedBox(height: AppSpacing.x4),
            FilledButton.icon(
              key: const ValueKey<String>('trailer-back-to-title'),
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text('Back to title'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChromeButton extends StatelessWidget {
  const _ChromeButton({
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
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.glassStrong,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: Icon(icon, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}
