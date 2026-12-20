import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/build_info.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/brand_mark.dart';
import '../../core/ui/disclaimer.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';
import '../../core/update/update_center.dart';
import '../../core/update/update_dialogs.dart';
import 'contributors_screen.dart';
import 'donate_screen.dart';
import 'how_it_works_screen.dart';
import 'signing_info_screen.dart';

const String movexaRepoUrl = 'https://github.com/WItE-LynX/MOVEXA';
const String movexaLeadDeveloperUrl = 'https://github.com/WitE-LynX';

/// About, credits, update checks and legal notices.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Future<void> _launch(String url) async {
    try {
      await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      // Launching the browser is best-effort; the URL stays visible in copy.
    }
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: screen.runtimeType.toString()),
        builder: (_) => screen,
      ),
    );
  }

  void _openLicences(BuildContext context) {
    showLicensePage(
      context: context,
      applicationName: 'MOVEXA',
      applicationVersion: BuildInfo.version,
      applicationLegalese: 'MOVEXA · GPL-3.0',
    );
  }

  void _openCheckUpdates(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const CheckUpdatesDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppSettingsController settings = AppSettingsScope.of(context);
    final bool betaEnabled =
        settings.getPref<bool>(UpdateCenter.betaUpdatesKey, false);
    return AppPageScaffold(
      title: 'About',
      body: ListView(
        key: const ValueKey<String>('about-scroll'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x4,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: <Widget>[
          Center(
            child: Column(
              children: <Widget>[
                const BrandMark(size: 72),
                const SizedBox(height: AppSpacing.x3),
                Text(
                  'MOVEXA',
                  style: AppText.title.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 3.2,
                  ),
                ),
                const SizedBox(height: AppSpacing.x1),
                Text(
                  'v${BuildInfo.version.split(' ').first}',
                  style: AppText.rowSubtitle.copyWith(
                    fontSize: 13,
                    color: palette.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.x6),
          SettingsCard(
            children: <Widget>[
              InkWell(
                key: const ValueKey<String>('about-lead-developer'),
                onTap: () => _launch(movexaLeadDeveloperUrl),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.x5,
                    vertical: AppSpacing.x3,
                  ),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: palette.surface2,
                          border: Border.all(color: palette.divider),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.asset(
                          'assets/branding/lead_developer.png',
                          key: const ValueKey<String>('about-lead-avatar'),
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                          cacheWidth: 132,
                          errorBuilder: (
                            BuildContext context,
                            Object error,
                            StackTrace? stackTrace,
                          ) =>
                              Center(
                            child: Text(
                              'W',
                              style: AppText.rowTitle.copyWith(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.x4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              'WitE-LynX',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.rowTitle.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Lead Developer',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.rowSubtitle.copyWith(
                                fontSize: 13,
                                color: palette.textTertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.x3),
                      Text(
                        '< >',
                        style: AppText.rowSubtitle.copyWith(
                          color: palette.textTertiary,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                key: const ValueKey<String>('about-contributors'),
                icon: Icons.people_outline_rounded,
                title: 'Contributors',
                subtitle: 'The people who help build MOVEXA',
                onTap: () => _open(context, const ContributorsScreen()),
              ),
            ],
          ),
          const SettingsSectionLabel('Social'),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                icon: Icons.language_rounded,
                title: 'Website',
                subtitle: 'Official site and guides',
                trailing: Text(
                  'Soon',
                  style: AppText.caption.copyWith(
                    color: palette.textTertiary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SettingsTile(
                key: const ValueKey<String>('about-github'),
                icon: Icons.code_rounded,
                title: 'GitHub',
                subtitle: 'View the source code',
                onTap: () => _launch(movexaRepoUrl),
              ),
            ],
          ),
          const SettingsSectionLabel('App'),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                key: const ValueKey<String>('about-how-it-works'),
                icon: Icons.menu_book_outlined,
                title: 'How it works',
                subtitle: 'New here? A quick guide',
                onTap: () => _open(context, const HowItWorksScreen()),
              ),
              KeyedSubtree(
                key: const ValueKey<String>('about-check-for-updates'),
                child: SettingsTile(
                  key: const ValueKey<String>('about-check-updates'),
                  icon: Icons.system_update_alt_rounded,
                  title: 'Check for updates',
                  subtitle: 'Get the latest version from GitHub',
                  onTap: () => _openCheckUpdates(context),
                ),
              ),
              SettingsSwitchTile(
                key: const ValueKey<String>('about-beta-updates'),
                icon: Icons.science_outlined,
                title: 'Beta updates',
                subtitle: 'Get pre-release builds early — may be unstable',
                value: betaEnabled,
                onChanged: (bool value) {
                  settings.setPrefBool(UpdateCenter.betaUpdatesKey, value);
                },
              ),
              SettingsTile(
                key: const ValueKey<String>('about-support'),
                icon: Icons.favorite_border_rounded,
                title: 'Support the app',
                subtitle: 'Buy me a coffee',
                onTap: () => _open(context, const DonateScreen()),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x2),
          const MovexaDisclaimer(
            key: ValueKey<String>('about-disclaimer'),
          ),
          const InfoBanner(
            message: 'MOVEXA keeps your library, lists and playback on this '
                'device. With Online metadata on, Movies & Series titles, '
                'artwork and details come from TMDB; Anime, Manga and Novel '
                'keep the local SAMPLE catalogue. No account, analytics or '
                'local library data is sent.',
          ),
          const SettingsSectionLabel('Metadata'),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                key: const ValueKey<String>('about-tmdb'),
                icon: Icons.public_rounded,
                title: 'Metadata provided by TMDB',
                subtitle: 'Movies & Series · api.themoviedb.org',
              ),
              const SettingsTile(
                icon: Icons.image_outlined,
                title: 'Artwork provided by TMDB',
                subtitle: 'image.tmdb.org · posters, backdrops and stills',
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.x5,
                  AppSpacing.x1,
                  AppSpacing.x5,
                  AppSpacing.x3,
                ),
                child: Text(
                  'This product uses the TMDb API but is not endorsed or '
                  'certified by TMDb.',
                  key: const ValueKey<String>('about-tmdb-notice'),
                  style: AppText.caption.copyWith(
                    color: palette.textTertiary,
                  ),
                ),
              ),
              SettingsTile(
                key: const ValueKey<String>('about-licences'),
                icon: Icons.description_outlined,
                title: 'Open-source licences',
                subtitle: 'GPL-3.0, third-party notices and bundled fonts',
                onTap: () => _openLicences(context),
              ),
              SettingsTile(
                key: const ValueKey<String>('about-source-code'),
                icon: Icons.code_rounded,
                title: 'Source code',
                subtitle: 'GPL-3.0 · github.com/WItE-LynX/MOVEXA',
                onTap: () => _launch(movexaRepoUrl),
              ),
            ],
          ),
          const SettingsSectionLabel('Build'),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                icon: Icons.tag_rounded,
                title: 'Version',
                subtitle: BuildInfo.version,
              ),
              SettingsTile(
                icon: Icons.schedule_rounded,
                title: 'Build stamp',
                subtitle: BuildInfo.stamp,
              ),
              const SettingsTile(
                icon: Icons.phone_android_rounded,
                title: 'Platform',
                subtitle: 'Flutter · Android',
              ),
              const SettingsTile(
                icon: Icons.storage_rounded,
                title: 'Data',
                subtitle: 'TMDB metadata with a local SAMPLE fallback, plus '
                    'local preferences',
              ),
              SettingsTile(
                key: const ValueKey<String>('about-release-signing'),
                icon: Icons.lock_outline_rounded,
                title: 'Release signing',
                subtitle: 'Read-only signing information',
                onTap: () => _open(context, const SigningInfoScreen()),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x3),
          Center(
            child: Text(
              '© 2026 MOVEXA',
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
          ),
        ],
      ),
    );
  }
}
