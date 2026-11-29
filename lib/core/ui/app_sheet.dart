import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../settings/app_settings.dart';
import '../theme/app_theme.dart';

/// Shared bottom-sheet shell used by D17 and D18.
///
/// CR-21 adds [glass] for the My List sort sheet: one backdrop-blur layer in a
/// RepaintBoundary, the CR-20 tint, a 16% white border and a soft top
/// highlight. The surface stays readable because the sheet tint is stronger
/// than the dock tint. `glassIntensity` Off removes the blur and keeps the
/// tinted fallback.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  required Widget child,
  bool glass = false,
}) {
  final AppPalette palette = AppPalette.of(context);
  final double intensity =
      AppSettingsScope.maybeOf(context)?.glassIntensity ?? 1;
  final bool performanceMode =
      AppSettingsScope.maybeOf(context)?.performanceModeOn ?? false;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: glass ? AppColors.transparent : palette.surface,
    barrierColor: AppColors.scrim,
    shape: glass
        ? null
        : const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.sheet),
            ),
          ),
    builder: (BuildContext sheetContext) {
      final AppPalette sheetPalette = AppPalette.of(sheetContext);
      final double maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.86;
      final Widget panel = ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const SizedBox(height: AppSpacing.x3),
            Container(
              width: 32,
              height: 3,
              decoration: BoxDecoration(
                color: sheetPalette.textTertiary,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.x5,
                AppSpacing.x4,
                AppSpacing.x3,
                0,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      title,
                      style: AppText.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.x5,
                  AppSpacing.x2,
                  AppSpacing.x5,
                  AppSpacing.x8,
                ),
                child: child,
              ),
            ),
          ],
        ),
      );
      if (!glass) return panel;

      final double blur =
          AppColors.dockGlassBlur(intensity) * (performanceMode ? 0.5 : 1);
      Widget glassPanel = DecoratedBox(
        decoration: BoxDecoration(
          color: sheetPalette.surface.withValues(alpha: 0.88),
          border: const Border(
            top: BorderSide(color: AppColors.dockGlassBorder),
          ),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              AppColors.dockGlassHighlightTop,
              AppColors.dockGlassHighlightBottom,
            ],
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: panel,
        ),
      );
      if (blur > 0) {
        glassPanel = BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: glassPanel,
        );
      }
      return ClipRRect(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
        child: RepaintBoundary(
          key: const ValueKey<String>('glass-sheet'),
          child: glassPanel,
        ),
      );
    },
  );
}
