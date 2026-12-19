import 'package:flutter/material.dart';

import '../../core/auth/auth_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/settings_widgets.dart';
import 'login_screen.dart';
import 'signup_screen.dart';

/// S77 - Account and sign-in.
///
/// Shows the signed-in account (email or Google) or offers the working login,
/// signup and Google flows. The local guest profile is never removed.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  Future<void> _openLogin(BuildContext context) async {
    final MovexaAccount? account = await Navigator.of(context).push<MovexaAccount>(
      MaterialPageRoute<MovexaAccount>(
        builder: (_) => const LoginScreen(),
      ),
    );
    if (account != null && context.mounted) {
      _notify(context, 'Signed in as ${account.displayName}.');
    }
  }

  Future<void> _openSignup(BuildContext context) async {
    final MovexaAccount? account = await Navigator.of(context).push<MovexaAccount>(
      MaterialPageRoute<MovexaAccount>(
        builder: (_) => const SignupScreen(),
      ),
    );
    if (account != null && context.mounted) {
      _notify(context, 'Account created. Signed in as ${account.displayName}.');
    }
  }

  Future<void> _google(BuildContext context) async {
    try {
      final MovexaAccount account =
          await MovexaAuth.instance.signInWithGoogle();
      if (context.mounted) {
        _notify(context, 'Signed in as ${account.displayName}.');
      }
    } on MovexaAuthException catch (error) {
      if (!context.mounted) return;
      await showAppDialog(
        context,
        title: 'Google sign-in failed',
        message: error.message,
        confirmLabel: 'OK',
        cancelLabel: 'Close',
      );
    } catch (error) {
      if (!context.mounted) return;
      await showAppDialog(
        context,
        title: 'Google sign-in failed',
        message: '$error',
        confirmLabel: 'OK',
        cancelLabel: 'Close',
      );
    }
  }

  Future<void> _signOut(BuildContext context, MovexaAccount account) async {
    final bool confirmed = await showAppDialog(
      context,
      title: 'Sign out?',
      message: '${account.email}\n\nSigning out keeps the local profile on '
          'this device.',
      confirmLabel: 'Sign out',
      cancelLabel: 'Close',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await MovexaAuth.instance.signOut();
    if (!context.mounted) return;
    _notify(context, 'Signed out. Local profile is still active.');
  }

  void _notify(BuildContext context, String message) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return ValueListenableBuilder<MovexaAccount?>(
      valueListenable: MovexaAuth.instance.account,
      builder: (BuildContext context, MovexaAccount? account, _) {
        return AppPageScaffold(
          title: 'Account & sign-in',
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageInset,
              AppSpacing.x4,
              AppSpacing.pageInset,
              AppSpacing.x8,
            ),
            children: account == null
                ? _signedOut(context, palette)
                : _signedIn(context, palette, account),
          ),
        );
      },
    );
  }

  List<Widget> _signedIn(
    BuildContext context,
    AppPalette palette,
    MovexaAccount account,
  ) {
    return <Widget>[
      Center(
        child: Container(
          width: 88,
          height: 88,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: palette.surface2,
            border: Border.all(color: palette.accent, width: 2),
          ),
          child: Text(
            account.initials,
            style: AppText.title.copyWith(fontSize: 28),
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.x3),
      Center(
        child: Text(
          account.displayName,
          textAlign: TextAlign.center,
          style: AppText.title,
        ),
      ),
      if (account.email.isNotEmpty) ...<Widget>[
        const SizedBox(height: AppSpacing.x1),
        Center(
          child: Text(
            account.email,
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
        ),
      ],
      const SizedBox(height: AppSpacing.x5),
      SettingsCard(
        children: <Widget>[
          const SettingsTile(
            icon: Icons.verified_user_outlined,
            title: 'Signed in',
            subtitle: 'Your list is linked to this account.',
          ),
          SettingsTile(
            icon: Icons.photo_camera_outlined,
            title: 'Avatar',
            subtitle: 'The local profile picture stays on this device.',
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.x2),
      OutlinedButton.icon(
        key: const ValueKey<String>('account-signout'),
        onPressed: () => _signOut(context, account),
        icon: const Icon(Icons.logout_rounded, size: 18),
        label: const Text('Sign out'),
      ),
    ];
  }

  List<Widget> _signedOut(BuildContext context, AppPalette palette) {
    return <Widget>[
      Container(
        padding: const EdgeInsets.all(AppSpacing.x5),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: palette.divider),
        ),
        child: Column(
          children: <Widget>[
            Container(
              width: 72,
              height: 72,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.surface2,
              ),
              child: Icon(
                Icons.person_outline_rounded,
                size: 36,
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.x3),
            Text(
              'Sign in to MOVEXA',
              textAlign: TextAlign.center,
              style: AppText.title,
            ),
            const SizedBox(height: AppSpacing.x2),
            Text(
              'Keep your list and continue watching anywhere. Sign in with '
              'email or Google; the local profile stays on this device.',
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(color: palette.textSecondary),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.x4),
      SizedBox(
        width: double.infinity,
        child: FilledButton(
          key: const ValueKey<String>('account-login'),
          onPressed: () => _openLogin(context),
          child: const Text('Log in'),
        ),
      ),
      const SizedBox(height: AppSpacing.x2),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          key: const ValueKey<String>('account-google'),
          onPressed: () => _google(context),
          icon: const Icon(Icons.account_circle_outlined),
          label: const Text('Continue with Google'),
        ),
      ),
      const SizedBox(height: AppSpacing.x2),
      SizedBox(
        width: double.infinity,
        child: TextButton(
          key: const ValueKey<String>('account-signup'),
          onPressed: () => _openSignup(context),
          child: const Text('Create an account'),
        ),
      ),
      const SizedBox(height: AppSpacing.x2),
      Text(
        'You can keep using the guest profile without an account.',
        textAlign: TextAlign.center,
        style: AppText.caption.copyWith(color: palette.textTertiary),
      ),
    ];
  }
}
