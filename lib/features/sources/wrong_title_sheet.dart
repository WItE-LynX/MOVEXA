import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/ui/artwork.dart';
import '../sources/extension_host.dart';
import '../sources/source_auto_resolve.dart';
import '../sources/source_models.dart';
import '../sources/source_picker_sheet.dart';

/// Zangetsu-style “Wrong title?” correction.
///
/// Searches one installed source with the title (and, when that finds nothing,
/// its metadata aliases), then keeps the result the user picks as this title's
/// pinned match. The sheet changes the source on its own without touching the
/// app-wide source selection.
Future<SourceAutoMatch?> showWrongTitleSheet(
  BuildContext context, {
  required SourceAutoResolver resolver,
  required SourceResolveRequest request,
  required SourceEntry source,
  String? initialQuery,
}) {
  final AppPalette palette = AppPalette.of(context);
  return showModalBottomSheet<SourceAutoMatch>(
    context: context,
    isScrollControlled: true,
    backgroundColor: palette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius:
          BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
    ),
    builder: (BuildContext context) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.82,
            child: _WrongTitleSheet(
              resolver: resolver,
              request: request,
              source: source,
              initialQuery: initialQuery ?? request.title,
            ),
          ),
        ),
      );
    },
  );
}

class _WrongTitleSheet extends StatefulWidget {
  const _WrongTitleSheet({
    required this.resolver,
    required this.request,
    required this.source,
    required this.initialQuery,
  });

  final SourceAutoResolver resolver;
  final SourceResolveRequest request;
  final SourceEntry source;
  final String initialQuery;

  @override
  State<_WrongTitleSheet> createState() => _WrongTitleSheetState();
}

class _WrongTitleSheetState extends State<_WrongTitleSheet> {
  late final List<SourceEntry> _sources =
      widget.resolver.wrongTitleCandidates(widget.request.kind);
  late SourceEntry _source = _pickable(widget.source);
  late final TextEditingController _query = TextEditingController(
    text: widget.initialQuery,
  );

  List<ExtensionSearchResult> _results = const <ExtensionSearchResult>[];
  bool _loading = true;
  String _activeQuery = '';
  String? _pickingUrl;
  String? _error;
  int _generation = 0;

  SourceEntry _pickable(SourceEntry source) {
    for (final SourceEntry entry in _sources) {
      if (entry.id == source.id) return entry;
    }
    return _sources.isEmpty ? source : _sources.first;
  }

  List<String> get _aliases => <String>[
        for (final String title in widget.request.queries)
          if (normalizedTitleKey(title) !=
              normalizedTitleKey(widget.initialQuery))
            title,
      ];

  @override
  void initState() {
    super.initState();
    _search(widget.initialQuery);
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search(String raw, {bool retryAliases = true}) async {
    final String text = raw.trim();
    if (text.isEmpty) return;
    final int generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
      _activeQuery = text;
      _pickingUrl = null;
      _results = const <ExtensionSearchResult>[];
    });
    List<ExtensionSearchResult> results =
        await widget.resolver.searchSource(_source, text);
    if (!mounted || generation != _generation) return;

