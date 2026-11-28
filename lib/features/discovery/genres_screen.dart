import 'package:flutter/material.dart';

import '../../core/content/content_type.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/artwork.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/mock_catalogue.dart';
import 'see_all_screen.dart';

/// S10 - Genres.
///
/// Uses the active content section and opens S11 filtered by the chosen genre.
class GenresScreen extends StatelessWidget {
  const GenresScreen({super.key});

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
                  childAspectRatio: 1.9,
                ),
                itemBuilder: (BuildContext context, int index) {
                  final String genre = genres[index];
                  final int count =
                      MockCatalogue.forGenre(genre, type: type).length;
                  return _GenreTile(
                    key: ValueKey<String>('genre-$genre'),
                    genre: genre,
                    count: count,
                    artIndex: index,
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
    required this.artIndex,
    required this.onTap,
  });

  final String genre;
  final int count;
  final int artIndex;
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
            artIndex: artIndex,
            seed: genre,
            glyphSize: 64,
            glyphOpacity: 0.10,
            dim: 0.24,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  palette.accent.withValues(alpha: 0.20),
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
