import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/state_views.dart';
import 'data/comment_models.dart';
import 'data/comments_repository.dart';
import 'data/local_demo_comments_repository.dart';

/// CR-52: one comments thread per title. Demo data exists only in debug and
/// profile builds; release shows the designed "Comments open soon" state.
class CommentsSection extends StatefulWidget {
  const CommentsSection({
    super.key,
    required this.titleId,
    this.repository,
  });

  final String titleId;
  final CommentsRepository? repository;

  bool get demoAllowed => kDebugMode || kProfileMode;

  @override
  State<CommentsSection> createState() => _CommentsSectionState();
}

class _CommentsSectionState extends State<CommentsSection> {
  late final CommentsRepository _repository = widget.repository ??
      LocalDemoCommentsRepository();
  final TextEditingController _composer = TextEditingController();
  final FocusNode _focus = FocusNode();
  final Set<String> _revealed = <String>{};

  CommentSort _sort = CommentSort.top;
  List<TitleComment> _comments = <TitleComment>[];
  int _total = 0;
  int _page = 1;
  bool _hasNext = false;
  bool _loading = true;
  bool _sending = false;
  bool _spoiler = false;
  String? _error;
  String? _replyTo;
  String? _notice;

  @override
  void initState() {
    super.initState();
    if (widget.demoAllowed) _load();
  }

  @override
  void dispose() {
    _composer.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _load({bool append = false}) async {
    if (!append) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final CommentPage page = await _repository.fetch(
        widget.titleId,
        sort: _sort,
        page: append ? _page + 1 : 1,
      );
      if (!mounted) return;
      setState(() {
        _comments = append
            ? <TitleComment>[..._comments, ...page.comments]
            : page.comments;
        _total = page.total;
        _hasNext = page.hasNext;
        _page = append ? _page + 1 : 1;
        _loading = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Comments could not load. Try again.';
      });
    }
  }

