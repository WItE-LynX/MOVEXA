import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/tokens/token_service.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/page_scaffold.dart';
import '../companions/data/companion_library.dart';
import '../companions/data/companion_models.dart';

/// S88 — Senpai companion gallery (CR-42).
///
/// The shelf follows the supplied 143-companion library. Osage-chan is the one
/// free companion and opens the shelf first; Hitori Gotou and every other card
/// stay locked at the same token price. The local ledger can only be granted in
/// debug/profile builds.
class SenpaiScreen extends StatefulWidget {
  const SenpaiScreen({super.key});

  @override
  State<SenpaiScreen> createState() => _SenpaiScreenState();
}

enum _ShelfFilter { all, unlocked, locked }

class _SenpaiScreenState extends State<SenpaiScreen> {
  _ShelfFilter _filter = _ShelfFilter.all;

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

  void _unlock(CompanionLibrary library, CompanionSeed seed) {
    final CompanionUnlockResult result = library.unlock(seed);
    switch (result) {
      case CompanionUnlockResult.unlocked:
        library.select(seed);
        _showMessage(context, '${seed.name} unlocked and summoned.');
        return;
      case CompanionUnlockResult.alreadyUnlocked:
        library.select(seed);
        return;
      case CompanionUnlockResult.notEnoughTokens:
        showAppDialog(
          context,
          title: 'Not enough tokens',
          message:
              '${seed.name} costs ${seed.tokenPrice} tokens. The DEV grant is '
              'in the top-right menu; the real ledger arrives with accounts.',
          confirmLabel: 'OK',
          cancelLabel: 'Close',
        );
        return;
      case CompanionUnlockResult.readOnly:
        _showMessage(context, 'Unlock with tokens, coming with accounts.');
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final CompanionLibrary library = CompanionLibrary(settings: settings);
    final MockTokenService? mock = library.tokens is MockTokenService
        ? library.tokens as MockTokenService
        : null;
    final List<CompanionSeed> seeds = <CompanionSeed>[
      for (final CompanionSeed seed in library.companions)
        if (_filter == _ShelfFilter.all ||
            (_filter == _ShelfFilter.unlocked && library.isUnlocked(seed)) ||
            (_filter == _ShelfFilter.locked && !library.isUnlocked(seed)))
          seed,
    ];

    return AnimatedBuilder(
      animation: settings,
      builder: (BuildContext context, Widget? _) {
        return AppPageScaffold(
          key: const ValueKey<String>('senpai-screen'),
          title: 'Senpai',
          actions: <Widget>[
            _BalanceChip(balance: library.tokens.balance),
            if (mock != null)
              PopupMenuButton<String>(
                key: const ValueKey<String>('companion-dev-menu'),
                tooltip: 'Companion dev tools',
                onSelected: (String value) {
                  if (value == 'grant') {
                    final int next = mock.grant(300);
                    _showMessage(context, 'Granted 300 tokens. Balance $next.');
                  }
                },
                itemBuilder: (BuildContext context) =>
                    const <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    value: 'grant',
                    child: Text('Grant 300 tokens (DEV)'),
                  ),
                ],
              ),
          ],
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
                            '${library.unlockedCount} unlocked',
                            style: AppText.caption.copyWith(
                              color: palette.textTertiary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.x1),
                      Text(
                        'Free companion plus locked art. Token unlocks work in '
                        'debug and profile builds; release builds wait for accounts.',
                        style: AppText.caption.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.x3),
                      Wrap(
                        spacing: AppSpacing.x2,
                        runSpacing: AppSpacing.x2,
                        children: <Widget>[
                          for (final _ShelfFilter filter in _ShelfFilter.values)
                            ChoiceChip(
                              key: ValueKey<String>(
                                'companion-filter-${filter.name}',
                              ),
                              label: Text(_filterLabel(filter, library)),
                              selected: _filter == filter,
                              onSelected: (_) =>
                                  setState(() => _filter = filter),
                            ),
                        ],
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
                      final CompanionSeed seed = seeds[index];
                      return _CompanionCard(
                        key: ValueKey<String>('companion-card-${seed.id}'),
                        seed: seed,
                        library: library,
                        onSummon: () => _summon(library, seed),
                        onDismiss: () => _dismiss(library, seed),
                        onUnlock: () => _unlock(library, seed),
                      );
                    },
                    childCount: seeds.length,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _filterLabel(_ShelfFilter filter, CompanionLibrary library) {
    switch (filter) {
      case _ShelfFilter.all:
        return 'All';
      case _ShelfFilter.unlocked:
        return 'Unlocked';
      case _ShelfFilter.locked:
        return 'Locked';
    }
  }
}

class _BalanceChip extends StatelessWidget {
  const _BalanceChip({required this.balance});

  final int balance;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      key: const ValueKey<String>('companion-balance'),
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.x2),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x3,
        vertical: AppSpacing.x1,
      ),
      decoration: BoxDecoration(
        color: palette.surface2,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: palette.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.workspace_premium_outlined,
              size: 16, color: palette.accent),
          const SizedBox(width: AppSpacing.x1),
          Text('$balance', style: AppText.rowLabel),
        ],
      ),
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
                const SizedBox(height: 2),
                Text(
                  active.source,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(color: palette.textSecondary),
                ),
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
    required this.onUnlock,
  });

  final CompanionSeed seed;
  final CompanionLibrary library;
  final VoidCallback onSummon;
  final VoidCallback onDismiss;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final bool unlocked = library.isUnlocked(seed);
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
                    dimmed: !unlocked,
                  ),
                ),
                Positioned(
                  top: AppSpacing.x2,
                  left: AppSpacing.x2,
                  child: _StatePill(
                    label: seed.free
                        ? 'Free'
                        : unlocked
                            ? 'Unlocked'
                            : '${seed.tokenPrice} tokens',
                    accent: seed.free || unlocked,
                  ),
                ),
                if (!unlocked)
                  Positioned(
                    top: AppSpacing.x2,
                    right: AppSpacing.x2,
                    child: Icon(
                      Icons.lock_outline_rounded,
                      size: 18,
                      color: palette.textSecondary,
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
                Text(
                  seed.source,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(color: palette.textTertiary),
                ),
                const SizedBox(height: AppSpacing.x2),
                SizedBox(
                  width: double.infinity,
                  child: _action(context, palette, unlocked, active),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _action(
    BuildContext context,
    AppPalette palette,
    bool unlocked,
    bool active,
  ) {
    if (!unlocked) {
      if (!library.tokens.isMock) {
        return Text(
          'Unlock with tokens, coming with accounts',
          key: ValueKey<String>('companion-action-${seed.id}'),
          style: AppText.caption.copyWith(color: palette.textTertiary),
        );
      }
      return OutlinedButton(
        key: ValueKey<String>('companion-action-${seed.id}'),
        onPressed: onUnlock,
        child: Text('Unlock · ${seed.tokenPrice}'),
      );
    }
    return FilledButton.tonal(
      key: ValueKey<String>('companion-action-${seed.id}'),
      onPressed: active ? onDismiss : onSummon,
      child: Text(active ? 'Dismiss' : 'Summon'),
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
