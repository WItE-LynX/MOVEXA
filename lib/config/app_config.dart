/// Central configuration for every external service MOVEXA uses.
///
/// Phase 0 rule: every value below is a placeholder. Never commit a real
/// secret. When a value is still a placeholder, the matching feature must be
/// disabled gracefully instead of calling the service.
///
/// The uppercase names mirror the environment-variable names in the rebuild
/// brief. The lowerCamelCase names are the Dart-facing aliases.
// ignore_for_file: constant_identifier_names
class AppConfig {
  AppConfig._();

  // ---------------------------------------------------------------------------
  // Service credentials. All values are intentionally placeholders.
  // ---------------------------------------------------------------------------
  static const String SUPABASE_URL = 'REPLACE_ME';
  static const String SUPABASE_ANON_KEY = 'REPLACE_ME';
  static const String DISCORD_CLIENT_ID = 'REPLACE_ME';
  static const String ANILIST_CLIENT_ID = 'REPLACE_ME';
  static const String ANILIST_REDIRECT_URL = 'REPLACE_ME';

  static const String supabaseUrl = SUPABASE_URL;
  static const String supabaseAnonKey = SUPABASE_ANON_KEY;
  static const String discordClientId = DISCORD_CLIENT_ID;
  static const String anilistClientId = ANILIST_CLIENT_ID;
  static const String anilistRedirectUrl = ANILIST_REDIRECT_URL;

  /// The only placeholder value accepted by this scaffold.
  static const String placeholder = 'REPLACE_ME';

  /// True when [value] is empty or still the Phase 0 placeholder.
  static bool isPlaceholder(String value) {
    final normalized = value.trim().toLowerCase();
    return normalized.isEmpty || normalized == 'replace_me';
  }

  static bool get isSupabaseConfigured =>
      !isPlaceholder(supabaseUrl) && !isPlaceholder(supabaseAnonKey);

  static bool get isDiscordConfigured => !isPlaceholder(discordClientId);

  static bool get isAniListConfigured =>
      !isPlaceholder(anilistClientId) &&
      !isPlaceholder(anilistRedirectUrl);

  /// Single entry point used by screens and features before touching a service.
  static bool isConfigured(ServiceKind service) {
    switch (service) {
      case ServiceKind.supabase:
        return isSupabaseConfigured;
      case ServiceKind.discord:
        return isDiscordConfigured;
      case ServiceKind.anilist:
        return isAniListConfigured;
    }
  }
}

/// Services that have a central Phase 0 configuration entry.
enum ServiceKind { supabase, discord, anilist }

extension ServiceKindInfo on ServiceKind {
  String get displayName {
    switch (this) {
      case ServiceKind.supabase:
        return 'Supabase';
      case ServiceKind.discord:
        return 'Discord';
      case ServiceKind.anilist:
        return 'AniList';
    }
  }

  String get purpose {
    switch (this) {
      case ServiceKind.supabase:
        return 'Accounts, cloud sync, backups, profile locks and TV pairing';
      case ServiceKind.discord:
        return 'Discord Rich Presence';
      case ServiceKind.anilist:
        return 'AniList tracker, OAuth login and tracker-powered rows';
    }
  }

  /// Config key names only. Never values.
  List<String> get requiredKeys {
    switch (this) {
      case ServiceKind.supabase:
        return const <String>['SUPABASE_URL', 'SUPABASE_ANON_KEY'];
      case ServiceKind.discord:
        return const <String>['DISCORD_CLIENT_ID'];
      case ServiceKind.anilist:
        return const <String>['ANILIST_CLIENT_ID', 'ANILIST_REDIRECT_URL'];
    }
  }

  String get configFileName => 'lib/config/app_config.dart';
}
