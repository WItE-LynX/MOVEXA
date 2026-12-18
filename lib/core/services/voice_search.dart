import 'package:flutter/services.dart';

/// Why a voice search attempt produced no text.
enum VoiceSearchError {
  unavailable,
  permissionDenied,
  noSpeech,
  noMatch,
  network,
  busy,
  audio,
  cancelled,
  failed,
}

/// Outcome of one microphone tap.
class VoiceSearchResult {
  const VoiceSearchResult.heard(this.text) : error = null;

  const VoiceSearchResult.failed(this.error) : text = null;

  final String? text;
  final VoiceSearchError? error;

  bool get hasText => text != null && text!.trim().isNotEmpty;
}

/// Thin bridge to Android's on-device SpeechRecognizer.
///
/// Every call is best-effort: platforms without the bridge (widget tests,
/// desktop) report [VoiceSearchError.unavailable] instead of throwing.
class VoiceSearch {
  const VoiceSearch._();

  static const MethodChannel _channel =
      MethodChannel('com.lynxd.movexa/speech');

  static Future<bool> isAvailable() async {
    try {
      return await _channel.invokeMethod<bool>('isAvailable') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Opens the microphone and resolves with the first recognised phrase.
  static Future<VoiceSearchResult> listen() async {
    try {
      final String? text = await _channel.invokeMethod<String>('listen');
      final String trimmed = text?.trim() ?? '';
      if (trimmed.isEmpty) {
        return const VoiceSearchResult.failed(VoiceSearchError.noMatch);
      }
      return VoiceSearchResult.heard(trimmed);
    } on PlatformException catch (error) {
      return VoiceSearchResult.failed(_mapError(error.code));
    } on MissingPluginException {
      return const VoiceSearchResult.failed(VoiceSearchError.unavailable);
    }
  }

  static Future<void> cancel() async {
    try {
      await _channel.invokeMethod<void>('cancel');
    } on PlatformException {
      // Nothing was listening.
    } on MissingPluginException {
      // No native bridge on this platform.
    }
  }

  static VoiceSearchError _mapError(String code) {
    return switch (code) {
      'unavailable' => VoiceSearchError.unavailable,
      'permission_denied' => VoiceSearchError.permissionDenied,
      'no_speech' => VoiceSearchError.noSpeech,
      'no_match' => VoiceSearchError.noMatch,
      'network' => VoiceSearchError.network,
      'busy' => VoiceSearchError.busy,
      'audio' => VoiceSearchError.audio,
      'cancelled' => VoiceSearchError.cancelled,
      _ => VoiceSearchError.failed,
    };
  }
}
