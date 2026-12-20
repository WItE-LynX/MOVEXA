import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../settings/app_settings.dart';
import '../theme/app_theme.dart';
import 'update_service.dart';

/// What the user chose in the startup update popup.
enum UpdateDialogChoice { skip, later, update }

/// SharedPreferences key that permanently skips one release version.
const String updateSkippedVersionKey = 'update_prefs.skippedVersion';

Future<void> markUpdateSkipped(String version) async {
  try {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(updateSkippedVersionKey, version);
  } catch (_) {
    // Skipping is best-effort; the popup already closed.
  }
}

enum _UpdatePhase {
  checking,
  upToDate,
  available,
  downloading,
  installing,
  installed,
  error,
}

/// Manual "Check for updates" dialog opened from About.
///
/// Checks GitHub Releases (Codeberg fallback, beta channel when enabled),
/// downloads the APK with progress and hands it to the Android installer.
class CheckUpdatesDialog extends StatefulWidget {
  const CheckUpdatesDialog({super.key, this.service});

  final UpdateService? service;

  @override
  State<CheckUpdatesDialog> createState() => _CheckUpdatesDialogState();
}

class _CheckUpdatesDialogState extends State<CheckUpdatesDialog> {
  late final UpdateService _service = widget.service ?? UpdateService();
  _UpdatePhase _phase = _UpdatePhase.checking;
  UpdateInfo? _info;
  File? _downloaded;
  double _progress = 0;
  String? _error;
  bool _started = false;
  bool _beta = false;

