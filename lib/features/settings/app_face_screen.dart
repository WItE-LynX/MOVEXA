import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/press_scale.dart';
import '../../core/ui/settings_widgets.dart';
import '../startup/launch_mark.dart';

/// CR-37 app icon and launch-animation settings.
///
/// Each supplied design has its own animation. The preview plays the real
/// [LaunchMark] at launch size on black, with Replay. The chosen design is
/// persisted and used by S01; the Android activity alias is switched when the
/// app next goes to the background so the preview is not interrupted.
class AppFaceScreen extends StatefulWidget {
  const AppFaceScreen({super.key});

  @override
  State<AppFaceScreen> createState() => _AppFaceScreenState();
}

class _AppFaceScreenState extends State<AppFaceScreen> {
  int _replayToken = 0;

  void _restart() {
    setState(() => _replayToken += 1);
  }

  void _select(AppSettingsController settings, AppFace face) {
    AppHaptics.selection(context);
    if (settings.appFace != face) {
      settings.setAppFace(face);
    }
    _restart();
  }

  void _reset(AppSettingsController settings) {
    settings.resetAppFace();
    _restart();
  }

  void _setMode(AppSettingsController settings, LaunchAnimationMode mode) {
    settings.setLaunchAnimationMode(mode);
    _restart();
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final AppFace design = settings.appFace;
    final bool reduced = settings.reduceMotion ||
        settings.animationStyle == AppAnimationStyle.off;

    return SettingsPage(
      title: 'App icon & launch',
      onReset: () => _reset(settings),
      resetMessage: 'The X design and Full launch animation return.',
      children: <Widget>[
        const InfoBanner(
          message: 'Choose one of the three supplied designs. The launch '
              'animation follows the design on the next cold start; the live '
              'preview below uses the real animation. The Android launcher '
              'icon switches through activity aliases when you leave MOVEXA, '
              'so the preview is never interrupted.',
        ),
        const SettingsSectionLabel('Design'),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (final AppFace face in AppFace.values) ...<Widget>[
              Expanded(
                child: _FaceCard(
                  face: face,
                  selected: design == face,
                  onTap: () => _select(settings, face),
                ),
              ),
              if (face != AppFace.values.last)
                const SizedBox(width: AppSpacing.x3),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.x4),
        const SettingsSectionLabel('Live preview'),
        Container(
          padding: const EdgeInsets.all(AppSpacing.x3),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: palette.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.small),
                child: Container(
                  key: const ValueKey<String>('app-face-preview'),
                  height: 230,
                  width: double.infinity,
                  color: Colors.black,
                  child: Center(
                    child: LaunchPreview(
                      design: design,
                      mode: settings.launchAnimationMode,
                      replayToken: _replayToken,
                      reduceMotion: reduced,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.x2),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '${design.label} · ${settings.launchAnimationMode.label}'
                      '${reduced ? ' · reduce motion' : ''}',
                      style: AppText.caption.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    key: const ValueKey<String>('app-face-replay'),
                    onPressed: _restart,
                    icon: const Icon(Icons.replay_rounded, size: 18),
                    label: const Text('Replay'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.x4),
        const SettingsSectionLabel('Launch animation'),
        SettingsCard(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(AppSpacing.x4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Full, Short or Off', style: AppText.rowTitle),
                  const SizedBox(height: AppSpacing.x1),
                  Text(
                    'Full runs the complete sequence in 2.2–2.8 s; Short keeps '
                    'the same order in 1.2–1.6 s; Off holds the static design. '
                    'Reduce motion always fades the final mark instead.',
                    style: AppText.caption.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x3),
                  SettingsSegmented<LaunchAnimationMode>(
                    key: const ValueKey<String>('app-face-launch-mode'),
                    options: <SettingsSegmentedOption<LaunchAnimationMode>>[
                      for (final LaunchAnimationMode mode
                          in LaunchAnimationMode.values)
                        SettingsSegmentedOption<LaunchAnimationMode>(
                          mode,
                          mode.label,
                        ),
                    ],
                    value: settings.launchAnimationMode,
                    onChanged: (LaunchAnimationMode mode) =>
                        _setMode(settings, mode),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.x3),
        Text(
          'Launcher icon: the Android alias switches when MOVEXA is in the '
          'background. Some launchers refresh the home screen only after the '
          'next swipe or restart.',
          style: AppText.caption.copyWith(color: palette.textTertiary),
        ),
      ],
    );
  }
}

/// Plays the real launch mark once, at launch scale, on black.
class LaunchPreview extends StatefulWidget {
  const LaunchPreview({
    super.key,
    required this.design,
    required this.mode,
    required this.replayToken,
    required this.reduceMotion,
  });

  final AppFace design;
  final LaunchAnimationMode mode;
  final int replayToken;
  final bool reduceMotion;

  @override
  State<LaunchPreview> createState() => _LaunchPreviewState();
}

class _LaunchPreviewState extends State<LaunchPreview>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _durationFor(widget.mode),
    );
    _controller.addStatusListener((AnimationStatus status) {
      if (!mounted) return;
      final bool completed = status == AnimationStatus.completed;
      if (completed != _completed) {
        setState(() => _completed = completed);
      }
    });
    _controller.forward();
  }

  static Duration _durationFor(LaunchAnimationMode mode) {
    switch (mode) {
      case LaunchAnimationMode.full:
        return AppDurations.launchFull;
      case LaunchAnimationMode.short:
        return AppDurations.launchShort;
      case LaunchAnimationMode.off:
        return AppDurations.launchStatic;
    }
  }

  @override
  void didUpdateWidget(covariant LaunchPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.design != widget.design ||
        oldWidget.mode != widget.mode ||
        oldWidget.replayToken != widget.replayToken ||
        oldWidget.reduceMotion != widget.reduceMotion) {
      _completed = false;
      _controller.duration = _durationFor(widget.mode);
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        final bool static =
            widget.reduceMotion || widget.mode == LaunchAnimationMode.off;
        final bool hold = static || _completed;
        return LaunchMark(
          key: const ValueKey<String>('app-face-live-mark'),
          design: widget.design,
          progress: hold ? 1 : _controller.value,
          mode: hold ? LaunchAnimationMode.off : widget.mode,
          size: AppSizes.splashMark,
        );
      },
    );
  }
}

class _FaceCard extends StatelessWidget {
  const _FaceCard({
    required this.face,
    required this.selected,
    required this.onTap,
  });

  final AppFace face;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: '${face.label} app icon and launch animation',
      child: Material(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.card),
          onTap: onTap,
          child: Container(
            key: ValueKey<String>('app-face-${face.name}'),
            padding: const EdgeInsets.all(AppSpacing.x2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(
                color: selected ? palette.accent : palette.divider,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.poster),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Image.asset(face.previewAsset, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: AppSpacing.x2),
                Text(
                  face.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.rowSubtitle,
                ),
                const SizedBox(height: 2),
                Text(
                  selected ? 'Selected' : 'Choose',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(
                    color: selected ? palette.accent : palette.textSecondary,
                    fontSize: AppText.overline.fontSize,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
