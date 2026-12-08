import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../core/services/service_gate.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';
import '../metadata/data/metadata_service.dart';
import 'privacy_centre_screen.dart';
import 'tracker_settings_screen.dart';

/// Settings > Metadata.
///
/// Metadata providers are deliberately separate from repository sources. They
/// only supply titles, artwork and details; they never stream or download
/// anything, and they never run repository extension code.
class MetadataSettingsScreen extends StatelessWidget {
  const MetadataSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final MetadataService metadata = MetadataService.instance;
    final bool tmdbActive = metadata.provider?.supportsMoviesAndSeries ?? false;
    final bool anilistActive = metadata.animeProvider != null;

    return AppPageScaffold(
      key: const ValueKey<String>('metadata-settings-screen'),
      title: 'Metadata',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x3,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: <Widget>[
          Text(
            'Metadata describes titles and artwork. Repositories, sources, '
            'streaming and downloads are managed separately under Sources.',
            style: AppText.body.copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: AppSpacing.x4),
          const SettingsSectionLabel('Movie & TV'),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                key: const ValueKey<String>('metadata-tmdb'),
                icon: Icons.movie_filter_rounded,
                title: 'TMDB',
                subtitle: tmdbActive
                    ? 'Titles, artwork and details from api.themoviedb.org'
                    : 'Not configured · the local SAMPLE catalogue is used',
                trailing: StatusPill(
                  label: tmdbActive ? 'Active' : 'SAMPLE',
                  configured: tmdbActive,
                ),
              ),
              SettingsTile(
                icon: Icons.image_outlined,
                title: 'Artwork',
                subtitle: tmdbActive
                    ? 'Posters, backdrops and stills from image.tmdb.org'
                    : 'Local gradients and initials',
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
                  style: AppText.caption.copyWith(color: palette.textTertiary),
                ),
              ),
            ],
          ),
          const SettingsSectionLabel('Anime, manga & novel'),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                key: const ValueKey<String>('metadata-anilist'),
                icon: Icons.auto_awesome_rounded,
                title: 'AniList',
                subtitle: anilistActive
                    ? 'Anime, manga and novel metadata from anilist.co'
                    : 'Not configured · the local SAMPLE catalogue is used',
                trailing: StatusPill(
                  label: anilistActive ? 'Active' : 'SAMPLE',
                  configured: anilistActive,
                ),
              ),
              SettingsTile(
                key: const ValueKey<String>('metadata-mal'),
                icon: Icons.sync_alt_rounded,
                title: 'MyAnimeList',
                subtitle: AppConfig.isAniListConfigured
                    ? 'Tracker only · list sync belongs in Tracker settings'
                    : 'Not configured · tracker sign-in is disabled',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const TrackerSettingsScreen(),
                  ),
                ),
              ),
            ],
          ),
          const SettingsSectionLabel('Preferences'),
          SettingsCard(
            children: <Widget>[
              SettingsSwitchTile(
                key: const ValueKey<String>('metadata-online-switch'),
                icon: Icons.public_rounded,
                title: 'Online metadata',
                subtitle: settings.onlineMetadata
                    ? 'Titles, artwork and details can come from the providers'
                    : 'Off · the SAMPLE catalogue is used and no provider is '
                        'contacted',
                value: settings.onlineMetadata,
                onChanged: (bool value) => settings.onlineMetadata = value,
              ),
              SettingsTile(
                key: const ValueKey<String>('metadata-language'),
                icon: Icons.translate_rounded,
                title: 'Metadata language',
                subtitle: settings.metadataLanguage,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PrivacyCentreScreen(),
                  ),
                ),
              ),
              SettingsTile(
                key: const ValueKey<String>('metadata-region'),
                icon: Icons.public_rounded,
                title: 'Metadata region',
                subtitle: settings.metadataRegion,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PrivacyCentreScreen(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x3),
          InfoBanner(
            message: settings.onlineMetadata
                ? 'Metadata is separate from repo sources. It never supplies '
                    'playback links and never runs extension code.'
                : 'Online metadata is off. All titles and artwork use the '
                    'local SAMPLE catalogue.',
          ),
        ],
      ),
    );
  }
}
