import 'package:flutter/material.dart';

import '../../core/content/content_type.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/poster_card.dart';
import '../../core/ui/settings_widgets.dart';
import '../catalogue/data/mock_catalogue.dart';

class PosterCardsScreen extends StatelessWidget {
  const PosterCardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    return SettingsPage(
      title: 'Poster cards',
      onReset: settings.resetPosterCards,
      resetMessage:
          'Poster cards return to the 2:3 poster with title and rating on and '
          'standard corners.',
      children: <Widget>[
        const InfoBanner(
          message: 'Choose how titles are drawn in Home and library rows. '
              'Phase 1 artwork is a token gradient, never a network image.',
        ),
        const SettingsSectionLabel('Card style'),
        SettingsCard(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(AppSpacing.x4),
              child: SettingsSegmented<PosterStyle>(
                options: const <SettingsSegmentedOption<PosterStyle>>[
                  SettingsSegmentedOption<PosterStyle>(
                    PosterStyle.poster,
                    'Poster',
                  ),
                  SettingsSegmentedOption<PosterStyle>(
                    PosterStyle.compact,
                    'Compact',
                  ),
                  SettingsSegmentedOption<PosterStyle>(
                    PosterStyle.wide,
                    'Wide',
                  ),
                ],
                value: settings.posterStyle,
                onChanged: settings.setPosterStyle,
              ),
            ),
          ],
        ),
        const SettingsSectionLabel('Labels'),
        SettingsCard(
          children: <Widget>[
            SettingsSwitchTile(
              icon: Icons.title_rounded,
              title: 'Show title',
              subtitle: 'Draw the title under each card',
              value: settings.showPosterTitle,
              onChanged: settings.setShowPosterTitle,
            ),
            SettingsSwitchTile(
              icon: Icons.star_outline_rounded,
              title: 'Show rating',
              subtitle: 'Draw the rating badge on each card',
              value: settings.showPosterRating,
              onChanged: settings.setShowPosterRating,
            ),
          ],
        ),
        const SettingsSectionLabel('Preview'),
        Container(
          padding: const EdgeInsets.all(AppSpacing.x5),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: palette.divider),
          ),
          child: Column(
            children: <Widget>[
              Center(
                child: PosterCard(
                  title: 'Astra Vale',
                  artIndex: 0,
                  mediaTitle: MockCatalogue.byType[ContentType.anime]!.first,
                  contentType: ContentType.anime,
                  rating: 8.7,
                  progress: 0.62,
                  style: settings.posterStyle,
                  showTitle: settings.showPosterTitle,
                  showRating: settings.showPosterRating,
                  saved: true,
                ),
              ),
              const SizedBox(height: AppSpacing.x4),
              Text(
                '${_labelFor(settings.posterStyle)} · '
                '${settings.showPosterTitle ? 'title on' : 'title off'} · '
                '${settings.showPosterRating ? 'rating on' : 'rating off'}',
                textAlign: TextAlign.center,
                style: AppText.caption.copyWith(color: palette.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _labelFor(PosterStyle style) {
    switch (style) {
      case PosterStyle.poster:
        return 'Poster · 2:3';
      case PosterStyle.compact:
        return 'Compact · 2:3';
      case PosterStyle.wide:
        return 'Wide · 16:9';
    }
  }
}
