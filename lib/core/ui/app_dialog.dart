import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// D01 shared alert shell.
///
/// Returns `true` only when the confirm action is tapped. Barrier taps, the
/// system back gesture and Cancel all return `false`.
Future<bool> showAppDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool destructive = false,
}) async {
  final bool? result = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext dialogContext) {
      final AppPalette palette = AppPalette.of(dialogContext);
      return Dialog(
        backgroundColor: palette.surface,
        surfaceTintColor: AppColors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 36),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.dialog),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: AppText.title),
                const SizedBox(height: AppSpacing.x3),
                Flexible(
                  child: SingleChildScrollView(
                    child: Text(
                      message,
                      style: AppText.body.copyWith(height: 1.45),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.x5),
                OverflowBar(
                  alignment: MainAxisAlignment.end,
                  spacing: AppSpacing.x3,
                  overflowAlignment: OverflowBarAlignment.end,
                  children: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                      child: Text(cancelLabel),
                    ),
                    FilledButton(
                      style: destructive
                          ? FilledButton.styleFrom(
                              backgroundColor: palette.danger,
                              foregroundColor: palette.onAccent,
                            )
                          : null,
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                      child: Text(confirmLabel),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return result ?? false;
}
