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
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(title ?? service.displayName)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(
                    Icons.link_off,
                    size: 48,
                    color: AppTheme.accent,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Not configured',
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${service.displayName} is disabled because its credentials '
                    'are still placeholders.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    service.purpose,
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Required keys in ${service.configFileName}',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final String key in service.requiredKeys)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: <Widget>[
                          const Icon(
                            Icons.key_outlined,
                            size: 18,
                            color: AppTheme.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            key,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 20),
                  Text(
                    'Replace the placeholders in ${service.configFileName} with '
                    'your own values, then rebuild. No secret is bundled in this '
                    'scaffold.',
                    style: textTheme.bodySmall,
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
    final textTheme = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: AppTheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppTheme.accent.withAlpha(70)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Icon(Icons.link_off, color: AppTheme.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    featureName ?? service.displayName,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Not configured — ${service.requiredKeys.join(', ')}',
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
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
    final Color color = configured ? Colors.greenAccent : Colors.orangeAccent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(28),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withAlpha(90)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
