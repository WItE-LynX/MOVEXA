import 'package:flutter/material.dart';

import '../../core/content/content_type.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/artwork.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/mock_catalogue.dart';
import 'see_all_screen.dart';

/// S10 - Genres (CR-05).
///
/// The active content section selects a distinct original art set. Every tile
/// is a local gradient placeholder; the `colors` override on [Artwork] is the
/// drop-in point for owned genre images later. No third-party image is used.
class GenresScreen extends StatelessWidget {
  const GenresScreen({super.key});

  static const Map<ContentType, List<List<Color>>> _artSets =
      <ContentType, List<List<Color>>>{
    ContentType.anime: <List<Color>>[
      <Color>[Color(0xFF5A2A83), Color(0xFF160A26)],
      <Color>[Color(0xFF1F5C73), Color(0xFF07171D)],
      <Color>[Color(0xFF7A2B5A), Color(0xFF1C0714)],
      <Color>[Color(0xFF3A3F8F), Color(0xFF0A0B24)],
    ],
    ContentType.movieTv: <List<Color>>[
      <Color>[Color(0xFF7A2E2A), Color(0xFF1B0908)],
      <Color>[Color(0xFF6B4A1F), Color(0xFF1A1206)],
      <Color>[Color(0xFF2C4A63), Color(0xFF08131C)],
      <Color>[Color(0xFF4C3550), Color(0xFF120B14)],
    ],
    ContentType.manga: <List<Color>>[
      <Color>[Color(0xFF4A4A52), Color(0xFF0B0B0F)],
      <Color>[Color(0xFF6B2F2F), Color(0xFF160808)],
      <Color>[Color(0xFF3E4F45), Color(0xFF0A120E)],
      <Color>[Color(0xFF5C4A2E), Color(0xFF161006)],
    ],
    ContentType.novel: <List<Color>>[
      <Color>[Color(0xFF2E4A3A), Color(0xFF08130D)],
      <Color>[Color(0xFF5A2F3A), Color(0xFF17080C)],
      <Color>[Color(0xFF3A425C), Color(0xFF0A0D17)],
      <Color>[Color(0xFF6B5326), Color(0xFF171105)],
    ],
  };

  static List<Color> artFor(ContentType type, int index) {
    final List<List<Color>> set =
        _artSets[type] ?? AppColors.posterGradients;
    return set[index % set.length];
  }

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final ContentType type = settings.contentType;
    final List<String> genres = <String>{
      for (final title in MockCatalogue.forType(type)) ...title.genres,
    }.toList()
      ..sort();

    return Scaffold(
      key: const ValueKey<String>('genres-screen'),
      backgroundColor: palette.bg,
      appBar: AppBar(
        title: const Text('Genres'),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.x4),
            child: Center(
              child: MetaPill(
                label: type.label,
                color: palette.accent,
                icon: type.icon,
              ),
            ),
          ),
        ],
      ),
      body: LocalLoader(
        child: genres.isEmpty
            ? const AppEmptyView(
                icon: Icons.sell_outlined,
                title: 'No genres',
                message: 'This section has no local genre metadata yet.',
              )
            : GridView.builder(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageInset,
                  AppSpacing.x2,
                  AppSpacing.pageInset,
                  AppSpacing.x8,
                ),
                itemCount: genres.length,
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: AppSizes.gridSpacing,
                  mainAxisSpacing: AppSizes.gridSpacing,
                  childAspectRatio: 1.25,
                ),
                itemBuilder: (BuildContext context, int index) {
                  final String genre = genres[index];
                  final int count =
                      MockCatalogue.forGenre(genre, type: type).length;
                  final List<Color> art = artFor(type, index);
                  return _GenreTile(
                    key: ValueKey<String>('genre-$genre'),
                    genre: genre,
                    count: count,
                    colors: art,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => seeAllForGenre(genre, type),
                        ),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}

class _GenreTile extends StatelessWidget {
  const _GenreTile({
    super.key,
    required this.genre,
    required this.count,
    required this.colors,
    required this.onTap,
  });

  final String genre;
  final int count;
  final List<Color> colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.poster),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Artwork(
            artIndex: 0,
            colors: colors,
            seed: genre,
            glyphSize: 108,
            glyphOpacity: 0.12,
            glyphAlignment: Alignment.centerRight,
            dim: 0.10,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  colors.first.withValues(alpha: 0.18),
                  AppColors.scrim,
                ],
              ),
              border: Border.all(color: palette.divider),
              borderRadius: BorderRadius.circular(AppRadius.poster),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.x3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      genre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.headline,
                    ),
                    Text(
                      '$count ${count == 1 ? 'title' : 'titles'}',
                      style: AppText.pill.copyWith(
                        color: palette.textSecondary,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
