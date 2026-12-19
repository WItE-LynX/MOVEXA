import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Fixed dark palette used by the sign-in surfaces. The reference auth flow is
/// always pure black, even when the rest of the app uses the light theme.
class AuthColors {
  AuthColors._();

  static const Color bg = Color(0xFF000000);
  static const Color field = Color(0xFF17171B);
  static const Color fieldBorder = Color(0x1FFFFFFF);
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFA9A9B3);
  static const Color textTertiary = Color(0xFF7C7C87);
  static const Color accent = AppColors.accent;
  static const Color danger = Color(0xFFFF6B6B);
}

InputDecoration authInputDecoration({
  required String hint,
  required IconData icon,
  Widget? suffixIcon,
}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AuthColors.textTertiary, fontSize: 15),
    prefixIcon: Icon(icon, color: AuthColors.textSecondary, size: 21),
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: AuthColors.field,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AuthColors.fieldBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AuthColors.accent, width: 1.4),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AuthColors.danger, width: 1.2),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AuthColors.danger, width: 1.4),
    ),
  );
}

/// Rounded dark auth input. The [fieldKey] lands on the inner [TextField] so
/// widget tests can focus and type into it directly.
class AuthField extends StatefulWidget {
  const AuthField({
    super.key,
    this.fieldKey,
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onSubmitted,
    this.enabled = true,
  });

  final Key? fieldKey;
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  late bool _hidden = widget.obscure;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: widget.fieldKey,
      controller: widget.controller,
      enabled: widget.enabled,
      obscureText: widget.obscure && _hidden,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      onSubmitted: widget.onSubmitted,
      style: const TextStyle(color: AuthColors.textPrimary, fontSize: 15),
      cursorColor: AuthColors.accent,
      decoration: authInputDecoration(
        hint: widget.hint,
        icon: widget.icon,
        suffixIcon: widget.obscure
            ? IconButton(
                tooltip: _hidden ? 'Show password' : 'Hide password',
                onPressed: () => setState(() => _hidden = !_hidden),
                icon: Icon(
                  _hidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AuthColors.textSecondary,
                  size: 20,
                ),
              )
            : null,
      ),
    );
  }
}

/// Full-width white pill used for the primary auth action.
class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton(
        onPressed: busy ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AuthColors.textPrimary,
          foregroundColor: Colors.black,
          disabledBackgroundColor: AuthColors.textPrimary.withValues(alpha: 0.6),
          disabledForegroundColor: Colors.black,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
        child: busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.black,
                ),
              )
            : Text(label),
      ),
    );
  }
}

/// Shared pure-black shell for the Login and Create account screens.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.backKey,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final Key backKey;
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AuthColors.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 6, 24, 36),
          children: <Widget>[
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                key: backKey,
                tooltip: 'Back',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: AuthColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(
                color: AuthColors.textPrimary,
                fontSize: 34,
                fontWeight: FontWeight.w800,
                height: 1.08,
                letterSpacing: -0.8,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              subtitle,
              style: const TextStyle(
                color: AuthColors.textSecondary,
                fontSize: 15,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 30),
            ...children,
          ],
        ),
      ),
    );
  }
}
