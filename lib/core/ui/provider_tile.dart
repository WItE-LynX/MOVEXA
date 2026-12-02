import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../../features/catalogue/data/mock_providers.dart';

/// CR-27 / CR-41 streaming-provider tile.
///
/// Real logos come only from the files the user supplied. Each logo sits on a
/// consistent rounded backing that keeps it readable: dark for white marks,
/// light for black marks, and theme-following for coloured marks. A provider
/// with no supplied file keeps the original neutral gradient and initial.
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
    final bool lightTheme = palette.isLight;
    final String? logo = provider.logoFor(lightTheme: lightTheme);
    final bool darkTile = provider.darkTileFor(lightTheme: lightTheme);
    final double radius = size * 0.28;
    final int cacheSize =
        (size * MediaQuery.devicePixelRatioOf(context)).round();

    final Widget fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppColors.posterGradients[
              provider.tintIndex % AppColors.posterGradients.length],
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

    final Widget content;
    if (logo == null) {
      content = fallback;
    } else {
      content = Padding(
        padding: EdgeInsets.all(size * 0.12),
        child: Image.asset(
          logo,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
          cacheWidth: cacheSize,
          cacheHeight: cacheSize,
          errorBuilder: (
            BuildContext context,
            Object error,
            StackTrace? stackTrace,
          ) =>
              fallback,
        ),
      );
    }

    return Semantics(
      label: '${provider.name} streaming service',
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox(
          width: size,
          height: size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: logo == null
                  ? null
                  : (darkTile
                      ? AppColors.providerTileDark
                      : AppColors.providerTileLight),
              border: Border.all(
                color: logo == null
                    ? palette.divider
                    : (darkTile
                        ? AppColors.providerTileBorderDark
                        : AppColors.providerTileBorderLight),
              ),
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}
