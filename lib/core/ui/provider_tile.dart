import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../../features/catalogue/data/mock_providers.dart';

/// CR-27 neutral original provider tile.
///
/// The default is a rounded square with the provider initial on a tinted
/// gradient. No official logo is drawn or downloaded. If the user supplies
/// `user_assets/streaming_logos/<id>.png`, the optimiser copies it to
/// `assets/streaming_logos/<id>.png` and this tile shows it instead.
class ProviderTile extends StatelessWidget {
  const ProviderTile({
    super.key,
    required this.provider,
    this.size = 56,
  });

  final StreamingProvider provider;
  final double size;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final List<Color> colors = AppColors
        .posterGradients[provider.tintIndex % AppColors.posterGradients.length];
    final Widget fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Center(
        child: Text(
          provider.initial,
          style: AppText.title.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: size * 0.42,
          ),
        ),
      ),
    );

    return Semantics(
      label: '${provider.name} streaming service',
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.28),
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              fallback,
              Image.asset(
                'assets/streaming_logos/${provider.id}.png',
                fit: BoxFit.cover,
                errorBuilder: (
                  BuildContext context,
                  Object error,
                  StackTrace? stackTrace,
                ) =>
                    const SizedBox.shrink(),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(size * 0.28),
                  border: Border.all(
                    color: palette.divider.withValues(alpha: 0.9),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
