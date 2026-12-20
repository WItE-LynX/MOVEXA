import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'splash_screen.dart';

/// S03 — generic boot error.
///
/// One generic message, one retry path, no stack trace, host, token or account
/// identifier (P2-D12/P2-D23).
class BootErrorScreen extends StatefulWidget {
  const BootErrorScreen({super.key, this.reference});

  /// Optional non-PII internal reference. Never required.
  final String? reference;

  @override
  State<BootErrorScreen> createState() => _BootErrorScreenState();
}

class _BootErrorScreenState extends State<BootErrorScreen> {
  bool _retrying = false;

  void _retry() {
    if (_retrying) return;
    setState(() => _retrying = true);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const SplashScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Scaffold(
      key: const ValueKey<String>('boot-error-screen'),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.pageInset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: AppSizes.splashMark,
                  height: AppSizes.splashMark,
                  decoration: BoxDecoration(
                    color: palette.surface2,
                    borderRadius: BorderRadius.circular(AppRadius.sheet),
                  ),
                  child: Icon(
                    Icons.error_outline_rounded,
                    size: AppSizes.statusIcon,
                    color: palette.danger,
                  ),
                ),
                const SizedBox(height: AppSpacing.x6),
                Text(
                  'MOVEXA couldn’t start',
                  textAlign: TextAlign.center,
                  style: AppText.title,
                ),
                const SizedBox(height: AppSpacing.x2),
                Text(
                  'Something went wrong while starting the app. Your local '
                  'data is safe. Try again to run the startup check once more.',
                  textAlign: TextAlign.center,
                  style: AppText.body,
                ),
                const SizedBox(height: AppSpacing.x6),
                SizedBox(
                  width: AppSizes.primaryButtonWidth,
                  height: AppSizes.primaryButtonHeight,
                  child: FilledButton(
                    key: const ValueKey<String>('boot-error-retry'),
                    onPressed: _retrying ? null : _retry,
                    child: Text(_retrying ? 'Trying again…' : 'Try again'),
                  ),
                ),
                if (widget.reference != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.x4),
                  Text(
                    'Reference ${widget.reference}',
                    textAlign: TextAlign.center,
                    style: AppText.caption.copyWith(
                      color: palette.textTertiary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
