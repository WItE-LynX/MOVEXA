import 'package:flutter/material.dart';

import '../../core/content/content_type.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/content_widgets.dart';
import '../../core/ui/provider_tile.dart';
import '../../core/ui/state_views.dart';
import '../catalogue/data/mock_providers.dart';
import 'streaming_provider_screen.dart';

/// S52 - Streaming services See All (CR-27).
///
/// The surface exists only while Movies & Series is active. It is browsing
/// only: no provider API, price, subscription action or external link.
class StreamingServicesScreen extends StatelessWidget {
  const StreamingServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppSettingsController settings = AppSettingsScope.of(context);
    final AppPalette palette = AppPalette.of(context);
    final bool movieMode = settings.contentType == ContentType.movieTv;
    return Scaffold(
      key: const ValueKey<String>('streaming-services-screen'),
      backgroundColor: palette.bg,
      appBar: AppBar(title: const Text('Streaming services')),
      body: SafeArea(
        child: !movieMode
            ? AppEmptyView(
                icon: Icons.live_tv_outlined,
                title: 'Streaming services live in Movies & Series',
                message: 'Switch to Movies & Series to browse the local '
                    'provider catalogues.',
                actionLabel: 'Switch to Movies & Series',
                onAction: () => settings.setContentType(ContentType.movieTv),
              )
            : LocalLoader(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageInset,
                    AppSpacing.x2,
                    AppSpacing.pageInset,
                    AppSpacing.x8,
                  ),
                  children: <Widget>[
                    Text(
                      'Browsing only. Titles still play through your own '
                      'source',
                      style: AppText.body.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.x5),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: kStreamingProviders.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: AppSizes.seeAllGap,
                        mainAxisSpacing: AppSizes.gridRowSpacing,
                        childAspectRatio: 0.82,
                      ),
                      itemBuilder: (BuildContext context, int index) {
                        final StreamingProvider provider =
                            kStreamingProviders[index];
                        return _ProviderCard(
                          key: ValueKey<String>(
                            'streaming-provider-${provider.id}',
                          ),
                          provider: provider,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                settings: const RouteSettings(name: 's91'),
                                builder: (_) => StreamingProviderScreen(
                                  provider: provider,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _ProviderCard extends StatelessWidget {
  const _ProviderCard({
    super.key,
    required this.provider,
    required this.onTap,
  });

  final StreamingProvider provider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final String types = provider.types.length == 1
        ? provider.types.first.shortLabel
        : '${provider.types.length} types';
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.card),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.x2),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: palette.divider),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            ProviderTile(provider: provider, size: 52),
            const SizedBox(height: AppSpacing.x2),
            Text(
              provider.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(
                color: palette.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              types,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.badge.copyWith(color: palette.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}
