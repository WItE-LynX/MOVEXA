import 'package:flutter/material.dart';

import '../../core/auth/auth_service.dart';
import 'auth_widgets.dart';
import 'reset_password_dialog.dart';
import 'signup_screen.dart';

/// Email/password login with Google and password reset.
///
/// Pops with the signed-in [MovexaAccount] on success so the caller can
/// refresh and show a confirmation.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _finish(MovexaAccount account) {
    if (!mounted) return;
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(account);
      return;
    }
    setState(() => _busy = false);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text('Signed in as ${account.displayName}.')),
    );
  }

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final String? emailError = MovexaAuth.validateEmail(_email.text);
    if (emailError != null) {
      setState(() => _error = emailError);
      return;
    }
    if (_password.text.isEmpty) {
      setState(() => _error = 'Enter your password.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final MovexaAccount account =
          await MovexaAuth.instance.signInWithEmail(
        email: _email.text,
        password: _password.text,
      );
      _finish(account);
    } on MovexaAuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Sign-in failed: $error';
      });
    }
  }

  Future<void> _google() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final MovexaAccount account =
          await MovexaAuth.instance.signInWithGoogle();
      _finish(account);
    } on MovexaAuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Google sign-in failed: $error';
      });
    }
  }

  Future<void> _forgot() async {
    final String? sentTo = await showDialog<String>(
      context: context,
      builder: (_) => ResetPasswordDialog(initialEmail: _email.text.trim()),
    );
    if (sentTo == null || !mounted) return;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Password reset link sent to $sentTo. Check your inbox.'),
      ),
    );
  }

  void _openSignup() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const SignupScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      key: const ValueKey<String>('login-screen'),
      backKey: const ValueKey<String>('login-back'),
      title: 'Welcome back',
      subtitle: 'Sign in to sync your list across devices.',
      children: <Widget>[
        AuthField(
          fieldKey: const ValueKey<String>('login-email'),
          controller: _email,
          hint: 'Email',
          icon: Icons.mail_outline_rounded,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const <String>[AutofillHints.email],
          enabled: !_busy,
        ),
        const SizedBox(height: 12),
        AuthField(
          fieldKey: const ValueKey<String>('login-password'),
          controller: _password,
          hint: 'Password',
          icon: Icons.lock_outline_rounded,
          obscure: true,
          textInputAction: TextInputAction.done,
          autofillHints: const <String>[AutofillHints.password],
          enabled: !_busy,
          onSubmitted: (_) => _submit(),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            key: const ValueKey<String>('login-forgot'),
            onPressed: _busy ? null : _forgot,
            style: TextButton.styleFrom(
              foregroundColor: AuthColors.textPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text('Forgot password?'),
          ),
        ),
        if (_error != null) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            _error!,
            key: const ValueKey<String>('login-error'),
            style: const TextStyle(
              color: AuthColors.danger,
              fontSize: 13,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
        AuthPrimaryButton(
          key: const ValueKey<String>('login-submit'),
          label: 'Log in',
          busy: _busy,
          onPressed: _submit,
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton.icon(
            key: const ValueKey<String>('login-google'),
            onPressed: _busy ? null : _google,
            style: OutlinedButton.styleFrom(
              foregroundColor: AuthColors.textPrimary,
              backgroundColor: AuthColors.field,
              side: const BorderSide(color: AuthColors.fieldBorder),
              shape: const StadiumBorder(),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            icon: const Icon(Icons.account_circle_outlined, size: 20),
            label: const Text('Continue with Google'),
          ),
        ),
        const SizedBox(height: 26),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Flexible(
              child: Text(
                "Don't have an account?",
                style: TextStyle(color: AuthColors.textSecondary, fontSize: 14),
              ),
            ),
            TextButton(
              key: const ValueKey<String>('login-signup-link'),
              onPressed: _busy ? null : _openSignup,
              style: TextButton.styleFrom(
                foregroundColor: AuthColors.accent,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Sign up'),
            ),
          ],
        ),
      ],
    );
  }
}