    if (results.isEmpty && retryAliases) {
      for (final String alias in _aliases.take(2)) {
        final List<ExtensionSearchResult> more =
            await widget.resolver.searchSource(_source, alias);
        if (!mounted || generation != _generation) return;
        if (more.isNotEmpty) {
          results = more;
          _activeQuery = alias;
          break;
        }
      }
    }
    setState(() {
      _loading = false;
      _results = results;
    });
  }

  Future<void> _changeSource() async {
    final SourcePickerResult? picked = await showSourcePickerSheet(
      context,
      sources: _sources,
      pinnedSourceId: _source.id,
      includeAuto: false,
      title: 'Search this source',
      library: widget.resolver.library,
    );
    if (picked == null || picked.isAuto || !mounted) return;
    SourceEntry? next;
    for (final SourceEntry source in _sources) {
      if (source.id == picked.sourceId) {
        next = source;
        break;
      }
    }
    if (next == null || next.id == _source.id) return;
    final SourceEntry selected = next;
    setState(() => _source = selected);
    await _search(_activeQuery.isEmpty ? _query.text : _activeQuery);
  }

  Future<void> _pick(ExtensionSearchResult result) async {
    if (_pickingUrl != null) return;
    setState(() {
      _pickingUrl = result.url;
      _error = null;
    });
    final SourceAutoMatch? match = await widget.resolver.chooseResult(
      _source,
      result,
      query: _activeQuery,
      // Keep the metadata title so the poster badge and detail language menu
      // can find this source's audio even when the extension spells the title
      // differently.
      titleId: widget.request.title,
    );
    if (!mounted) return;
    if (match == null) {
      setState(() {
        _pickingUrl = null;
        _error = 'Could not load this result. Pick another one or change '
            'source.';
      });
      return;
    }
    Navigator.of(context).pop(match);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final String? pinnedUrl =
        widget.resolver.pinnedMatch(widget.request)?.result.url;
    return Column(
      key: const ValueKey<String>('wrong-title-sheet'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: AppSpacing.x2),
        Center(
          child: Container(
            width: AppSizes.sheetGrabberWidth,
            height: AppSizes.sheetGrabberHeight,
            decoration: BoxDecoration(
              color: palette.textTertiary.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.x4,
            AppSpacing.x3,
            AppSpacing.x2,
            AppSpacing.x1,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Which one is it?',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.headline,
                ),
              ),
              const SizedBox(width: AppSpacing.x2),
              InkWell(
                key: const ValueKey<String>('wrong-title-source'),
                onTap: _changeSource,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 160),
                  padding: const EdgeInsets.fromLTRB(10, 5, 6, 5),
                  decoration: BoxDecoration(
                    color: palette.surface2,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: palette.divider),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          'Searching ${_source.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.caption.copyWith(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: palette.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.x4,
            0,
            AppSpacing.x4,
            AppSpacing.x2,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: palette.surface2,
              borderRadius: BorderRadius.circular(26),
            ),
            child: Row(
              children: <Widget>[
                const SizedBox(width: AppSpacing.x3),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    FocusScope.of(context).unfocus();
                    _search(_query.text);
                  },
                  child: Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: palette.textTertiary,
                  ),
                ),
                const SizedBox(width: AppSpacing.x2),
                Expanded(
                  child: TextField(
                    key: const ValueKey<String>('wrong-title-search'),
                    controller: _query,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _search,
                    style: AppText.body.copyWith(color: palette.textPrimary),
                    cursorColor: palette.accent,
                    decoration: InputDecoration(
                      hintText: 'Search ${_source.name}',
                      hintStyle: AppText.body.copyWith(
                        color: palette.textTertiary,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),
                if (_query.text.isNotEmpty)
                  IconButton(
                    tooltip: 'Clear',
                    onPressed: () => setState(_query.clear),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: palette.textTertiary,
                    ),
                  )
                else
                  const SizedBox(width: AppSpacing.x3),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.x4,
            0,
            AppSpacing.x4,
            AppSpacing.x2,
          ),
          child: Text(
            _loading
                ? 'Searching: $_activeQuery'
                : '${_results.length} result${_results.length == 1 ? '' : 's'}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption.copyWith(color: palette.textTertiary),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.x4,
              0,
              AppSpacing.x4,
              AppSpacing.x2,
            ),
            child: Text(
              _error!,
              style: AppText.caption.copyWith(color: palette.danger),
            ),
          ),
        const Divider(height: 1),
        Expanded(
          child: _loading
              ? Center(
                  child: CircularProgressIndicator(color: palette.accent),
                )
              : _results.isEmpty
                  ? _EmptyResults(
                      sourceName: _source.name,
                      onChangeSource: _changeSource,
                    )
                  : LayoutBuilder(
                      builder: (
                        BuildContext context,
                        BoxConstraints constraints,
                      ) {
                        const double horizontal =
                            AppSpacing.x4 * 2 + AppSpacing.x3 * 2;
                        final double tileWidth =
                            (constraints.maxWidth - horizontal) / 3;
                        return GridView.builder(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.x4,
                            AppSpacing.x2,
                            AppSpacing.x4,
                            AppSpacing.x5,
                          ),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: AppSpacing.x4,
                            crossAxisSpacing: AppSpacing.x3,
                            mainAxisExtent: tileWidth * 1.5 + 46,
                          ),
                          itemCount: _results.length,
                          itemBuilder: (BuildContext context, int index) {
                            final ExtensionSearchResult result =
                                _results[index];
                            final bool current =
                                pinnedUrl != null && pinnedUrl == result.url;
                            return _ResultTile(
                              key: ValueKey<String>(
                                'wrong-title-result-$index',
                              ),
                              result: result,
                              current: current,
                              busy: _pickingUrl == result.url,
                              onTap: () => _pick(result),
                            );
                          },
                        );
                      },
                    ),
        ),
      ],
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({
    super.key,
    required this.result,
    required this.current,
    required this.busy,
    required this.onTap,
  });

  final ExtensionSearchResult result;
  final bool current;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return InkWell(
      onTap: busy ? null : onTap,
      borderRadius: BorderRadius.circular(AppRadius.small),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.small),
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Artwork(
                    artIndex: result.name.hashCode.abs() % 12,
                    seed: result.name,
                    imageUrl: result.posterUrl,
                    imageCacheWidth: 320,
                    glyphSize: 28,
                    glyphOpacity: 0.22,
                  ),
                  if (current)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 7,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.82),
                            borderRadius:
                                BorderRadius.circular(AppRadius.badge),
                          ),
                          child: Text(
                            'CURRENT',
                            style: AppText.badge.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (busy)
                    ColoredBox(
                      color: Colors.black.withValues(alpha: 0.55),
                      child: Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: palette.accent,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            result.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption.copyWith(
              color: current ? palette.accent : palette.textPrimary,
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyResults extends StatelessWidget {
  const _EmptyResults({
    required this.sourceName,
    required this.onChangeSource,
  });

  final String sourceName;
  final VoidCallback onChangeSource;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.x6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.search_off_rounded,
              size: 40,
              color: palette.textTertiary,
            ),
            const SizedBox(height: AppSpacing.x3),
            Text(
              'This source may not carry it.',
              textAlign: TextAlign.center,
              style: AppText.rowLabel,
            ),
            const SizedBox(height: AppSpacing.x1),
            Text(
              'Try a different spelling, or search another source.',
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
            const SizedBox(height: AppSpacing.x4),
            OutlinedButton.icon(
              onPressed: onChangeSource,
              icon: const Icon(Icons.dns_rounded, size: 18),
              label: Text('Change source'),
            ),
          ],
        ),
      ),
    );
  }
}
