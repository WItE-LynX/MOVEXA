import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/ui/artwork.dart';

/// S88 — Senpai companions (shell only).
///
/// Phase 4 ships the hamburger entry, the empty state and the free/locked
/// placeholder cards. Roaming, touch reactions, idle animation and token
/// unlock are explicitly not built; no third-party character art is used.
class SenpaiScreen extends StatelessWidget {
  const SenpaiScreen({super.key});

  static const List<_CompanionSlot> _slots = <_CompanionSlot>[
    _CompanionSlot(
      name: 'Senpai',
      tagline: 'Your first companion',
      artIndex: 0,
      free: true,
    ),
    _CompanionSlot(
      name: 'Kohai',
      tagline: 'Unlocks with tokens',
      artIndex: 2,
    ),
    _CompanionSlot(
      name: 'Sensei',
      tagline: 'Unlocks with tokens',
      artIndex: 5,
    ),
    _CompanionSlot(
      name: 'Rival',
      tagline: 'Unlocks with tokens',
      artIndex: 6,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Scaffold(
      key: const ValueKey<String>('senpai-screen'),
      backgroundColor: palette.bg,
      appBar: AppBar(title: const Text('Senpai')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x2,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(AppSpacing.x5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: palette.divider),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  palette.accent.withValues(alpha: 0.14),
                  palette.surface,
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Companions coming soon.', style: AppText.headline),
                const SizedBox(height: AppSpacing.x2),
                Text(
                  'Original chibi companions will live on top of MOVEXA, '
                  'roam the screen and react when you touch them. This build '
                  'shows the shell only.',
                  style: AppText.body.copyWith(color: palette.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.x5),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _slots.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: AppSizes.gridSpacing,
              mainAxisSpacing: AppSizes.gridSpacing,
              childAspectRatio: 0.86,
            ),
            itemBuilder: (BuildContext context, int index) {
              return _CompanionCard(slot: _slots[index]);
            },
          ),
          const SizedBox(height: AppSpacing.x5),
          Container(
            padding: const EdgeInsets.all(AppSpacing.x4),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: palette.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.lock_clock_outlined,
                      size: 18,
                      color: palette.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.x2),
                    Expanded(
                      child: Text(
                        'Not enabled in this build',
                        style: AppText.rowTitle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.x2),
                Text(
                  'Roaming, touch reactions, idle animation and token unlock '
                  'arrive in a later phase. The first companion is free; the '
                  'others use the token system when it exists.',
                  style: AppText.caption.copyWith(color: palette.textSecondary),
                ),
                const SizedBox(height: AppSpacing.x3),
                Text('Asset request', style: AppText.overline),
                const SizedBox(height: AppSpacing.x1),
                Text(
                  'Transparent PNG or WebP, at least 1024 px tall, one neutral '
                  'idle pose and 2–3 reaction poses per companion. Original '
                  'characters only; no third-party character or logo.',
                  style: AppText.caption.copyWith(color: palette.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompanionSlot {
  const _CompanionSlot({
    required this.name,
    required this.tagline,
    required this.artIndex,
    this.free = false,
  });

  final String name;
  final String tagline;
  final int artIndex;
  final bool free;
}

class _CompanionCard extends StatelessWidget {
  const _CompanionCard({required this.slot});

  final _CompanionSlot slot;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Semantics(
      label: '${slot.name}, ${slot.free ? 'free' : 'locked'}',
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: palette.divider),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Artwork(
              artIndex: slot.artIndex,
              seed: slot.name,
              glyphSize: 96,
              glyphOpacity: 0.10,
              dim: 0.28,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    Colors.transparent,
                    AppColors.overlayStrong,
                    palette.bg,
                  ],
                  stops: const <double>[0, 0.62, 1],
                ),
              ),
            ),
            Positioned(
              top: AppSpacing.x3,
              right: AppSpacing.x3,
              child: _SlotPill(free: slot.free),
            ),
            if (!slot.free)
              Center(
                child: Icon(
                  Icons.lock_outline_rounded,
                  size: 30,
                  color: Colors.white.withValues(alpha: 0.55),
                ),
              ),
            Positioned(
              left: AppSpacing.x3,
              right: AppSpacing.x3,
              bottom: AppSpacing.x3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    slot.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.rowTitle,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    slot.tagline,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlotPill extends StatelessWidget {
  const _SlotPill({required this.free});

  final bool free;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final Color color = free ? AppColors.success : palette.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.overlayBar,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.42)),
      ),
      child: Text(
        free ? 'Free' : 'Unlock with tokens',
        style: AppText.pill.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
