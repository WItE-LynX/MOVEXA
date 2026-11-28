import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/ui/artwork.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/fullscreen_landscape.dart';
import '../catalogue/data/mock_catalogue.dart';

/// S30 - Trailer.
///
/// No trailer provider key exists in v1, so the screen never pretends to load
/// third-party video. It shows the kit player surface, a short local loading
/// state and the documented "unavailable without a provider key" state.
class TrailerScreen extends StatefulWidget {
  const TrailerScreen({super.key, required this.entry});

  final CatalogueEntry entry;

  @override
  State<TrailerScreen> createState() => _TrailerScreenState();
}

class _TrailerScreenState extends State<TrailerScreen> {
  bool _loading = true;
  bool _muted = true;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return FullscreenLandscape(
      child: Scaffold(
        key: const ValueKey<String>('trailer-screen'),
        backgroundColor: palette.bg,
        appBar: AppBar(
          title: const Text('Trailer'),
          actions: <Widget>[
            IconButton(
              tooltip: _muted ? 'Unmute' : 'Mute',
              onPressed: () => setState(() => _muted = !_muted),
              icon: Icon(
                _muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageInset,
              AppSpacing.x4,
              AppSpacing.pageInset,
              AppSpacing.x8,
            ),
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      Artwork(
                        artIndex: widget.entry.title.artIndex,
                        seed: widget.entry.title.title,
                        glyphSize: 90,
                        glyphOpacity: 0.12,
                        dim: 0.25,
                      ),
                      Center(
                        child: _loading
                            ? const CircularProgressIndicator()
                            : Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: AppColors.scrim,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: palette.divider,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.play_arrow_rounded,
                                  size: 32,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.x4),
              Text(
                _loading
                    ? 'Preparing the local trailer surface…'
                    : 'Trailer unavailable',
                style: AppText.title,
              ),
              const SizedBox(height: AppSpacing.x2),
              Text(
                _loading
                    ? 'No network request is made while this local state runs.'
                    : 'No trailer provider key is configured for v1, so no '
                        'third-party video is requested. The title itself stays '
                        'fully available.',
                style: AppText.body,
              ),
              const SizedBox(height: AppSpacing.x4),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _loading ? null : () => setState(() {}),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Retry'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.x3),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: const Text('Back to title'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.x4),
              MetaPill(
                label: 'No provider key · U13',
                color: palette.warning,
                icon: Icons.key_off_outlined,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
