import 'dart:async';

import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import 'open_subtitles_client.dart';

/// Search sheet for OpenSubtitles. Search uses the API key; download uses the
/// same key and, when the anonymous limit is reached, an optional free-account
/// login. A downloaded file stays in the sheet with a Load button, and the
/// player copies it into its on-device subtitle list.
class OpenSubtitlesSheet extends StatefulWidget {
  const OpenSubtitlesSheet({
    super.key,
    required this.initialQuery,
    this.year,
    this.client,
    this.settings,
    this.onDownloaded,
  });

  final String initialQuery;
  final int? year;
  final OpenSubtitlesClient? client;

  /// When present, credentials entered in the sheet are saved in preferences
  /// and reused by every later OpenSubtitles request.
  final AppSettingsController? settings;

  /// Called after every successful download, before the viewer taps Load.
  /// The player uses it to persist the file in its subtitle list.
  final Future<void> Function(OpenSubtitlePayload payload)? onDownloaded;

  @override
  State<OpenSubtitlesSheet> createState() => _OpenSubtitlesSheetState();
}

class _OpenSubtitlesSheetState extends State<OpenSubtitlesSheet> {
  late final TextEditingController _query;
  late OpenSubtitlesClient _client;
  String _language = 'en';
  List<OpenSubtitleResult> _results = const <OpenSubtitleResult>[];
  final Map<int, OpenSubtitlePayload> _downloaded =
      <int, OpenSubtitlePayload>{};
  bool _loading = false;
  bool _searched = false;
  bool _needsCredentials = false;
  int? _downloadingId;
  String? _error;

  bool get _configured => _client.isConfigured;