  bool get _busy =>
      _phase == _UpdatePhase.checking ||
      _phase == _UpdatePhase.downloading ||
      _phase == _UpdatePhase.installing;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final AppSettingsController? settings = AppSettingsScope.maybeOf(context);
    _beta = settings?.getPref<bool>('app.betaUpdates', false) ?? false;
    _check();
  }

  Future<void> _check() async {
    setState(() {
      _phase = _UpdatePhase.checking;
      _error = null;
    });
    final UpdateInfo? info = await _service.checkForUpdate(
      includePrerelease: _beta,
    );
    if (!mounted) return;
    setState(() {
      _info = info;
      _phase = info == null ? _UpdatePhase.upToDate : _UpdatePhase.available;
    });
  }

  Future<void> _downloadAndInstall() async {
    final UpdateInfo? info = _info;
    if (info == null) return;
    File? file = _downloaded;
    if (file == null || !await file.exists()) {
      if (!mounted) return;
      setState(() {
        _phase = _UpdatePhase.downloading;
        _progress = 0;
        _error = null;
      });
      try {
        file = await _service.downloadApk(
          info.apkUrl,
          expectedSize: info.apkSize,
          expectedSha256: info.apkSha256,
          onProgress: (double value) {
            if (!mounted) return;
            setState(() => _progress = value);
          },
        );
        _downloaded = file;
      } catch (error) {
        if (!mounted) return;
        setState(() {
          _phase = _UpdatePhase.error;
          _error = _messageFor(error);
        });
        return;
      }
    }
    if (!mounted) return;
    setState(() {
      _phase = _UpdatePhase.installing;
      _error = null;
    });
    final bool opened = await _service.installApk(file);
    if (!mounted) return;
    setState(() {
      if (opened) {
        _phase = _UpdatePhase.installed;
      } else {
        _phase = _UpdatePhase.available;
        _error = 'Allow MOVEXA to install unknown apps in Settings, then '
            'tap Update again.';
      }
    });
  }

  String _messageFor(Object error) {
    String text = '$error';
    if (text.startsWith('Exception: ')) {
      text = text.substring('Exception: '.length);
    }
    return text.trim().isEmpty ? 'Something went wrong.' : text;
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '';
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '$bytes B';
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: const Text('Check for updates'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(child: _body(palette)),
        ),
        actions: _actions(palette),
      ),
    );
  }

  Widget _body(AppPalette palette) {
    final UpdateInfo? info = _info;
    switch (_phase) {
      case _UpdatePhase.checking:
        return Row(
          children: <Widget>[
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                'Checking GitHub Releases…',
                style: AppText.body,
              ),
            ),
          ],
        );
      case _UpdatePhase.upToDate:
        return Text(
          'You are running MOVEXA ${UpdateService.currentVersion}. No newer '
          'release was found right now. If you are offline, try again later.',
          style: AppText.body.copyWith(height: 1.45),
        );
      case _UpdatePhase.available:
      case _UpdatePhase.installing:
      case _UpdatePhase.installed:
      case _UpdatePhase.downloading:
      case _UpdatePhase.error:
        if ((_phase == _UpdatePhase.error) && info == null) {
          return Text(
            _error ?? 'Could not check for updates.',
            style: AppText.body.copyWith(height: 1.45),
          );
        }
        if (info == null) {
          return Text(
            'Could not check for updates right now.',
            style: AppText.body.copyWith(height: 1.45),
          );
        }
        final String sizeLabel = _formatBytes(info.apkSize);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'MOVEXA ${info.version} is available',
              style: AppText.title.copyWith(fontSize: 17),
            ),
            const SizedBox(height: 4),
            Text(
              'You have ${UpdateService.currentVersion} · '
              '${info.assetName}${sizeLabel.isEmpty ? '' : ' · $sizeLabel'}',
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
            if (info.notes.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 180),
                child: SingleChildScrollView(
                  child: Text(
                    info.notes,
                    style: AppText.body.copyWith(height: 1.45),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            if (_phase == _UpdatePhase.downloading) ...<Widget>[
              LinearProgressIndicator(value: _progress > 0 ? _progress : null),
              const SizedBox(height: 8),
              Text(
                'Downloading… ${(_progress * 100).clamp(0, 100).round()}%',
                style: AppText.caption,
              ),
            ] else if (_phase == _UpdatePhase.installing) ...<Widget>[
              Row(
                children: <Widget>[
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Opening installer…', style: AppText.body),
                  ),
                ],
              ),
            ] else if (_phase == _UpdatePhase.installed) ...<Widget>[
              Text(
                'Installer opened. Follow the system prompt to finish '
                'updating; MOVEXA restarts after installation.',
                style: AppText.body.copyWith(height: 1.45),
              ),
            ] else if (_phase == _UpdatePhase.error) ...<Widget>[
              Text(
                _error ?? 'Update failed.',
                style: AppText.body.copyWith(color: palette.danger),
              ),
            ] else if (_error != null) ...<Widget>[
              Text(
                _error!,
                style: AppText.body.copyWith(color: palette.danger),
              ),
            ],
          ],
        );
    }
  }

  List<Widget> _actions(AppPalette palette) {
    switch (_phase) {
      case _UpdatePhase.checking:
      case _UpdatePhase.downloading:
      case _UpdatePhase.installing:
        return const <Widget>[];
      case _UpdatePhase.upToDate:
        return <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: _check,
            child: const Text('Check again'),
          ),
        ];
      case _UpdatePhase.available:
        return <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Later'),
          ),
          FilledButton(
            key: const ValueKey<String>('update-install'),
            onPressed: _downloadAndInstall,
            child: Text(_downloaded == null ? 'Download & install' : 'Install'),
          ),
        ];
      case _UpdatePhase.installed:
        return <Widget>[
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ];
      case _UpdatePhase.error:
        return <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          FilledButton(
            key: const ValueKey<String>('update-retry'),
            onPressed: _info == null ? _check : _downloadAndInstall,
            child: const Text('Retry'),
          ),
        ];
    }
  }
}

/// Startup "Update available" popup styled after the reference card.
///
/// Skip stores the version permanently in SharedPreferences; Later is handled
/// by [UpdateCenter] for the current session only; Update runs the same
/// download + install flow as the manual dialog.
class UpdateAvailableDialog extends StatefulWidget {
  const UpdateAvailableDialog({
    super.key,
    required this.info,
    this.service,
    this.onSkip,
    this.onLater,
  });

  final UpdateInfo info;
  final UpdateService? service;
  final Future<void> Function(String version)? onSkip;
  final VoidCallback? onLater;

