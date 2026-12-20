import 'package:flutter_test/flutter_test.dart';
import 'package:movexa/config/app_config.dart';

void main() {
  group('AppConfig', () {
    test('all Phase 0 service credentials are placeholders', () {
      expect(AppConfig.supabaseUrl, AppConfig.placeholder);
      expect(AppConfig.supabaseAnonKey, AppConfig.placeholder);
      expect(AppConfig.discordClientId, AppConfig.placeholder);
      expect(AppConfig.anilistClientId, AppConfig.placeholder);
      expect(AppConfig.anilistRedirectUrl, AppConfig.placeholder);

      expect(AppConfig.isSupabaseConfigured, isFalse);
      expect(AppConfig.isDiscordConfigured, isFalse);
      expect(AppConfig.isAniListConfigured, isFalse);
    });

    test('placeholder detection trims whitespace and ignores case', () {
      expect(AppConfig.isPlaceholder(' REPLACE_ME '), isTrue);
      expect(AppConfig.isPlaceholder('replace_me'), isTrue);
      expect(AppConfig.isPlaceholder(''), isTrue);
      expect(AppConfig.isPlaceholder('a-real-value'), isFalse);
    });

    test('required keys are listed without values', () {
      expect(
        ServiceKind.supabase.requiredKeys,
        containsAll(<String>['SUPABASE_URL', 'SUPABASE_ANON_KEY']),
      );
      expect(
        ServiceKind.discord.requiredKeys,
        containsAll(<String>['DISCORD_CLIENT_ID']),
      );
      expect(
        ServiceKind.anilist.requiredKeys,
        containsAll(<String>['ANILIST_CLIENT_ID', 'ANILIST_REDIRECT_URL']),
      );
    });
  });
}
