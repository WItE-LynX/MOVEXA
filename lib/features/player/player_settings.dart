import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';

enum PlayerAspect { fit, fill, stretch, ratio169, ratio43 }

/// Real-time Anime4K shader presets applied by libmpv's `glsl-shaders`.
enum PlayerAiUpscale { off, fast, quality }

/// A lightweight colour grade applied around the video surface.
enum PlayerRenderProfile { standard, vivid, warm, cool, mono }

/// MX Player-style video decoder backend for libmpv.
///
/// `Auto` and `HW` both use MediaCodec with a copy; `HW+` hands the decoder's
/// surface straight to mpv (fastest, but Anime4K cannot read those frames);
/// `SW` decodes on the CPU for devices whose hardware decoder stalls.
enum PlayerDecoder { auto, hwPlus, hw, sw }

enum SubtitleOutline { none, shadow, outline }

enum SubtitleBackground { off, translucent, solid }

enum SubtitlePosition { bottom, lower, top }

/// Reads the CR-43 player preferences. The local player and the settings page
/// use the same parsers, so a value shown in Settings is the value playback
/// receives.
class PlayerSettings {
  const PlayerSettings._();

  static String orientation(AppSettingsController settings) =>
      settings.getPref<String>('player.orientation', 'Landscape');

  /// The lock button rides with the auto-hiding controls and is enabled by
  /// default; users can still turn it off from Player settings.
  static bool lockControls(AppSettingsController settings) =>
      settings.getPref<bool>('player.lock', true);

  static bool gestures(AppSettingsController settings) =>
      settings.getPref<bool>('player.gestures', true);

  /// Swipe left/right to seek ("Swipe to seek").
  static bool swipeSeek(AppSettingsController settings) =>
      settings.getPref<bool>('player.swipeSeek', true);

  /// Hold the picture for 2× speed ("Hold for 2× speed").
  static bool holdSpeed(AppSettingsController settings) =>
      settings.getPref<bool>('player.hold2x', true);

  /// Auto-resolve preference: quality and audio of the first source the player
  /// should try when the caller does not hand it an explicit link.
  static String defaultQuality(AppSettingsController settings) =>
      settings.getPref<String>('player.quality', 'Auto');

  static String defaultAudio(AppSettingsController settings) =>
      settings.getPref<String>('player.audioLanguage', 'Auto');

  /// Autoplay the next episode when the extension screen supplied one.
  static bool autoplayNext(AppSettingsController settings) =>
      settings.getPref<bool>('player.autoplayNext', true);

  /// Show the Up Next card with a countdown before autoplay.
  static bool nextEpisodePopup(AppSettingsController settings) =>
      settings.getPref<bool>('player.nextEpisodePopup', true);

  /// Seconds on the Up Next card (3–30, default 6).
  static int nextEpisodeCountdown(AppSettingsController settings) => settings
      .getPref<double>('player.nextEpisodeCountdown', 6)
      .clamp(3, 30)
      .round();

  /// Draw the 10-second skip buttons around Play.
  static bool seekButtons(AppSettingsController settings) =>
      settings.getPref<bool>('player.seekButtons', true);

  /// Which lines the technical info overlay shows.
  static bool infoField(AppSettingsController settings, String field) =>
      settings.getPref<bool>('player.info.$field', true);

  /// Ask before leaving playback (press back twice).
  static bool closeConfirmation(AppSettingsController settings) =>
      settings.getPref<bool>('player.closeConfirmation', true);

  /// MegaSkip jump in seconds (5–180, default 90).
  static int megaSkipSeconds(AppSettingsController settings) =>
      settings.getPref<double>('player.megaSkip', 90).clamp(5, 180).round();

  /// Resolution on the Quality button (1080p / 4K). This replaces the old
  /// floating chip on the picture.
  static bool showQualityLabel(AppSettingsController settings) =>
      settings.getPref<bool>('player.showQualityLabel', true);

  /// Real-time Anime4K preset. Off keeps the untouched texture; Fast is the
  /// 1080p→4K CNN-M chain; High quality is the heavier VL restore chain.
  static PlayerAiUpscale aiUpscale(AppSettingsController settings) {
    switch (settings.getPref<String>('player.aiUpscale', 'Off')) {
      case 'Fast':
        return PlayerAiUpscale.fast;
      case 'High quality':
        return PlayerAiUpscale.quality;
      default:
        return PlayerAiUpscale.off;
    }
  }

  static String aiUpscaleLabel(PlayerAiUpscale value) => switch (value) {
        PlayerAiUpscale.off => 'Off',
        PlayerAiUpscale.fast => 'Fast',
        PlayerAiUpscale.quality => 'High quality',
      };

  static String aiUpscaleStored(PlayerAiUpscale value) => aiUpscaleLabel(value);

  /// Technical overlay: source, format, audio, speed.
  static bool infoOverlay(AppSettingsController settings) =>
      settings.getPref<bool>('player.infoOverlay', false);

  static PlayerRenderProfile renderProfile(AppSettingsController settings) {
    switch (settings.getPref<String>('player.renderProfile', 'Standard')) {
      case 'Vivid':
        return PlayerRenderProfile.vivid;
      case 'Warm':
        return PlayerRenderProfile.warm;
      case 'Cool':
        return PlayerRenderProfile.cool;
      case 'Mono':
        return PlayerRenderProfile.mono;
      default:
        return PlayerRenderProfile.standard;
    }
  }

  static String renderProfileLabel(PlayerRenderProfile value) =>
      switch (value) {
        PlayerRenderProfile.standard => 'Standard',
        PlayerRenderProfile.vivid => 'Vivid',
        PlayerRenderProfile.warm => 'Warm',
        PlayerRenderProfile.cool => 'Cool',
        PlayerRenderProfile.mono => 'Mono',
      };

  /// Which decoder backend playback should use. The stored value is the label
  /// shown in the decoder sheet so a pref written by an older build still
  /// parses.
  static PlayerDecoder decoder(AppSettingsController settings) {
    switch (settings.getPref<String>('player.decoder', 'Auto')) {
      case 'HW+':
        return PlayerDecoder.hwPlus;
      case 'HW':
        return PlayerDecoder.hw;
      case 'SW':
        return PlayerDecoder.sw;
      default:
        return PlayerDecoder.auto;
    }
  }

  static String decoderLabel(PlayerDecoder value) => switch (value) {
        PlayerDecoder.auto => 'Auto',
        PlayerDecoder.hwPlus => 'HW+',
        PlayerDecoder.hw => 'HW',
        PlayerDecoder.sw => 'SW',
      };

  static String decoderDescription(PlayerDecoder value) => switch (value) {
        PlayerDecoder.auto =>
          'Recommended · MediaCodec with copy, automatic fallback',
        PlayerDecoder.hwPlus =>
          'Direct MediaCodec · MX Player HW+ · may disable Anime4K',
        PlayerDecoder.hw => 'MediaCodec copy · needed by Anime4K shaders',
        PlayerDecoder.sw => 'CPU decode · most compatible, highest battery',
      };

  /// The matching libmpv `hwdec` value.
  static String decoderMpv(PlayerDecoder value) => switch (value) {
        PlayerDecoder.auto => 'auto-copy',
        PlayerDecoder.hwPlus => 'mediacodec',
        PlayerDecoder.hw => 'mediacodec-copy',
        PlayerDecoder.sw => 'no',
      };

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
    switch (
        settings.getPref<String>('player.subtitleBackground', 'Translucent')) {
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
    final String raw = settings.getPref<String>('player.controlsHide', '5 s');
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
