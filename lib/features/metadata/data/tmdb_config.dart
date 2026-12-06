import 'dart:io';

/// Batch A6 CR-73: one place for every TMDB limit, locale and image size.
///
/// The read token is supplied only through
/// `--dart-define-from-file=env/dev.json` as `TMDB_READ_TOKEN`. It is never
/// printed, logged or persisted. An empty/env placeholder token means TMDB is
/// unconfigured and the existing SAMPLE catalogue stays in charge.
class TmdbConfig {
  const TmdbConfig({
    required this.readToken,
    this.language = 'en-US',
    this.region = 'IN',
    this.rateLimitPerSecond = 20,
    this.maxRetries = 2,
  });

  factory TmdbConfig.fromEnvironment({
    String contentLanguage = 'English',
    String? deviceLocale,
    String? region,
  }) {
    return TmdbConfig(
      readToken: const String.fromEnvironment('TMDB_READ_TOKEN'),
      language: languageForContentLanguage(contentLanguage),
      region: region ?? regionFromLocale(deviceLocale ?? Platform.localeName),
    );
  }

  final String readToken;
  final String language;
  final String region;

  /// CR-73: default 20 requests/second, configurable here only.
  final int rateLimitPerSecond;
  final int maxRetries;

  static const Duration listTtl = Duration(hours: 12);
  static const Duration detailsTtl = Duration(hours: 24);
  static const Duration collectionTtl = Duration(hours: 24);
  static const Duration maxCacheAge = Duration(days: 30);

  bool get isConfigured {
    final String token = readToken.trim();
    return token.isNotEmpty && token.toUpperCase() != 'REPLACE_ME';
  }

  /// Token length only, for diagnostics. The value is never returned.
  String get redactedToken => '<redacted:${readToken.trim().length}>';

  TmdbConfig copyWith({
    String? readToken,
    String? language,
    String? region,
    int? rateLimitPerSecond,
    int? maxRetries,
  }) {
    return TmdbConfig(
      readToken: readToken ?? this.readToken,
      language: language ?? this.language,
      region: region ?? this.region,
      rateLimitPerSecond: rateLimitPerSecond ?? this.rateLimitPerSecond,
      maxRetries: maxRetries ?? this.maxRetries,
    );
  }

  /// CR-73/D-TOK-82: central content-language mapping. Unknown values fall
  /// back to `en-US`; the caller logs the chosen value once.
  static String languageForContentLanguage(String language) {
    final String value = language.trim().toLowerCase();
    switch (value) {
      case 'english':
      case 'en':
        return 'en-US';
      case 'hindi':
      case 'hi':
        return 'hi-IN';
      case 'japanese':
      case 'ja':
        return 'ja-JP';
      case 'korean':
      case 'ko':
        return 'ko-KR';
      case 'chinese':
      case 'zh':
        return 'zh-CN';
      case 'spanish':
      case 'es':
        return 'es-ES';
      case 'french':
      case 'fr':
        return 'fr-FR';
      case 'german':
      case 'de':
        return 'de-DE';
      case 'portuguese':
      case 'pt':
        return 'pt-BR';
      case 'tamil':
      case 'ta':
        return 'ta-IN';
      case 'telugu':
      case 'te':
        return 'te-IN';
      case 'thai':
      case 'th':
        return 'th-TH';
      case 'indonesian':
      case 'id':
        return 'id-ID';
      case 'turkish':
      case 'tr':
        return 'tr-TR';
      case 'arabic':
      case 'ar':
        return 'ar-SA';
      case 'russian':
      case 'ru':
        return 'ru-RU';
      case 'italian':
      case 'it':
        return 'it-IT';
      default:
        return 'en-US';
    }
  }

  /// CR-73: pick a TMDB image width instead of downloading the original for
  /// every card. Heroes are the only consumer of `original`.
  static String imageSizeForWidth(double logicalWidth) {
    if (logicalWidth <= 200) return 'w185';
    if (logicalWidth <= 360) return 'w342';
    if (logicalWidth <= 520) return 'w500';
    return 'w780';
  }

  /// Spec 14: region comes from the device locale, with `IN` as the fallback.
  /// `en-IN` → `IN`, `en_US` → `US`; a missing or malformed region is `IN`.
  static String regionFromLocale(String locale) {
    final List<String> parts = locale.replaceAll('-', '_').split('_');
    if (parts.length >= 2) {
      final String region = parts[1].trim().toUpperCase();
      if (RegExp(r'^[A-Z]{2}$').hasMatch(region)) return region;
    }
    return 'IN';
  }
}
