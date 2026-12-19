import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/page_scaffold.dart';
import '../companions/data/companion_library.dart';
import '../companions/data/companion_models.dart';

/// S88 — Senpai companion gallery (CR-42, CR-71).
///
/// The shelf follows the supplied 143-companion library. Every companion is
/// included; Osage-chan is the default and opens the shelf first. All art
/// stays on the device.
class SenpaiScreen extends StatefulWidget {
  const SenpaiScreen({super.key});

  @override
  State<SenpaiScreen> createState() => _SenpaiScreenState();
}

class _SenpaiScreenState extends State<SenpaiScreen> {
  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _summon(CompanionLibrary library, CompanionSeed seed) {
    library.select(seed);
    _showMessage(context, '${seed.name} summoned.');
  }

  void _dismiss(CompanionLibrary library, CompanionSeed seed) {
    library.dismiss();
    _showMessage(context, '${seed.name} dismissed.');
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final CompanionLibrary library = CompanionLibrary(settings: settings);

    return AnimatedBuilder(
      animation: settings,
      builder: (BuildContext context, Widget? _) {
        return AppPageScaffold(
          key: const ValueKey<String>('senpai-screen'),
          title: 'Senpai',
          body: CustomScrollView(
            slivers: <Widget>[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageInset,
                  AppSpacing.x2,
                  AppSpacing.pageInset,
                  AppSpacing.x4,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _ActiveCard(
                        library: library,
                        onSummon: () =>
                            _summon(library, library.activeCompanion),
                        onDismiss: () =>
                            _dismiss(library, library.activeCompanion),
                      ),
                      const SizedBox(height: AppSpacing.x5),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              '${library.companions.length} companions',
                              style: AppText.headline,
                            ),
                          ),
                          Text(
                            'All included',
                            style: AppText.caption.copyWith(
                              color: palette.textTertiary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.x1),
                      Text(
                        'Every companion is included. Osage-chan is the '
                        'default. All art stays on the device.',
                        style: AppText.caption.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageInset,
                  0,
                  AppSpacing.pageInset,
                  AppSpacing.x8,
                ),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: AppSizes.gridSpacing,
                    mainAxisSpacing: AppSizes.gridSpacing,
                    childAspectRatio: 0.70,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (BuildContext context, int index) {
                      final CompanionSeed seed = library.companions[index];
                      return _CompanionCard(
                        key: ValueKey<String>('companion-card-${seed.id}'),
                        seed: seed,
                        library: library,
                        onSummon: () => _summon(library, seed),
                        onDismiss: () => _dismiss(library, seed),
                      );
                    },
                    childCount: library.companions.length,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ActiveCard extends StatelessWidget {
  const _ActiveCard({
    required this.library,
    required this.onSummon,
    required this.onDismiss,
  });

  final CompanionLibrary library;
  final VoidCallback onSummon;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final CompanionSeed active = library.activeCompanion;
    final bool visible = library.visible;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.x4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: palette.divider),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            active.accentColor.withValues(alpha: 0.20),
            palette.surface,
          ],
        ),
      ),
      child: Row(
        children: <Widget>[
          _Preview(seed: active, size: 74, dimmed: !visible),
          const SizedBox(width: AppSpacing.x4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(active.name, style: AppText.rowTitle),
                if (active.source.trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    active.source,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.x2),
                Text(
                  visible ? 'Roaming now' : 'Dismissed',
                  style: AppText.caption.copyWith(
                    color: visible ? palette.accent : palette.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.x2),
          FilledButton.tonal(
            key: const ValueKey<String>('companion-active-toggle'),
            onPressed: visible ? onDismiss : onSummon,
            child: Text(visible ? 'Dismiss' : 'Summon'),
          ),
        ],
      ),
    );
  }
}

class _CompanionCard extends StatelessWidget {
  const _CompanionCard({
    super.key,
    required this.seed,
    required this.library,
    required this.onSummon,
    required this.onDismiss,
  });

  final CompanionSeed seed;
  final CompanionLibrary library;
  final VoidCallback onSummon;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final bool active =
        library.activeCompanion.id == seed.id && library.visible;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: active ? palette.accent : palette.divider,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                ColoredBox(
                  color: Color.alphaBlend(
                    seed.accentColor.withValues(alpha: 0.12),
                    palette.surface2,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.x3),
                  child: _Preview(
                    seed: seed,
                    size: 96,
                    dimmed: false,
                  ),
                ),
                Positioned(
                  top: AppSpacing.x2,
                  left: AppSpacing.x2,
                  child: _StatePill(
                    label: seed.isDefault ? 'Default' : 'Included',
                    accent: seed.isDefault,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.x3,
              AppSpacing.x2,
              AppSpacing.x3,
              AppSpacing.x3,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  seed.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.rowTitle,
                ),
                if (seed.source.trim().isNotEmpty)
                  Text(
                    seed.source,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        AppText.caption.copyWith(color: palette.textTertiary),
                  ),
                const SizedBox(height: AppSpacing.x2),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonal(
                    key: ValueKey<String>('companion-action-${seed.id}'),
                    onPressed: active ? onDismiss : onSummon,
                    child: Text(active ? 'Dismiss' : 'Summon'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({
    required this.seed,
    required this.size,
    required this.dimmed,
  });

  final CompanionSeed seed;
  final double size;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Opacity(
        opacity: dimmed ? 0.42 : 1,
        child: Image.asset(
          seed.previewAsset,
          width: size,
          height: size,
          fit: BoxFit.contain,
          cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
          filterQuality: FilterQuality.medium,
          errorBuilder:
              (BuildContext context, Object error, StackTrace? stack) {
            return Icon(
              Icons.auto_awesome_rounded,
              size: size * 0.55,
              color: seed.accentColor,
            );
          },
        ),
      ),
    );
  }
}

class _StatePill extends StatelessWidget {
  const _StatePill({required this.label, required this.accent});

  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x2,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: accent
            ? palette.accent.withValues(alpha: 0.16)
            : palette.surface2.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: AppText.caption.copyWith(
          color: accent ? palette.accent : palette.textSecondary,
        ),
      ),
    );
  }
}
