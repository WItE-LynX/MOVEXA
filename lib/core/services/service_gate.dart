import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../theme/app_theme.dart';

/// Full-screen gate for a route or feature that needs an external service.
///
/// When the service is configured, [child] is shown. Otherwise a safe
/// “Not configured” screen is shown and the service is never called.
class ServiceGate extends StatelessWidget {
  const ServiceGate({
    super.key,
    required this.service,
    required this.child,
    this.title,
  });

  final ServiceKind service;
  final Widget child;
  final String? title;

  @override
  Widget build(BuildContext context) {
    if (AppConfig.isConfigured(service)) {
      return child;
    }
    return ServiceNotConfiguredScreen(service: service, title: title);
  }
}

/// Inline gate for a card, section or action inside an otherwise usable screen.
class ServiceGateInline extends StatelessWidget {
  const ServiceGateInline({
    super.key,
    required this.service,
    required this.child,
    this.featureName,
  });

  final ServiceKind service;
  final Widget child;
  final String? featureName;

  @override
  Widget build(BuildContext context) {
    if (AppConfig.isConfigured(service)) {
      return child;
    }
    return ServiceNotConfiguredCard(
      service: service,
      featureName: featureName,
    );
  }
}

class ServiceNotConfiguredScreen extends StatelessWidget {
  const ServiceNotConfiguredScreen({
    super.key,
    required this.service,
    this.title,
  });

  final ServiceKind service;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title ?? service.displayName)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.pageInset),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: palette.accent.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(AppRadius.small),
                    ),
                    child: Icon(
                      Icons.link_off_rounded,
                      size: 26,
                      color: palette.accent,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  Text('Not configured', style: AppText.title),
                  const SizedBox(height: AppSpacing.x2),
                  Text(
                    '${service.displayName} is disabled because its credentials '
                    'are still placeholders.',
                    style: AppText.body,
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  Text(
                    service.purpose,
                    style: AppText.caption.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x6),
                  Text(
                    'Required keys in ${service.configFileName}',
                    style: AppText.headline.copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  for (final String key in service.requiredKeys)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.x1),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.key_outlined,
                            size: 18,
                            color: palette.textSecondary,
                          ),
                          const SizedBox(width: AppSpacing.x2),
                          Text(
                            key,
                            style: AppText.caption.copyWith(
                              fontFamily: 'monospace',
                              color: palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: AppSpacing.x5),
                  Text(
                    'Replace the placeholders in ${service.configFileName} with '
                    'your own values, then rebuild. No secret is bundled in this '
                    'build and no network request is made.',
                    style: AppText.caption.copyWith(
                      color: palette.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ServiceNotConfiguredCard extends StatelessWidget {
  const ServiceNotConfiguredCard({
    super.key,
    required this.service,
    this.featureName,
  });

  final ServiceKind service;
  final String? featureName;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.x4),
      padding: const EdgeInsets.all(AppSpacing.x4),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: palette.accent.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.link_off_rounded, color: palette.accent),
          const SizedBox(width: AppSpacing.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  featureName ?? service.displayName,
                  style: AppText.headline.copyWith(fontSize: 15),
                ),
                const SizedBox(height: AppSpacing.x1),
                Text(
                  'Not configured — ${service.requiredKeys.join(', ')}',
                  style: AppText.caption.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Small status chip used beside settings rows.
class ServiceStatusPill extends StatelessWidget {
  const ServiceStatusPill({super.key, required this.service});

  final ServiceKind service;

  @override
  Widget build(BuildContext context) {
    final bool configured = AppConfig.isConfigured(service);
    return StatusPill(
      label: configured ? 'Configured' : 'Not configured',
      configured: configured,
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.configured,
  });

  final String label;
  final bool configured;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final Color color = configured ? palette.success : palette.warning;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x2,
        vertical: AppSpacing.x1,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.36)),
      ),
      child: Text(
        label,
        style: AppText.caption.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
