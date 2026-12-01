import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/provider_tile.dart';
import '../../catalogue/data/mock_providers.dart';
import 'section_header.dart';

/// CR-27 Home streaming-provider row. Only built in Movies & Series mode.
class StreamingRow extends StatelessWidget {
  const StreamingRow({
    super.key,
    required this.providers,
    required this.onOpen,
    required this.onSeeAll,
  });

  final List<StreamingProvider> providers;
  final ValueChanged<StreamingProvider> onOpen;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    if (providers.isEmpty) return const SizedBox.shrink();
    final AppPalette palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.x7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: 'Streaming services',
            onSeeAll: onSeeAll,
            seeAllKey: const ValueKey<String>('see-all-streaming'),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 82,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageInset,
              ),
              itemCount: providers.length,
              separatorBuilder: (BuildContext context, int index) =>
                  const SizedBox(width: AppSpacing.x3),
              itemBuilder: (BuildContext context, int index) {
                final StreamingProvider provider = providers[index];
                return InkWell(
                  key: ValueKey<String>('provider-${provider.id}'),
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => onOpen(provider),
                  child: SizedBox(
                    width: 68,
                    child: Column(
                      children: <Widget>[
                        ProviderTile(provider: provider, size: 56),
                        const SizedBox(height: 6),
                        Text(
                          provider.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: AppText.caption.copyWith(
                            color: palette.textSecondary,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
