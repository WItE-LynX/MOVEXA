import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/app_dialog.dart';
import '../../core/ui/page_scaffold.dart';
import '../../core/ui/press_scale.dart';
import 'profile_image_service.dart';

/// S90 — Edit profile (CR-18).
///
/// One local profile: picture, name, bio, cover, Kids Mode and a gated profile
/// lock. Save is enabled only when something changed. Pictures come from the
/// system photo picker, are resized/re-encoded by [pickAndStoreProfileImage]
/// and stay inside app storage. Nothing is uploaded.
///
/// With [creating] true the same form creates an additional local profile
/// (signed-in users can add as many as they like).
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    super.key,
    this.imagePicker = pickAndStoreProfileImage,
    this.creating = false,
  });

  /// Injected in tests so the picker never touches a platform channel.
  final ProfileImagePicker imagePicker;

  /// When true the form starts blank and saves a brand-new profile.
  final bool creating;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _bio = TextEditingController();

  bool _initialised = false;
  bool _picking = false;
  String? _avatarPath;
  String? _coverPath;
  bool _kidsMode = false;
  bool _adultMode = false;
  String? _initialAvatar;
  String? _initialCover;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialised) return;
    _initialised = true;
    final AppSettingsController settings = AppSettingsScope.of(context);
    if (widget.creating) {
      _name.text = '';
      _bio.text = '';
      _avatarPath = null;
      _coverPath = null;
      _kidsMode = false;
      _adultMode = false;
    } else {
      _name.text = settings.profileName;
      _bio.text = settings.profileBio;
      _avatarPath = settings.profileAvatarPath;
      _coverPath = settings.profileCoverPath;
      _kidsMode = settings.profileKidsMode;
      _adultMode = settings.profileAdultMode;
    }
    _initialAvatar = _avatarPath;
    _initialCover = _coverPath;
    _name.addListener(_onFieldChanged);
    _bio.addListener(_onFieldChanged);
  }

  @override
  void dispose() {
    _name
      ..removeListener(_onFieldChanged)
      ..dispose();
    _bio
      ..removeListener(_onFieldChanged)
      ..dispose();
    super.dispose();
  }

  void _onFieldChanged() => setState(() {});

  AppSettingsController get _settings => AppSettingsScope.of(context);

  String get _trimmedName => _name.text.trim();
  String get _trimmedBio => _bio.text.trim();

  bool get _nameValid => _trimmedName.isNotEmpty && _trimmedName.length <= 24;

  bool get _dirty => widget.creating
      ? _trimmedName.isNotEmpty ||
          _trimmedBio.isNotEmpty ||
          _avatarPath != null ||
          _coverPath != null ||
          _kidsMode ||
          _adultMode
      : _trimmedName != _settings.profileName ||
          _trimmedBio != _settings.profileBio ||
          _avatarPath != _settings.profileAvatarPath ||
          _coverPath != _settings.profileCoverPath ||
          _kidsMode != _settings.profileKidsMode ||
          _adultMode != _settings.profileAdultMode;

  bool get _canSave => widget.creating
      ? _nameValid && !_picking
      : _dirty && _nameValid && !_picking;

  String get _avatarInitials => widget.creating
      ? AppSettingsController.initialsFor(_trimmedName)
      : _settings.profileInitials;

  Future<void> _pick(ProfileImageKind kind) async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final String? path = await widget.imagePicker(kind);
      if (!mounted || path == null) return;
      setState(() {
        if (kind == ProfileImageKind.avatar) {
          _avatarPath = path;
        } else {
          _coverPath = path;
        }
      });
      AppHaptics.selection(context);
    } catch (_) {
      if (!mounted) return;
      final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Couldn’t use that picture. Try another one.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _save() async {
    if (!_canSave) return;
    final AppSettingsController settings = _settings;
    if (widget.creating) {
      final LocalProfile? created = settings.addProfile(
        name: _trimmedName,
        bio: _trimmedBio,
        avatarPath: _avatarPath,
        coverPath: _coverPath,
        kidsMode: _kidsMode,
        adultMode: _adultMode,
      );
      if (created == null || !mounted) return;
      AppHaptics.light(context);
      final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(content: Text('${created.name} profile created')),
      );
      Navigator.of(context).pop();
      return;
    }
    final String? oldAvatar = settings.profileAvatarPath;
    final String? oldCover = settings.profileCoverPath;
    settings.setProfileName(_trimmedName);
    settings.setProfileBio(_trimmedBio);
    settings.setProfileAvatarPath(_avatarPath);
    settings.setProfileCoverPath(_coverPath);
    settings.setProfileKidsMode(_kidsMode);
    settings.setProfileAdultMode(_adultMode);
    if (oldAvatar != null && oldAvatar != _avatarPath) {
      await deleteProfileImage(oldAvatar);
    }
    if (oldCover != null && oldCover != _coverPath) {
      await deleteProfileImage(oldCover);
    }
    if (!mounted) return;
    AppHaptics.light(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(const SnackBar(content: Text('Profile updated')));
    Navigator.of(context).pop();
  }

  Future<void> _deleteUnsavedPicks() async {
    if (_avatarPath != _initialAvatar) {
      await deleteProfileImage(_avatarPath);
    }
    if (_coverPath != _initialCover) {
      await deleteProfileImage(_coverPath);
    }
  }

  Future<void> _attemptPop() async {
    if (!_dirty) {
      Navigator.of(context).pop();
      return;
    }
    final bool discard = await showAppDialog(
      context,
      title: 'Discard changes?',
      message: 'Your edits to this profile will be lost.',
      confirmLabel: 'Discard',
      cancelLabel: 'Keep editing',
      destructive: true,
    );
    if (!discard || !mounted) return;
    await _deleteUnsavedPicks();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _showLockInfo() async {
    AppHaptics.selection(context);
    await showAppDialog(
      context,
      title: 'Profile lock',
      message: 'PIN length, retries and recovery still need a final PIN '
          'policy, so profile lock is not enabled in this build. No PIN is '
          'stored on this device.',
      confirmLabel: 'OK',
      cancelLabel: 'Close',
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) _attemptPop();
      },
      child: AppPageScaffold(
        key: const ValueKey<String>('edit-profile-screen'),
        title: widget.creating ? 'Add profile' : 'Edit profile',
        leading: IconButton(
          key: const ValueKey<String>('edit-profile-back'),
          tooltip: 'Back',
          onPressed: _attemptPop,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.x3),
            child: TextButton(
              key: const ValueKey<String>('edit-profile-save'),
              onPressed: _canSave ? _save : null,
              child: const Text('Save'),
            ),
          ),
        ],
        body: Column(
          children: <Widget>[
            if (_picking) const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageInset,
                  AppSpacing.x3,
                  AppSpacing.pageInset,
                  AppSpacing.x8,
                ),
                children: <Widget>[
                  Center(
                    child: _EditableAvatar(
                      path: _avatarPath,
                      initials: _avatarInitials,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  Center(
                    child: OutlinedButton.icon(
                      key: const ValueKey<String>('edit-profile-choose-avatar'),
                      onPressed: _picking
                          ? null
                          : () => _pick(ProfileImageKind.avatar),
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: const Text('Choose avatar'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x5),
                  _FieldLabel('Name'),
                  const SizedBox(height: AppSpacing.x1),
                  TextField(
                    key: const ValueKey<String>('edit-profile-name'),
                    controller: _name,
                    maxLength: 24,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      hintText: 'Your name',
                      errorText: _nameValid ? null : 'Enter 1–24 characters',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x3),
                  _FieldLabel('Bio'),
                  const SizedBox(height: AppSpacing.x1),
                  TextField(
                    key: const ValueKey<String>('edit-profile-bio'),
                    controller: _bio,
                    maxLength: 160,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(hintText: 'Add a bio'),
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  Row(
                    children: <Widget>[
                      Expanded(child: _FieldLabel('Profile cover')),
                      if (_coverPath != null)
                        TextButton(
                          key: const ValueKey<String>(
                              'edit-profile-remove-cover'),
                          onPressed: _picking
                              ? null
                              : () => setState(() => _coverPath = null),
                          child: const Text('Remove cover'),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  _CoverPreview(path: _coverPath),
                  const SizedBox(height: AppSpacing.x2),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      key: const ValueKey<String>('edit-profile-choose-cover'),
                      onPressed:
                          _picking ? null : () => _pick(ProfileImageKind.cover),
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: const Text('Choose cover'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  SwitchListTile(
                    key: const ValueKey<String>('edit-profile-kids'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Kids Mode'),
                    subtitle: const Text('Hide adult rated catalogue titles'),
                    value: _kidsMode,
                    onChanged: (bool value) {
                      AppHaptics.selection(context);
                      setState(() => _kidsMode = value);
                    },
                  ),
                  SwitchListTile(
                    key: const ValueKey<String>('edit-profile-adult'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Adult Mode'),
                    subtitle: Text(
                      _kidsMode
                          ? 'Kids Mode hides adult titles even when this is on'
                          : 'Show adult rated catalogue titles',
                    ),
                    value: _adultMode,
                    onChanged: (bool value) {
                      AppHaptics.selection(context);
                      setState(() => _adultMode = value);
                    },
                  ),
                  ListTile(
                    key: const ValueKey<String>('edit-profile-lock'),
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.lock_outline_rounded),
                    title: const Text('Profile lock'),
                    subtitle: const Text('Not available in this build'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _showLockInfo,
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

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: AppText.rowLabel.copyWith(fontWeight: FontWeight.w600),
    );
  }
}

class _EditableAvatar extends StatelessWidget {
  const _EditableAvatar({required this.path, required this.initials});

  final String? path;
  final String initials;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey<String>('edit-profile-avatar'),
      width: AppSizes.editProfileAvatar,
      height: AppSizes.editProfileAvatar,
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            AppColors.accent,
            AppColors.accent,
            AppColors.profileRingHighlight,
          ],
        ),
      ),
      child: ClipOval(
        child: Container(
          color: AppColors.profileAvatarPlaceholder,
          alignment: Alignment.center,
          child: path == null
              ? _Initials(
                  initials: initials, size: AppSizes.editProfileInitials)
              : Image.file(
                  File(path!),
                  width: AppSizes.editProfileAvatar,
                  height: AppSizes.editProfileAvatar,
                  cacheWidth: (AppSizes.editProfileAvatar * 3)
                      .round()
                      .clamp(96, 512)
                      .toInt(),
                  fit: BoxFit.cover,
                  errorBuilder:
                      (BuildContext context, Object error, StackTrace? stack) =>
                          _Initials(
                              initials: initials,
                              size: AppSizes.editProfileInitials),
                ),
        ),
      ),
    );
  }
}

class _Initials extends StatelessWidget {
  const _Initials({required this.initials, required this.size});

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Text(
      initials,
      style: AppText.title.copyWith(
        color: Colors.white,
        fontSize: size,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _CoverPreview extends StatelessWidget {
  const _CoverPreview({required this.path});

  final String? path;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final int coverDecodeWidth = (MediaQuery.sizeOf(context).width *
            MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(320, 1440)
        .toInt();
    return AspectRatio(
      key: const ValueKey<String>('edit-profile-cover'),
      aspectRatio: AppSizes.profileCoverAspect,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (path == null)
              _MistyCover()
            else
              Image.file(
                File(path!),
                fit: BoxFit.cover,
                cacheWidth: coverDecodeWidth,
                errorBuilder:
                    (BuildContext context, Object error, StackTrace? stack) =>
                        _MistyCover(),
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    Colors.transparent,
                    palette.bg.withValues(alpha: 0.55),
                  ],
                  stops: const <double>[0.55, 1],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MistyCover extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                AppColors.profileMistTop,
                AppColors.profileMistMid,
                AppColors.profileMistBottom,
              ],
            ),
          ),
        ),
        Positioned(
          left: -40,
          top: 18,
          child: Container(
            width: 190,
            height: 130,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: <Color>[
                  Colors.white.withValues(alpha: 0.10),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned(
          right: -30,
          top: -20,
          child: Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: <Color>[
                  palette.accent.withValues(alpha: 0.12),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
