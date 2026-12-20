import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/auth/auth_service.dart';
import '../../core/settings/app_settings.dart';
import '../profiles/profile_image_service.dart';
import 'auth_widgets.dart';
import 'login_screen.dart';

/// Creates an email/password account with an optional local avatar photo.
///
/// Pops with the new [MovexaAccount] on success. The photo stays on the device
/// (stored through [ProfileImagePicker]); it is never uploaded to storage.
class SignupScreen extends StatefulWidget {
  const SignupScreen({
    super.key,
    this.imagePicker = pickAndStoreProfileImage,
  });

  /// Injected in tests so no platform photo picker is opened.
  final ProfileImagePicker imagePicker;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  String? _photoPath;
  bool _savedPhoto = false;
  bool _picking = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    final String? picked = _photoPath;
    if (picked != null && !_savedPhoto) {
      unawaited(deleteProfileImage(picked));
    }
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_picking || _busy) return;
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final String? path = await widget.imagePicker(ProfileImageKind.avatar);
      if (!mounted) return;
      setState(() {
        _picking = false;
        if (path != null && path.isNotEmpty) _photoPath = path;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _picking = false;
        _error = 'Could not open the photo picker. Try again.';
      });
    }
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
      SnackBar(content: Text('Account created. Signed in as ${account.displayName}.')),
    );
  }

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final String name = _name.text.trim();
    final String email = _email.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter your name.');
      return;
    }
    final String? emailError = MovexaAuth.validateEmail(email);
    if (emailError != null) {
      setState(() => _error = emailError);
      return;
    }
    if (_password.text.length < 8) {
      setState(() => _error = 'Password must be at least 8 characters.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final MovexaAccount account =
          await MovexaAuth.instance.signUpWithEmail(
        name: name,
        email: email,
        password: _password.text,
      );
      if (!mounted) return;
      final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
      final String? photo = _photoPath;
      if (settings != null && photo != null) {
        _savedPhoto = settings.setProfileAvatarPath(photo);
      }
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
        _error = 'Account creation failed: $error';
      });
    }
  }

  void _openLogin() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String? photo = _photoPath;
    return AuthScaffold(
      key: const ValueKey<String>('signup-screen'),
      backKey: const ValueKey<String>('signup-back'),
      title: 'Create account',
      subtitle: 'Save your list and continue watching anywhere.',
      children: <Widget>[
        Center(
          child: GestureDetector(
            key: const ValueKey<String>('signup-photo'),
            behavior: HitTestBehavior.opaque,
            onTap: _pickPhoto,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Container(
                      width: 110,
                      height: 110,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AuthColors.field,
                      ),
                      child: ClipOval(
                        child: photo != null
                            ? Image.file(
                                File(photo),
                                width: 110,
                                height: 110,
                                fit: BoxFit.cover,
                                errorBuilder: (
                                  BuildContext context,
                                  Object error,
                                  StackTrace? stackTrace,
                                ) =>
                                    const Icon(
                                  Icons.person_rounded,
                                  size: 58,
                                  color: AuthColors.textSecondary,
                                ),
                              )
                            : const Icon(
                                Icons.person_rounded,
                                size: 58,
                                color: AuthColors.textSecondary,
                              ),
                      ),
                    ),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AuthColors.accent,
                          border: Border.all(
                            color: AuthColors.bg,
                            width: 3,
                          ),
                        ),
                        child: _picking
                            ? const Padding(
                                padding: EdgeInsets.all(9),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.photo_camera_rounded,
                                size: 17,
                                color: Colors.white,
                              ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  photo == null ? 'Add photo' : 'Change photo',
                  style: const TextStyle(
                    color: AuthColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 26),
        AuthField(
          fieldKey: const ValueKey<String>('signup-name'),
          controller: _name,
          hint: 'Name',
          icon: Icons.person_outline_rounded,
          keyboardType: TextInputType.name,
          textInputAction: TextInputAction.next,
          autofillHints: const <String>[AutofillHints.name],
          enabled: !_busy,
        ),
        const SizedBox(height: 12),
        AuthField(
          fieldKey: const ValueKey<String>('signup-email'),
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
          fieldKey: const ValueKey<String>('signup-password'),
          controller: _password,
          hint: 'Password (8+ characters)',
          icon: Icons.lock_outline_rounded,
          obscure: true,
          textInputAction: TextInputAction.done,
          autofillHints: const <String>[AutofillHints.newPassword],
          enabled: !_busy,
          onSubmitted: (_) => _submit(),
        ),
        if (_error != null) ...<Widget>[
          const SizedBox(height: 12),
          Text(
            _error!,
            key: const ValueKey<String>('signup-error'),
            style: const TextStyle(
              color: AuthColors.danger,
              fontSize: 13,
              height: 1.35,
            ),
          ),
        ],
        const SizedBox(height: 22),
        AuthPrimaryButton(
          key: const ValueKey<String>('signup-submit'),
          label: 'Create account',
          busy: _busy,
          onPressed: _submit,
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Flexible(
              child: Text(
                'Already have an account?',
                style: TextStyle(color: AuthColors.textSecondary, fontSize: 14),
              ),
            ),
            TextButton(
              key: const ValueKey<String>('signup-login-link'),
              onPressed: _busy ? null : _openLogin,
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
              child: const Text('Log in'),
            ),
          ],
        ),
      ],
    );
  }
}
