import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';
import '../player/player_controls_config.dart';

/// S46 — arrange the player's buttons: top bar, left group, right group or
/// hidden. Everything here is read by the local player on its next build.
///
/// The preview is deliberately part of the screen: editing three lists without
/// seeing the result is guesswork, and the top bar's five-button cap only makes
/// sense when the title is visibly squeezed beside it.
class PlayerControlsScreen extends StatefulWidget {
  const PlayerControlsScreen({super.key});

  @override
  State<PlayerControlsScreen> createState() => _PlayerControlsScreenState();
}

class _PlayerControlsScreenState extends State<PlayerControlsScreen> {
  AppSettingsController? _settings;
  PlayerControlsConfig? _config;
  bool _migrationScheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_config != null) return;
    _settings = AppSettingsScope.of(context);
    _config = PlayerControlsConfig.loadMigrated(_settings!);
    if (!_migrationScheduled) {
      _migrationScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final AppSettingsController? settings = _settings;
        if (!mounted || settings == null) return;
        PlayerControlsConfig.ensureMigrated(settings);
      });
    }
  }

  PlayerControlsConfig get _layout => _config ?? PlayerControlsConfig.defaults;

  void _apply(PlayerControlsConfig next) {
    final AppSettingsController? settings = _settings;
    if (settings == null) return;
    final PlayerControlsConfig clean = next.sanitised();
    setState(() => _config = clean);
    clean.save(settings);
  }

  void _reset() {
    final AppSettingsController? settings = _settings;
    if (settings == null) return;
    settings.setShowSubtitlesControl(true);
    setState(() => _config = PlayerControlsConfig.defaults);
    PlayerControlsConfig.defaults.save(settings);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppSettingsController? settings = _settings;
    return AppPageScaffold(
      key: const ValueKey<String>('settings-page-Player controls'),
      title: 'Player controls',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x3,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: <Widget>[
          const InfoBanner(
            message: 'Move any button to the top bar, either bottom group or '
                'Hidden. More always stays reachable; play, seek, back and lock '
                'are fixed. The player updates on its next build.',
          ),
          const SizedBox(height: AppSpacing.x4),
          _PlayerPreview(config: _layout),
          const SizedBox(height: AppSpacing.x4),
          for (final PlayerControlSlot slot
              in PlayerControlSlot.values) ...<Widget>[
            SettingsSectionLabel(
              slot == PlayerControlSlot.top
                  ? '${slot.label} · ${_layout.top.length}/${PlayerControlsConfig.maxTop}'
                  : slot.label,
            ),
            _slotCard(slot),
            const SizedBox(height: AppSpacing.x4),
          ],
          const SettingsSectionLabel('Always on'),
          SettingsCard(
            children: const <Widget>[
              SettingsTile(
                icon: Icons.play_arrow_rounded,
                title: 'Play / pause',
                subtitle: 'Primary transport control',
                trailing: _LockedBadge(),
              ),
              SettingsTile(
                icon: Icons.linear_scale_rounded,
                title: 'Seek bar',
                subtitle: 'Scrub, MegaSkip and remaining time',
                trailing: _LockedBadge(),
              ),
              SettingsTile(
                icon: Icons.arrow_back_rounded,
                title: 'Back',
                subtitle: 'Leave the player and keep progress',
                trailing: _LockedBadge(),
              ),
            ],
          ),
          const SettingsSectionLabel('Subtitle fallback'),
          SettingsCard(
            children: <Widget>[
              SettingsSwitchTile(
                key: const ValueKey<String>('control-subtitles'),
                icon: Icons.subtitles_outlined,
                title: 'Subtitle button',
                subtitle:
                    'Show a CC button when Audio & subtitles is not on a bar',
                value: settings?.showSubtitlesControl ?? true,
                onChanged: (bool value) =>
                    settings?.setShowSubtitlesControl(value),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x4),
          Text(
            'Reset returns the player to Speed, Audio & subtitles, Quality, '
            'Sources and More on the left; Rotate and Aspect ratio on the '
            'right; Player info on top.',
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
          SettingsResetButton(
            onReset: _reset,
            message: 'Player controls return to their default layout.',
          ),
        ],
      ),
    );
  }

  Widget _slotCard(PlayerControlSlot slot) {
    final List<String> ids = _layout.forSlot(slot);
    if (ids.isEmpty) {
      return SettingsCard(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.x4),
            child: Center(
              child: Text(
                slot == PlayerControlSlot.hidden
                    ? 'Every control is on a bar.'
                    : 'Nothing here. Use Move on a control below.',
                textAlign: TextAlign.center,
                style: AppText.caption.copyWith(
                  color: AppPalette.of(context).textTertiary,
                ),
              ),
            ),
          ),
        ],
      );
    }
    if (slot == PlayerControlSlot.hidden) {
      return SettingsCard(
        children: <Widget>[
          for (final String id in ids) _row(id, slot),
        ],
      );
    }
    return SettingsCard(
      children: <Widget>[
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorderItem: (int oldIndex, int newIndex) =>
              _apply(_layout.reordered(slot, oldIndex, newIndex)),
          children: <Widget>[
            for (int index = 0; index < ids.length; index++)
              _row(ids[index], slot, dragIndex: index),
          ],
        ),
      ],
    );
  }

  Widget _row(String id, PlayerControlSlot slot, {int? dragIndex}) {
    final AppPalette palette = AppPalette.of(context);
    final PlayerControl control = playerControlById(id)!;
    final bool hidden = slot == PlayerControlSlot.hidden;
    final bool topFull = _layout.top.length >= PlayerControlsConfig.maxTop;
    final Color tint = hidden ? palette.textTertiary : palette.textPrimary;
    return Padding(
      key: ValueKey<String>('player-control-row-${slot.name}-$id'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x2,
        vertical: AppSpacing.x2,
      ),
      child: Row(
        children: <Widget>[
          if (dragIndex != null)
            ReorderableDragStartListener(
              index: dragIndex,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(
                  end: AppSpacing.x2,
                ),
                child: Icon(
                  Icons.drag_indicator_rounded,
                  size: 19,
                  color: palette.textTertiary,
                ),
              ),
            )
          else
            const SizedBox(width: 27),
          Icon(control.icon, size: 20, color: tint),
          const SizedBox(width: AppSpacing.x3),
          Expanded(
            child: Text(
              control.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body.copyWith(color: tint),
            ),
          ),
          if (control.pinned)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: AppSpacing.x2),
              child: Text(
                'Pinned',
                style: AppText.caption.copyWith(
                  color: palette.textTertiary,
                ),
              ),
            ),
          PopupMenuButton<PlayerControlSlot>(
            key: ValueKey<String>('player-control-move-$id'),
            tooltip: 'Move ${control.label}',
            color: palette.surface2,
            onSelected: (PlayerControlSlot target) {
              if (target == slot) return;
              _apply(_layout.moved(id, target));
            },
            itemBuilder: (BuildContext context) =>
                <PopupMenuEntry<PlayerControlSlot>>[
              for (final PlayerControlSlot target in PlayerControlSlot.values)
                if (target != slot)
                  PopupMenuItem<PlayerControlSlot>(
                    value: target,
                    enabled: !((target == PlayerControlSlot.top &&
                            topFull &&
                            slot != PlayerControlSlot.top) ||
                        (target == PlayerControlSlot.hidden && control.pinned)),
                    child: Text(
                      switch (target) {
                        PlayerControlSlot.top
                            when topFull && slot != PlayerControlSlot.top =>
                          'Top bar (full)',
                        PlayerControlSlot.hidden when control.pinned =>
                          'Always reachable',
                        _ => target.label,
                      },
                      style: AppText.caption.copyWith(
                        color: (target == PlayerControlSlot.top &&
                                    topFull &&
                                    slot != PlayerControlSlot.top) ||
                                (target == PlayerControlSlot.hidden &&
                                    control.pinned)
                            ? palette.textTertiary
                            : palette.textSecondary,
                      ),
                    ),
                  ),
            ],
            child: Container(
              padding: const EdgeInsets.fromLTRB(9, 5, 5, 5),
              decoration: BoxDecoration(
                color: palette.surface2,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: palette.divider),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    'Move',
                    style: AppText.caption.copyWith(
                      color: palette.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Icon(
                    Icons.expand_more_rounded,
                    size: 16,
                    color: palette.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayerPreview extends StatelessWidget {
  const _PlayerPreview({required this.config});

  final PlayerControlsConfig config;

  @override
  Widget build(BuildContext context) {
    Widget icons(List<String> ids) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final String id in ids)
            if (playerControlById(id) case final PlayerControl control)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Icon(control.icon, size: 16, color: Colors.white),
              ),
        ],
      );
    }

    Widget group(List<String> ids) {
      if (ids.isEmpty) return const SizedBox.shrink();
      return DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(19),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
          child: icons(ids),
        ),
      );
    }

    return ClipRRect(
      key: const ValueKey<String>('player-controls-preview'),
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: SizedBox(
        height: 132,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                Color(0xFF2B3350),
                Color(0xFF4A3450),
                Color(0xFF233042),
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Icon(
                      Icons.arrow_back_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'Episode 1',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    icons(config.top),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.lock_open_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ],
                ),
                const Spacer(),
                Row(
                  children: <Widget>[
                    const Text(
                      '0:00',
                      style: TextStyle(color: Colors.white70, fontSize: 10),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Container(
                        height: 3,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        '+90s',
                        style: TextStyle(color: Colors.white, fontSize: 10),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    group(config.left),
                    const Spacer(),
                    group(config.right),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LockedBadge extends StatelessWidget {
  const _LockedBadge();

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x2,
        vertical: AppSpacing.x1,
      ),
      decoration: BoxDecoration(
        color: palette.surface2,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: palette.divider),
      ),
      child: Text(
        'Always on',
        style: AppText.caption.copyWith(color: palette.textSecondary),
      ),
    );
  }
}
