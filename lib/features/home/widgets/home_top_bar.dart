import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/brand_mark.dart';

/// Transparent Home top bar from the Phase 2.2 reference.
///
/// The logo sits at the far left and Download, Notifications and Search are
/// round glass buttons at the far right. The whole bar slides away on scroll
/// down and returns on scroll up.
class HomeTopBar extends StatelessWidget {
  const HomeTopBar({
    super.key,
    required this.visible,
    required this.reduceMotion,
    required this.onLogo,
    required this.onDownload,
    required this.onNotifications,
    required this.onSearch,
  });

  final bool visible;
  final bool reduceMotion;
  final VoidCallback onLogo;
  final VoidCallback onDownload;
  final VoidCallback onNotifications;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final Duration duration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 220);
    return AnimatedSlide(
      offset: visible ? Offset.zero : const Offset(0, -1.15),
      duration: duration,
      curve: AppCurves.standard,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: duration,
        child: IgnorePointer(
          ignoring: !visible,
          child: Container(
            key: const ValueKey<String>('home-top-bar'),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  Colors.black.withValues(alpha: 0.62),
                  Colors.black.withValues(alpha: 0.18),
                  Colors.black.withValues(alpha: 0),
                ],
                stops: const <double>[0, 0.55, 1],
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: SizedBox(
                height: AppSizes.appBarHeight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.homeTopBarInset,
                  ),
                  child: Row(
                    children: <Widget>[
                      Semantics(
                        button: true,
                        label: 'MOVEXA home',
                        child: InkResponse(
                          key: const ValueKey<String>('home-logo'),
                          onTap: onLogo,
                          radius: 24,
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: BrandMark(
                              size: AppSizes.homeTopBarLogo,
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      GlassIconButton(
                        key: const ValueKey<String>('top-download'),
                        icon: Icons.download_rounded,
                        tooltip: 'Download',
                        onTap: onDownload,
                        size: AppSizes.homeTopBarAction,
                        iconSize: 18,
                        background: AppColors.glassStrong,
                      ),
                      const SizedBox(width: AppSizes.homeTopBarActionGap),
                      GlassIconButton(
                        key: const ValueKey<String>('top-notifications'),
                        icon: Icons.notifications_none_rounded,
                        tooltip: 'Notifications',
                        onTap: onNotifications,
                        size: AppSizes.homeTopBarAction,
                        iconSize: 19,
                        background: AppColors.glassStrong,
                      ),
                      const SizedBox(width: AppSizes.homeTopBarActionGap),
                      GlassIconButton(
                        key: const ValueKey<String>('top-search'),
                        icon: Icons.search_rounded,
                        tooltip: 'Search',
                        onTap: onSearch,
                        size: AppSizes.homeTopBarAction,
                        iconSize: 19,
                        background: AppColors.glassStrong,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
