import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';

enum PlayerAspect { fit, fill, stretch, ratio169, ratio43 }

enum SubtitleOutline { none, shadow, outline }

enum SubtitleBackground { off, translucent, solid }

enum SubtitlePosition { bottom, lower, top }

/// Reads the CR-43 player preferences. The local player and the settings page
/// use the same parsers, so a value shown in Settings is the value playback
/// receives.
class PlayerSettings {
  const PlayerSettings._();

  static String orientation(AppSettingsController settings) =>
      settings.getPref<String>('player.orientation', 'Auto');

  static bool lockControls(AppSettingsController settings) =>
      settings.getPref<bool>('player.lock', false);

  static bool gestures(AppSettingsController settings) =>
      settings.getPref<bool>('player.gestures', true);

  static int seekSeconds(AppSettingsController settings) {
    final String raw = settings.getPref<String>('player.seekStep', '10 s');
    return int.tryParse(raw.split(' ').first) ?? 10;
  }

  static double defaultSpeed(AppSettingsController settings) =>
      parseSpeed(settings.getPref<String>('player.defaultSpeed', '1×'));

  static double parseSpeed(String raw) {
    final String normalized =
        raw.replaceAll('×', '').replaceAll('x', '').trim();
    final double? value = double.tryParse(normalized);
    if (value == null) return 1;
    return value.clamp(0.25, 3).toDouble();
  }

  static String speedLabel(double value) {
    final String number = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');
    return '$number×';
  }

  static List<double> speedOptions(AppSettingsController settings) {
    final bool extended =
        settings.getPref<String>('player.speedList', 'Standard') == 'Extended';
    if (extended) {
      return <double>[0.25, 0.5, 0.75, 1, 1.25, 1.5, 1.75, 2, 2.5, 3];
    }
    return <double>[0.5, 0.75, 1, 1.25, 1.5, 2];
  }

  static bool resumePrompt(AppSettingsController settings) =>
      settings.getPref<bool>('player.resumePrompt', true);

  static bool showSubtitlesControl(AppSettingsController settings) =>
      settings.showSubtitlesControl;

  static double subtitleSize(AppSettingsController settings) {
    switch (settings.getPref<String>('player.subtitleSize', 'Medium')) {
      case 'Small':
        return 14;
      case 'Large':
        return 24;
      default:
        return 18;
    }
  }

  static Color subtitleColour(AppSettingsController settings) {
    switch (settings.getPref<String>('player.subtitleColour', 'White')) {
      case 'Yellow':
        return const Color(0xFFFFF176);
      case 'Cyan':
        return const Color(0xFF7CF7FF);
      default:
        return Colors.white;
    }
  }

  static SubtitleOutline subtitleOutline(AppSettingsController settings) {
    switch (settings.getPref<String>('player.subtitleOutline', 'Outline')) {
      case 'None':
        return SubtitleOutline.none;
      case 'Shadow':
        return SubtitleOutline.shadow;
      default:
        return SubtitleOutline.outline;
    }
  }

  static SubtitleBackground subtitleBackground(
    AppSettingsController settings,
  ) {
    switch (settings.getPref<String>('player.subtitleBackground', 'Translucent')) {
      case 'Off':
        return SubtitleBackground.off;
      case 'Solid':
        return SubtitleBackground.solid;
      default:
        return SubtitleBackground.translucent;
    }
  }

  static SubtitlePosition subtitlePosition(AppSettingsController settings) {
    switch (settings.getPref<String>('player.subtitlePosition', 'Bottom')) {
      case 'Top':
        return SubtitlePosition.top;
      case 'Lower':
        return SubtitlePosition.lower;
      default:
        return SubtitlePosition.bottom;
    }
  }

  static double subtitleDelay(AppSettingsController settings) =>
      settings.getPref<double>('player.subtitleDelay', 0);

  static PlayerAspect aspect(AppSettingsController settings) {
    switch (settings.getPref<String>('player.aspect', 'Fit')) {
      case 'Fill':
        return PlayerAspect.fill;
      case 'Stretch':
        return PlayerAspect.stretch;
      case '16:9':
        return PlayerAspect.ratio169;
      case '4:3':
        return PlayerAspect.ratio43;
      default:
        return PlayerAspect.fit;
    }
  }

  /// Null means the controls never auto-hide.
  static Duration? controlsHide(AppSettingsController settings) {
    final String raw =
        settings.getPref<String>('player.controlsHide', '5 s');
    if (raw == 'Never') return null;
    final int seconds = int.tryParse(raw.split(' ').first) ?? 5;
    return Duration(seconds: seconds);
  }

  static bool showClock(AppSettingsController settings) =>
      settings.getPref<bool>('player.showClock', true);

  static bool showBattery(AppSettingsController settings) =>
      settings.getPref<bool>('player.showBattery', true);

  static bool showRemaining(AppSettingsController settings) =>
      settings.getPref<bool>('player.showRemaining', true);

  static bool keepScreenOn(AppSettingsController settings) =>
      settings.getPref<bool>('player.keepScreenOn', true);

  static double brightnessSensitivity(AppSettingsController settings) =>
      settings.getPref<double>('player.brightnessSensitivity', 0.5);

  static double volumeSensitivity(AppSettingsController settings) =>
      settings.getPref<double>('player.volumeSensitivity', 0.5);
}
