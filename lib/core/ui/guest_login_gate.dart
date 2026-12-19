import 'package:flutter/material.dart';

import '../../features/auth/login_screen.dart';
import '../auth/auth_service.dart';
import '../theme/app_theme.dart';

/// Swaps its [child] for a [GuestLoginGate] while no account is signed in.
///
/// Used by navigation entry points and shell tabs so Guest mode never exposes
/// account-backed content until a login completes.
class GuestAccountGate extends StatelessWidget {
  const GuestAccountGate({
    super.key,
    required this.child,
    this.title = 'Log in to continue',
    this.message = 'Guest mode keeps one local profile on this device. Log in '
        'to unlock your account-backed sections on this device.',
    this.icon = Icons.lock_outline_rounded,
    this.gateKey = const ValueKey<String>('guest-login-gate'),
    this.buttonKey = const ValueKey<String>('guest-login-button'),
  });

  final Widget child;
  final String title;
  final String message;
  final IconData icon;
  final Key gateKey;
  final Key buttonKey;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<MovexaAccount?>(
      valueListenable: MovexaAuth.instance.account,
      builder: (BuildContext context, MovexaAccount? account, Widget? _) {
        if (account != null) return child;
        return GuestLoginGate(
          key: gateKey,
          buttonKey: buttonKey,
          title: title,
          message: message,
          icon: icon,
        );
      },
    );
  }
}

/// Login gate shown instead of account-backed sections while in Guest mode.
///
/// Guest mode keeps a single local profile on the device.
class GuestLoginGate extends StatelessWidget {
  const GuestLoginGate({
    super.key,
    this.title = 'Log in to continue',
    this.message = 'Guest mode keeps one local profile on this device. Log in '
        'to unlock your account-backed sections on this device.',
    this.icon = Icons.lock_outline_rounded,
    this.actionLabel = 'Log in',
    this.buttonKey = const ValueKey<String>('guest-login-button'),
  });

  final String title;
  final String message;
  final IconData icon;
  final String actionLabel;
  final Key buttonKey;

  Future<void> _openLogin(BuildContext context) async {
    final MovexaAccount? account =
        await Navigator.of(context).push<MovexaAccount>(
      MaterialPageRoute<MovexaAccount>(
        settings: const RouteSettings(name: 's44aLogin'),
        builder: (_) => const LoginScreen(),
      ),
    );
    if (account == null || !context.mounted) return;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text('Signed in as ${account.displayName}.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Scaffold(
      key: const ValueKey<String>('guest-login-gate'),
      backgroundColor: palette.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageInset,
              vertical: AppSpacing.x8,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: 48, color: palette.textTertiary),
                const SizedBox(height: AppSpacing.x4),
                Text(
                  title,
                  style: AppText.title,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.x2),
                Text(
                  message,
                  style: AppText.body,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.x5),
                FilledButton.icon(
                  key: buttonKey,
                  onPressed: () => _openLogin(context),
                  icon: const Icon(Icons.login_rounded),
                  label: Text(actionLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
