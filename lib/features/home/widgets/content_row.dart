import 'package:flutter/material.dart';

import '../../../core/settings/app_settings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/poster_card.dart';
import '../models/home_models.dart';

class ContentRow extends StatelessWidget {
  const ContentRow({
    super.key,
    required this.row,
    required this.style,
    required this.showTitle,
    required this.showRating,
    required this.savedIds,
    required this.onOpen,
    required this.onBookmark,
    required this.onSeeAll,
  });

  final HomeRow row;
  final PosterStyle style;
  final bool showTitle;
  final bool showRating;
  final Set<String> savedIds;
  final ValueChanged<MediaTitle> onOpen;
  final ValueChanged<MediaTitle> onBookmark;
  final VoidCallback onSeeAll;

  double get _rowHeight {
    switch (style) {
      case PosterStyle.poster:
        return 240;
      case PosterStyle.compact:
        return 188;
      case PosterStyle.wide:
        return 168;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.x6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageInset,
              0,
              AppSpacing.x3,
              0,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    row.title,
                    style: AppText.title.copyWith(fontSize: 20),
                  ),
                ),
                TextButton(
                  onPressed: onSeeAll,
                  style: TextButton.styleFrom(
                    foregroundColor: palette.textSecondary,
                    minimumSize: const Size(
                      AppSpacing.minTapTarget,
                      AppSpacing.minTapTarget,
                    ),
                  ),
                  child: const Text('See all'),
                ),
              ],
            ),
          ),
          SizedBox(
            height: _rowHeight,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageInset,
              ),
              itemCount: row.items.length,
              separatorBuilder: (BuildContext context, int index) =>
                  const SizedBox(width: AppSpacing.x3),
              itemBuilder: (BuildContext context, int index) {
                final HomeRowItem item = row.items[index];
                return PosterCard(
                  title: item.title.title,
                  artIndex: item.title.artIndex,
                  rating: item.title.rating,
                  progress: item.progress,
                  style: style,
                  showTitle: showTitle,
                  showRating: showRating,
                  saved: savedIds.contains(item.title.id),
                  onTap: () => onOpen(item.title),
                  onBookmark: () => onBookmark(item.title),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
