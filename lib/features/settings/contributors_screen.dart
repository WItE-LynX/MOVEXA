import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';

class ContributorsScreen extends StatelessWidget {
  const ContributorsScreen({super.key});

  void _openLicence(BuildContext context, String title, String asset) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _LicenceTextScreen(title: title, asset: asset),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return AppPageScaffold(
      title: 'Contributors',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageInset,
          AppSpacing.x4,
          AppSpacing.pageInset,
          AppSpacing.x8,
        ),
        children: <Widget>[
          const InfoBanner(
            message: 'These credits are bundled with the app. No remote '
                'contributor request is made.',
          ),
          const SettingsSectionLabel('Built with'),
          SettingsCard(
            children: <Widget>[
              const SettingsTile(
                icon: Icons.flutter_dash_rounded,
                title: 'Flutter & Dart',
                subtitle: 'Application framework and runtime',
              ),
            ],
          ),
          const SettingsSectionLabel('Assets'),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                icon: Icons.emoji_objects_outlined,
                title: 'Lucide icons',
                subtitle: 'ISC licence · six navigation icons',
                onTap: () => _openLicence(
                  context,
                  'Lucide licence',
                  'assets/licenses/LUCIDE_LICENSE.txt',
                ),
              ),
              SettingsTile(
                icon: Icons.font_download_outlined,
                title: 'Inter, Nunito & Noto Sans',
                subtitle: 'SIL Open Font License · bundled font files',
                onTap: () => _openLicence(
                  context,
                  'Bundled font notice',
                  'assets/licenses/FONT_NOTICE.txt',
                ),
              ),
              SettingsTile(
                icon: Icons.movie_filter_outlined,
                title: 'MOVEXA icon set',
                subtitle: 'Original Default, Classic and Crescent artwork',
              ),
              SettingsTile(
                icon: Icons.business_outlined,
                title: 'Provider marks',
                subtitle: 'AniList, MyAnimeList, Simkl and TMDB belong to '
                    'their owners',
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.x2,
              0,
              AppSpacing.x2,
              0,
            ),
            child: Text(
              'This product uses the TMDb API but is not endorsed or '
              'certified by TMDb.',
              key: const ValueKey<String>('contributors-tmdb-notice'),
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
          ),
          const SettingsSectionLabel('Licences'),
          SettingsCard(
            children: <Widget>[
              SettingsTile(
                icon: Icons.description_outlined,
                title: 'GNU GPL-3.0',
                subtitle: 'MOVEXA is free software under GPL-3.0',
                onTap: () => _openLicence(
                  context,
                  'GNU General Public License 3.0',
                  'assets/licenses/LICENSE-GPL-3.0.txt',
                ),
              ),
              SettingsTile(
                icon: Icons.description_outlined,
                title: 'Mozilla Public License 2.0',
                subtitle: 'Bundled licence text',
                onTap: () => _openLicence(
                  context,
                  'Mozilla Public License 2.0',
                  'assets/licenses/LICENSE-MPL-2.0.txt',
                ),
              ),
              SettingsTile(
                icon: Icons.description_outlined,
                title: 'Apache License 2.0',
                subtitle: 'Bundled licence text',
                onTap: () => _openLicence(
                  context,
                  'Apache License 2.0',
                  'assets/licenses/LICENSE-Apache-2.0.txt',
                ),
              ),
              SettingsTile(
                icon: Icons.article_outlined,
                title: 'Third-party notices',
                subtitle: 'CloudStream, Zangetsu, Mihon/Aniyomi and assets',
                onTap: () => _openLicence(
                  context,
                  'Third-party notices',
                  'assets/licenses/THIRD_PARTY_NOTICES.txt',
                ),
              ),
              SettingsTile(
                icon: Icons.article_outlined,
                title: 'Open-source packages',
                subtitle: 'Licences registered by Flutter packages',
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'MOVEXA',
                  applicationVersion: '0.1.0 (1)',
                ),
              ),
            ],
          ),
          Text(
            'No contributor name, avatar or URL is fetched at runtime.',
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _LicenceTextScreen extends StatelessWidget {
  const _LicenceTextScreen({required this.title, required this.asset});

  final String title;
  final String asset;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return AppPageScaffold(
      title: title,
      body: FutureBuilder<String>(
        future: DefaultAssetBundle.of(context).loadString(asset),
        builder: (BuildContext context, AsyncSnapshot<String> snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.pageInset),
                child: Text(
                  'The bundled licence text could not be read.',
                  textAlign: TextAlign.center,
                  style: AppText.body,
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageInset,
              AppSpacing.x4,
              AppSpacing.pageInset,
              AppSpacing.x8,
            ),
            children: <Widget>[
              SelectableText(
                snapshot.data ?? '',
                style: AppText.caption.copyWith(
                  color: palette.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