  @override
  void initState() {
    super.initState();
    _query = TextEditingController(text: widget.initialQuery.trim());
    _client = widget.client ??
        (widget.settings != null
            ? OpenSubtitlesClient.fromSettings(widget.settings!)
            : OpenSubtitlesClient());
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _rebuildClient() {
    if (widget.client != null) return;
    _client = widget.settings != null
        ? OpenSubtitlesClient.fromSettings(widget.settings!)
        : OpenSubtitlesClient();
  }

  Future<void> _search() async {
    final String query = _query.text.trim();
    if (query.isEmpty) {
      setState(() => _error = 'Type a title first.');
      return;
    }
    if (!_configured) {
      setState(() => _error = 'Add an OpenSubtitles API key first.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _needsCredentials = false;
      _searched = true;
    });
    try {
      final List<OpenSubtitleResult> results = await _client.search(
        query,
        language: _language,
        year: widget.year,
      );
      if (!mounted) return;
      setState(() {
        _results = results;
        _loading = false;
      });
    } on OpenSubtitlesException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _needsCredentials = error.needsConfiguration;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'OpenSubtitles search failed. Try again.';
        _loading = false;
      });
    }
  }

  Future<void> _download(OpenSubtitleResult result) async {
    if (_downloadingId != null) return;
    setState(() {
      _downloadingId = result.fileId;
      _error = null;
    });
    try {
      final OpenSubtitlePayload payload = await _client.download(result);
      await widget.onDownloaded?.call(payload);
      if (!mounted) return;
      setState(() {
        _downloaded[result.fileId] = payload;
        _downloadingId = null;
      });
    } on OpenSubtitlesException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _needsCredentials = error.needsConfiguration;
        _downloadingId = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'OpenSubtitles download failed. Try another result.';
        _downloadingId = null;
      });
    }
  }

  void _load(OpenSubtitleResult result) {
    final OpenSubtitlePayload? payload = _downloaded[result.fileId];
    if (payload == null) return;
    Navigator.of(context).pop(payload);
  }

  @override
  Widget build(BuildContext context) {
    final double height = MediaQuery.sizeOf(context).height * 0.88;
    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Material(
        key: const ValueKey<String>('opensub-sheet'),
        color: const Color(0xFF121217),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: height,
          child: SafeArea(
            top: false,
            child: Column(
              children: <Widget>[
                const SizedBox(height: 10),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                _header(),
                if (!_configured)
                  Expanded(child: _setup())
                else ...<Widget>[
                  _searchBox(),
                  _filters(),
                  Expanded(child: _body()),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.cloud_download_outlined,
              color: AppColors.accent,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'OpenSubtitles',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Search and load a subtitle from opensubtitles.com',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.58),
                    fontSize: 11.5,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          if (_settings != null)
            IconButton(
              key: const ValueKey<String>('opensub-credentials'),
              tooltip: 'OpenSubtitles credentials',
              onPressed: () => unawaited(_openCredentialsDialog()),
              icon: const Icon(Icons.key_rounded, color: Colors.white54),
            ),
          IconButton(
            key: const ValueKey<String>('opensub-close'),
            tooltip: 'Close',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.close_rounded, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  AppSettingsController? get _settings => widget.settings;

  Future<void> _openCredentialsDialog() async {
    final AppSettingsController? settings = _settings;
    if (settings == null) return;
    final TextEditingController key = TextEditingController(
      text: OpenSubtitlesCredentials.apiKey(settings),
    );
    final TextEditingController user = TextEditingController(
      text: OpenSubtitlesCredentials.username(settings),
    );
    final TextEditingController pass = TextEditingController(
      text: OpenSubtitlesCredentials.password(settings),
    );
    bool obscure = true;
    String? error;
    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF1A1A21),
              title: const Text(
                'OpenSubtitles credentials',
                style: TextStyle(color: Colors.white, fontSize: 17),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'The API key is saved on this device and reused for '
                      'search. A free account is only needed when the '
                      'anonymous download limit is reached.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.55),
                        fontSize: 11.5,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _credentialField(
                      key: const ValueKey<String>('opensub-key-field'),
                      controller: key,
                      label: 'API key',
                    ),
                    const SizedBox(height: 10),
                    _credentialField(
                      key: const ValueKey<String>('opensub-user-field'),
                      controller: user,
                      label: 'Username (optional)',
                    ),
                    const SizedBox(height: 10),
                    _credentialField(
                      key: const ValueKey<String>('opensub-pass-field'),
                      controller: pass,
                      label: 'Password (optional)',
                      obscure: obscure,
                      suffix: IconButton(
                        onPressed: () =>
                            setDialogState(() => obscure = !obscure),
                        icon: Icon(
                          obscure
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 18,
                          color: Colors.white38,
                        ),
                      ),
                    ),
                    if (error != null) ...<Widget>[
                      const SizedBox(height: 10),
                      Text(
                        error!,
                        style: const TextStyle(
                          color: Color(0xFFFF9AA6),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  key: const ValueKey<String>('opensub-save-credentials'),
                  onPressed: () {
                    final String apiKey = key.text.trim();
                    final String username = user.text.trim();
                    final String password = pass.text;
                    if (apiKey.isEmpty &&
                        AppConfig.isPlaceholder(
                          AppConfig.openSubtitlesApiKey,
                        )) {
                      setDialogState(
                        () => error = 'An OpenSubtitles API key is required.',
                      );
                      return;
                    }
                    settings.setPrefString(
                      OpenSubtitlesCredentials.apiKeyPref,
                      apiKey,
                    );
                    settings.setPrefString(
                      OpenSubtitlesCredentials.usernamePref,
                      username,
                    );
                    settings.setPrefString(
                      OpenSubtitlesCredentials.passwordPref,
                      password,
                    );
                    Navigator.of(dialogContext).pop(true);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
    key.dispose();
    user.dispose();
    pass.dispose();
    if (saved != true || !mounted) return;
    setState(() {
      _rebuildClient();
      _results = const <OpenSubtitleResult>[];
      _searched = false;
      _error = null;
      _needsCredentials = false;
      _downloaded.clear();
    });
  }

  Widget _credentialField({
    required Key key,
    required TextEditingController controller,
    required String label,
    bool obscure = false,
    Widget? suffix,
  }) {
    return TextField(
      key: key,
      controller: controller,
      obscureText: obscure,
      style: const TextStyle(color: Colors.white, fontSize: 13),
      cursorColor: AppColors.accent,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          color: Colors.white.withValues(alpha: 0.45),
          fontSize: 12,
        ),
        isDense: true,
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
        suffixIcon: suffix,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _setup() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Row(
                children: <Widget>[
                  Icon(Icons.key_rounded, size: 20, color: AppColors.accent),
                  SizedBox(width: 8),
                  Text(
                    'API key required',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'OpenSubtitles search needs a free API key. Add it once here '
                'and MOVEXA keeps it on this device for every later search.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 16),
              _setupLine(
                '1',
                'Create a free account on opensubtitles.com',
              ),
              _setupLine(
                '2',
                'Copy the API key from your account settings',
              ),
              _setupLine(
                '3',
                'Paste it below — no rebuild needed',
              ),
              _setupLine(
                '4',
                'Optionally add your username and password for downloads',
              ),
              const SizedBox(height: 14),
              if (_settings != null)
                FilledButton.icon(
                  key: const ValueKey<String>('opensub-add-key'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => unawaited(_openCredentialsDialog()),
                  icon: const Icon(Icons.key_rounded, size: 18),
                  label: const Text('Add API key'),
                )
              else
                Text(
                  'Pass OPENSUBTITLES_API_KEY with '
                  '--dart-define-from-file=env/dev.json.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 11.5,
                    height: 1.4,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _setupLine(String number, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              number,
              style: const TextStyle(
                color: AppColors.accent,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.74),
                fontSize: 12,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchBox() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
      child: Row(
        children: <Widget>[
          Expanded(
            child: TextField(
              key: const ValueKey<String>('opensub-query'),
              controller: _query,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => unawaited(_search()),
              style: const TextStyle(color: Colors.white, fontSize: 14),
              cursorColor: AppColors.accent,
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Title',
                hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.35),
                  fontSize: 14,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: Colors.white54,
                ),
                suffixIcon: _query.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear',
                        onPressed: () {
                          _query.clear();
                          setState(() {});
                        },
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: Colors.white38,
                        ),
                      ),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.06),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 13,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: AppColors.accent.withValues(alpha: 0.65),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            key: const ValueKey<String>('opensub-search'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: Colors.white,
              minimumSize: const Size(52, 46),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: _loading ? null : () => unawaited(_search()),
            child: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.arrow_forward_rounded, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _filters() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Row(
        children: <Widget>[
          _languageChip('English', 'en'),
          const SizedBox(width: 8),
          _languageChip('Hindi', 'hi'),
          const Spacer(),
          if (_results.isNotEmpty)
            Text(
              '${_results.length} found',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.4),
                fontSize: 11,
              ),
            ),
        ],
      ),
    );
  }

  Widget _languageChip(String label, String code) {
    final bool selected = _language == code;
    return ChoiceChip(
      key: ValueKey<String>('opensub-language-$code'),
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) {
        setState(() {
          _language = code;
          _results = const <OpenSubtitleResult>[];
          _searched = false;
          _error = null;
        });
      },
      labelStyle: TextStyle(
        color: selected ? Colors.white : Colors.white60,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      selectedColor: AppColors.accent.withValues(alpha: 0.28),
      backgroundColor: Colors.white.withValues(alpha: 0.05),
      side: BorderSide(
        color: selected
            ? AppColors.accent.withValues(alpha: 0.6)
            : Colors.white.withValues(alpha: 0.08),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _body() {
    if (_error != null) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: <Widget>[
          _errorCard(_error!),
          if (_searched) _emptyOrResults(),
        ],
      );
    }
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      );
    }
    if (!_searched) {
      return _hint(
        icon: Icons.search_rounded,
        title: 'Find a subtitle',
        message: 'Search with the title above, or pick English or Hindi.',
      );
    }
    if (_results.isEmpty) {
      return _hint(
        icon: Icons.subtitles_off_outlined,
        title: 'No subtitles found',
        message: 'Try a shorter title or switch the language.',
      );
    }
    return _resultList();
  }

  Widget _emptyOrResults() {
    if (_results.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: _resultList(shrinkWrap: true),
    );
  }

  Widget _resultList({bool shrinkWrap = false}) {
    return ListView.separated(
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      itemCount: _results.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (BuildContext context, int index) {
        final OpenSubtitleResult result = _results[index];
        final bool busy = _downloadingId == result.fileId;
        return _resultTile(result, busy);
      },
    );
  }

  Widget _resultTile(OpenSubtitleResult result, bool busy) {
    final bool downloaded = _downloaded.containsKey(result.fileId);
    final List<String> meta = <String>[
      result.languageLabel,
      if (result.year != null) '${result.year}',
      if (result.season != null && result.episode != null)
        'S${result.season}E${result.episode}',
      if (result.downloads != null) '${result.downloads} downloads',
      if (downloaded) 'Downloaded',
    ];
    return Material(
      color: Colors.white.withValues(alpha: 0.04),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: ValueKey<String>('opensub-result-${result.fileId}'),
        borderRadius: BorderRadius.circular(16),
        onTap: busy
            ? null
            : () {
                if (downloaded) {
                  _load(result);
                } else {
                  unawaited(_download(result));
                }
              },
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.06),
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  result.language.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      result.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      meta.join('  ·  '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.42),
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (busy)
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: AppColors.accent,
                  ),
                )
              else if (downloaded)
                FilledButton.tonal(
                  key: ValueKey<String>('opensub-load-${result.fileId}'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent.withValues(alpha: 0.22),
                    foregroundColor: Colors.white,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    minimumSize: const Size(0, 36),
                  ),
                  onPressed: () => _load(result),
                  child: const Text(
                    'Load',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                const Icon(
                  Icons.download_rounded,
                  size: 22,
                  color: Colors.white54,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorCard(String message) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF3A1720).withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        border:
            Border.all(color: const Color(0xFFE15A6B).withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(Icons.error_outline_rounded,
              size: 18, color: Color(0xFFFF9AA6)),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFFFFC2C9),
                fontSize: 12,
                height: 1.35,
              ),
            ),
          ),
          if (_needsCredentials && _settings != null) ...<Widget>[
            const SizedBox(width: 4),
            TextButton(
              key: const ValueKey<String>('opensub-error-credentials'),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFFFC2C9),
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => unawaited(_openCredentialsDialog()),
              child: const Text(
                'Keys',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _hint({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 34, color: Colors.white24),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.38),
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