  @override
  State<UpdateAvailableDialog> createState() => _UpdateAvailableDialogState();
}

class _UpdateAvailableDialogState extends State<UpdateAvailableDialog> {
  late final UpdateService _service = widget.service ?? UpdateService();
  _UpdatePhase _phase = _UpdatePhase.available;
  File? _downloaded;
  double _progress = 0;
  String? _error;

  bool get _busy =>
      _phase == _UpdatePhase.downloading ||
      _phase == _UpdatePhase.installing ||
      _phase == _UpdatePhase.installed;

  Future<void> _skip() async {
    if (_busy) return;
    final Future<void> Function(String)? callback = widget.onSkip;
    if (callback != null) {
      await callback(widget.info.version);
    } else {
      await markUpdateSkipped(widget.info.version);
    }
    if (mounted) Navigator.of(context).pop(UpdateDialogChoice.skip);
  }

  void _later() {
    if (_busy) return;
    widget.onLater?.call();
    Navigator.of(context).pop(UpdateDialogChoice.later);
  }

  Future<void> _update() async {
    if (_phase == _UpdatePhase.downloading ||
        _phase == _UpdatePhase.installing) {
      return;
    }
    final UpdateInfo info = widget.info;
    File? file = _downloaded;
    if (file == null || !await file.exists()) {
      if (!mounted) return;
      setState(() {
        _phase = _UpdatePhase.downloading;
        _progress = 0;
        _error = null;
      });
      try {
        file = await _service.downloadApk(
          info.apkUrl,
          expectedSize: info.apkSize,
          expectedSha256: info.apkSha256,
          onProgress: (double value) {
            if (!mounted) return;
            setState(() => _progress = value);
          },
        );
        _downloaded = file;
      } catch (error) {
        if (!mounted) return;
        setState(() {
          _phase = _UpdatePhase.error;
          _error = _messageFor(error);
        });
        return;
      }
    }
    if (!mounted) return;
    setState(() {
      _phase = _UpdatePhase.installing;
      _error = null;
    });
    final bool opened = await _service.installApk(file);
    if (!mounted) return;
    setState(() {
      if (opened) {
        _phase = _UpdatePhase.installed;
      } else {
        _phase = _UpdatePhase.error;
        _error = 'Allow MOVEXA to install unknown apps in Settings, then '
            'tap Update again.';
      }
    });
  }