  Future<void> _send() async {
    final String body = _composer.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final bool filtered = containsProfanity(body);
      await _repository.add(
        CommentDraft(
          titleId: widget.titleId,
          body: body,
          spoiler: _spoiler,
          replyTo: _replyTo,
        ),
      );
      if (!mounted) return;
      _composer.clear();
      setState(() {
        _sending = false;
        _spoiler = false;
        _replyTo = null;
        _sort = CommentSort.newest;
        _notice = filtered ? 'Some words were filtered.' : null;
      });
      await _load();
    } on CommentException catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _notice = error.message;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _notice = 'Comment could not be posted. Try again.';
      });
    }
  }

  Future<void> _like(TitleComment comment) async {
    try {
      await _repository.like(widget.titleId, comment.id);
      if (!mounted) return;
      await _load();
    } on Object {
      // Demo repository never reaches this; keep the list stable if it does.
    }
  }

  Future<void> _report(TitleComment comment) async {
    final String? reason = await showDialog<String>(
      context: context,
      builder: (BuildContext context) => SimpleDialog(
        title: const Text('Report comment'),
        children: <Widget>[
          for (final String reason in const <String>[
            'Spam',
            'Abuse',
            'Spoiler',
            'Other',
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(reason),
              child: Text(reason),
            ),
        ],
      ),
    );
    if (reason == null || !mounted) return;
    await _repository.report(widget.titleId, comment.id, reason);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Report saved for Batch B moderation.')),
    );
  }

  void _copy(TitleComment comment) {
    Clipboard.setData(ClipboardData(text: comment.body));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Comment copied.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    final AppSettingsController settings = AppSettingsScope.of(context);
    if (settings.profileKidsMode) return const SizedBox.shrink();
    if (!widget.demoAllowed) return const _CommentsOpenSoon();
    return Container(
      key: const ValueKey<String>('comments-section'),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: palette.divider),
      ),
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text('Comments · $_total', style: AppText.railTitle),
              ),
              const _DemoBadge(),
              const SizedBox(width: AppSpacing.x2),
              PopupMenuButton<CommentSort>(
                key: const ValueKey<String>('comments-sort'),
                initialValue: _sort,
                onSelected: (CommentSort sort) {
                  setState(() => _sort = sort);
                  _load();
                },
                itemBuilder: (BuildContext context) =>
                    <PopupMenuEntry<CommentSort>>[
                  const PopupMenuItem<CommentSort>(
                    value: CommentSort.top,
                    child: Text('Top'),
                  ),
                  const PopupMenuItem<CommentSort>(
                    value: CommentSort.newest,
                    child: Text('Newest'),
                  ),
                ],
                child: Text(
                  _sort == CommentSort.top ? 'Top' : 'Newest',
                  style: AppText.pill,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x3),
          _composerBox(palette),
          if (_notice != null) ...<Widget>[
            const SizedBox(height: AppSpacing.x2),
            Text(
              _notice!,
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
          ],
          const SizedBox(height: AppSpacing.x3),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.x5),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            AppEmptyView(
              icon: Icons.error_outline_rounded,
              title: 'Comments unavailable',
              message: _error!,
              actionLabel: 'Retry',
              onAction: _load,
            )
          else if (_comments.isEmpty)
            const AppEmptyView(
              icon: Icons.forum_outlined,
              title: 'No comments yet',
              message: 'Be the first to start the thread for this title.',
            )
          else
            for (final TitleComment comment in _comments) ...<Widget>[
              _card(comment, palette),
              if (_hasNext && comment == _comments.last)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    key: const ValueKey<String>('comments-more'),
                    onPressed: () => _load(append: true),
                    child: const Text('Load more'),
                  ),
                ),
            ],
        ],
      ),
    );
  }

  Widget _composerBox(AppPalette palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (_replyTo != null)
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Replying to a comment',
                  style: AppText.caption.copyWith(color: palette.textTertiary),
                ),
              ),
              IconButton(
                tooltip: 'Cancel reply',
                onPressed: () => setState(() => _replyTo = null),
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
            ],
          ),
        TextField(
          key: const ValueKey<String>('comments-composer'),
          controller: _composer,
          focusNode: _focus,
          maxLength: kCommentMaxLength,
          maxLines: 4,
          minLines: 2,
          decoration: const InputDecoration(
            hintText: 'Add a comment',
            counterText: '',
          ),
          onChanged: (_) => setState(() {}),
        ),
        Row(
          children: <Widget>[
            Text(
              '${_composer.text.characters.length}/$kCommentMaxLength',
              style: AppText.caption.copyWith(color: palette.textTertiary),
            ),
            const Spacer(),
            FilterChip(
              key: const ValueKey<String>('comments-spoiler'),
              label: const Text('Spoiler'),
              selected: _spoiler,
              onSelected: (bool value) => setState(() => _spoiler = value),
            ),
            const SizedBox(width: AppSpacing.x2),
            FilledButton(
              key: const ValueKey<String>('comments-send'),
              onPressed: _composer.text.trim().isEmpty || _sending
                  ? null
                  : _send,
              child: Text(_sending ? 'Posting…' : 'Post'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _card(TitleComment comment, AppPalette palette) {
    final bool revealed = _revealed.contains(comment.id);
    final Widget body = comment.spoiler && !revealed
        ? InkWell(
            key: ValueKey<String>('comments-reveal-${comment.id}'),
            onTap: () => setState(() => _revealed.add(comment.id)),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.x3),
              decoration: BoxDecoration(
                color: palette.surface2,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: const Text('Spoiler — tap to reveal'),
            ),
          )
        : Text(comment.body, style: AppText.rowSubtitle);
    return Container(
      key: ValueKey<String>('comments-card-${comment.id}'),
      margin: const EdgeInsets.only(bottom: AppSpacing.x3),
      padding: const EdgeInsets.all(AppSpacing.x3),
      decoration: BoxDecoration(
        color: palette.surface2,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 14,
                backgroundColor: palette.accent.withValues(alpha: 0.24),
                child: Text(
                  comment.author.isEmpty
                      ? '?'
                      : comment.author.substring(0, 1).toUpperCase(),
                  style: AppText.caption,
                ),
              ),
              const SizedBox(width: AppSpacing.x2),
              Text(comment.author, style: AppText.listTitle),
              const Spacer(),
              Text(
                _relative(comment.createdAt),
                style: AppText.caption.copyWith(color: palette.textTertiary),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.x2),
          body,
          const SizedBox(height: AppSpacing.x2),
          Wrap(
            spacing: AppSpacing.x2,
            children: <Widget>[
              TextButton.icon(
                key: ValueKey<String>('comments-like-${comment.id}'),
                onPressed: () => _like(comment),
                icon: Icon(
                  comment.likedByMe
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: 16,
                ),
                label: Text('${comment.likes}'),
              ),
              TextButton(
                key: ValueKey<String>('comments-reply-${comment.id}'),
                onPressed: () {
                  setState(() => _replyTo = comment.id);
                  _focus.requestFocus();
                },
                child: const Text('Reply'),
              ),
              TextButton.icon(
                key: ValueKey<String>('comments-copy-${comment.id}'),
                onPressed: () => _copy(comment),
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: const Text('Copy'),
              ),
              TextButton.icon(
                key: ValueKey<String>('comments-report-${comment.id}'),
                onPressed: () => _report(comment),
                icon: const Icon(Icons.flag_outlined, size: 16),
                label: const Text('Report'),
              ),
            ],
          ),
          for (final TitleComment reply in comment.replies)
            Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.x4,
                top: AppSpacing.x2,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.subdirectory_arrow_right_rounded,
                    size: 16,
                    color: palette.textTertiary,
                  ),
                  const SizedBox(width: AppSpacing.x2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          reply.author,
                          style: AppText.caption.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                        Text(reply.body, style: AppText.rowSubtitle),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _relative(DateTime time) {
    final Duration difference = DateTime.now().difference(time);
    if (difference.inMinutes < 1) return 'now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m';
    if (difference.inHours < 24) return '${difference.inHours}h';
    return '${difference.inDays}d';
  }
}

class _DemoBadge extends StatelessWidget {
  const _DemoBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.glassStrong,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text('Demo comments', style: AppText.overline),
    );
  }
}

class _CommentsOpenSoon extends StatelessWidget {
  const _CommentsOpenSoon();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey<String>('comments-open-soon'),
      decoration: BoxDecoration(
        color: AppPalette.of(context).surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppPalette.of(context).divider),
      ),
      padding: const EdgeInsets.all(AppSpacing.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Comments', style: AppText.railTitle),
          const SizedBox(height: AppSpacing.x2),
          const Text(
            'Comments open soon. Sign in when accounts arrive to join the '
            'conversation.',
          ),
          const SizedBox(height: AppSpacing.x3),
          TextField(
            enabled: false,
            decoration: const InputDecoration(hintText: 'Coming with accounts'),
          ),
        ],
      ),
    );
  }
}