  String _messageFor(Object error) {
    String text = '$error';
    if (text.startsWith('Exception: ')) {
      text = text.substring('Exception: '.length);
    }
    return text.trim().isEmpty ? 'Something went wrong.' : text;
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    const Color rose = AppColors.brandSlash;
    final UpdateInfo info = widget.info;
    final bool available = _phase == _UpdatePhase.available ||
        _phase == _UpdatePhase.error;
    return PopScope(
      canPop: !_busy,
      child: Dialog(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: palette.divider),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: rose.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.download_rounded,
                      color: rose,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          'Update available',
                          style: AppText.title.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Text(
                              'Version ${info.version}',
                              key: const ValueKey<String>('update-version'),
                              style: AppText.rowSubtitle.copyWith(
                                color: rose,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (info.isPrerelease)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: rose.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'Beta',
                                  style: AppText.badge.copyWith(
                                    color: rose,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                "What's new",
                style: AppText.caption.copyWith(
                  color: palette.textTertiary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: SingleChildScrollView(
                  child: info.notes.trim().isEmpty
                      ? Text(
                          'Bug fixes and improvements.',
                          style: AppText.body.copyWith(
                            color: palette.textSecondary,
                          ),
                        )
                      : _ReleaseNotes(text: info.notes),
                ),
              ),
              if (_phase == _UpdatePhase.downloading) ...<Widget>[
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: _progress > 0 ? _progress : null,
                  color: rose,
                  backgroundColor: palette.surface2,
                ),
                const SizedBox(height: 8),
                Text(
                  'Downloading… ${(_progress * 100).clamp(0, 100).round()}%',
                  style: AppText.caption.copyWith(color: palette.textSecondary),
                ),
              ] else if (_phase == _UpdatePhase.installing) ...<Widget>[
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text('Opening installer…', style: AppText.body),
                    ),
                  ],
                ),
              ] else if (_phase == _UpdatePhase.installed) ...<Widget>[
                const SizedBox(height: 14),
                Text(
                  'Installer opened. Follow the system prompt to finish '
                  'updating; MOVEXA restarts after installation.',
                  style: AppText.body.copyWith(height: 1.45),
                ),
              ] else if (_phase == _UpdatePhase.error) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  _error ?? 'Update failed.',
                  key: const ValueKey<String>('update-error'),
                  style: AppText.body.copyWith(color: palette.danger),
                ),
              ],
              const SizedBox(height: 16),
              if (_phase == _UpdatePhase.installed)
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: _pillButtonStyle(palette),
                    child: const Text('Close'),
                  ),
                )
              else
                Row(
                  children: <Widget>[
                    if (available) ...<Widget>[
                      TextButton(
                        key: const ValueKey<String>('update-skip'),
                        onPressed: _busy ? null : _skip,
                        style: TextButton.styleFrom(
                          foregroundColor: palette.textSecondary,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        child: const Text('Skip'),
                      ),
                      TextButton(
                        key: const ValueKey<String>('update-later'),
                        onPressed: _busy ? null : _later,
                        style: TextButton.styleFrom(
                          foregroundColor: palette.textSecondary,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        child: const Text('Later'),
                      ),
                    ],
                    const Spacer(),
                    if (available)
                      FilledButton(
                        key: ValueKey<String>(
                          _phase == _UpdatePhase.error
                              ? 'update-retry'
                              : 'update-now',
                        ),
                        onPressed: _update,
                        style: _pillButtonStyle(palette),
                        child: const Text('Update'),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  ButtonStyle _pillButtonStyle(AppPalette palette) {
    return FilledButton.styleFrom(
      backgroundColor: AppColors.brandSlash,
      foregroundColor: Colors.white,
      minimumSize: const Size(104, 44),
      padding: const EdgeInsets.symmetric(horizontal: 22),
      shape: const StadiumBorder(),
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
    );
  }
}

/// Renders release notes with basic markdown-ish headings, bullets and bold.
class _ReleaseNotes extends StatelessWidget {
  const _ReleaseNotes({required this.text});

  final String text;

  static List<InlineSpan> _inline(
    String source,
    TextStyle base,
    TextStyle bold,
  ) {
    final List<InlineSpan> spans = <InlineSpan>[];
    final RegExp pattern = RegExp(r'\*\*(.+?)\*\*');
    int start = 0;
    for (final RegExpMatch match in pattern.allMatches(source)) {
      if (match.start > start) {
        spans.add(TextSpan(text: source.substring(start, match.start)));
      }
      spans.add(TextSpan(text: match.group(1), style: bold));
      start = match.end;
    }
    if (start < source.length) {
      spans.add(TextSpan(text: source.substring(start)));
    }
    if (spans.isEmpty) spans.add(TextSpan(text: source));
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final TextStyle base =
        AppText.body.copyWith(height: 1.45, color: palette.textSecondary);
    final TextStyle bold = base.copyWith(
      color: palette.textPrimary,
      fontWeight: FontWeight.w700,
    );
    final List<Widget> children = <Widget>[];
    for (final String raw in text.split(RegExp(r'\r?\n'))) {
      final String line = raw.trim();
      if (line.isEmpty) {
        children.add(const SizedBox(height: 6));
        continue;
      }
      if (line.startsWith('#')) {
        final String heading = line.replaceFirst(RegExp(r'^#+\s*'), '');
        if (heading.isNotEmpty) {
          children.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                heading,
                style: AppText.rowTitle.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          );
        }
        continue;
      }
      if (line.startsWith('- ') ||
          line.startsWith('* ') ||
          line.startsWith('• ')) {
        final String body = line.substring(2).trim();
        children.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '•  ',
                  style: base.copyWith(
                    color: palette.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(children: _inline(body, base, bold)),
                    style: base,
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }
      children.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text.rich(
            TextSpan(children: _inline(line, base, bold)),
            style: base,
          ),
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}
