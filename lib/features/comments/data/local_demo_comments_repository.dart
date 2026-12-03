import 'comment_models.dart';
import 'comments_repository.dart';

/// Debug/profile-only demo thread. Every title gets its own thread; replies are
/// one level deep. Nothing is sent anywhere and nothing is persisted.
class LocalDemoCommentsRepository implements CommentsRepository {
  LocalDemoCommentsRepository({DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final Map<String, List<TitleComment>> _threads =
      <String, List<TitleComment>>{};
  int _nextId = 1;

  @override
  bool get isDemo => true;

  List<TitleComment> _thread(String titleId) {
    return _threads.putIfAbsent(titleId, () {
      final DateTime now = _clock();
      return <TitleComment>[
        TitleComment(
          id: '$titleId-c1',
          titleId: titleId,
          author: 'Mika',
          body: 'The art direction in the second act is gorgeous. '
              'That rooftop scene lives in my head rent-free.',
          createdAt: now.subtract(const Duration(hours: 5)),
          likes: 24,
          replies: <TitleComment>[
            TitleComment(
              id: '$titleId-c1-r1',
              titleId: titleId,
              author: 'Ren',
              body: 'Same. The colour script does so much with so little.',
              createdAt: now.subtract(const Duration(hours: 4)),
              likes: 6,
            ),
          ],
        ),
        TitleComment(
          id: '$titleId-c2',
          titleId: titleId,
          author: 'Aiko',
          body: 'Spoiler: the ending recontextualises the first episode.',
          createdAt: now.subtract(const Duration(hours: 2)),
          likes: 11,
          spoiler: true,
        ),
        TitleComment(
          id: '$titleId-c3',
          titleId: titleId,
          author: 'Dev',
          body: 'Watched with friends last night. The pacing is tight and '
              'the soundtrack actually gets room to breathe.',
          createdAt: now.subtract(const Duration(minutes: 30)),
          likes: 3,
        ),
      ];
    });
  }

  @override
  Future<CommentPage> fetch(
    String titleId, {
    CommentSort sort = CommentSort.top,
    int page = 1,
  }) async {
    final List<TitleComment> all = List<TitleComment>.of(_thread(titleId));
    if (sort == CommentSort.top) {
      all.sort((TitleComment a, TitleComment b) => b.likes.compareTo(a.likes));
    } else {
      all.sort(
        (TitleComment a, TitleComment b) => b.createdAt.compareTo(a.createdAt),
      );
    }
    const int pageSize = 2;
    final int start = (page - 1) * pageSize;
    final List<TitleComment> slice = start >= all.length
        ? const <TitleComment>[]
        : all.sublist(start, (start + pageSize).clamp(0, all.length));
    return CommentPage(
      comments: slice,
      total: all.fold<int>(
        all.length,
        (int sum, TitleComment comment) => sum + comment.replies.length,
      ),
      hasNext: start + pageSize < all.length,
    );
  }

  @override
  Future<TitleComment> add(CommentDraft draft) async {
    final String body = draft.body.trim();
    if (body.isEmpty) {
      throw const CommentException('Write something first.');
    }
    if (body.length > kCommentMaxLength) {
      throw const CommentException(
        'Comments are limited to $kCommentMaxLength characters.',
      );
    }
    final TitleComment comment = TitleComment(
      id: '${draft.titleId}-local-${_nextId++}',
      titleId: draft.titleId,
      author: 'You',
      body: maskProfanity(body),
      createdAt: _clock(),
      spoiler: draft.spoiler,
    );
    final List<TitleComment> thread = _thread(draft.titleId);
    final String? parent = draft.replyTo;
    if (parent == null) {
      thread.add(comment);
    } else {
      final int index = thread.indexWhere(
        (TitleComment item) => item.id == parent,
      );
      if (index == -1) throw const CommentException('Thread not found.');
      thread[index] = thread[index].copyWith(
        replies: <TitleComment>[...thread[index].replies, comment],
      );
    }
    return comment;
  }

  @override
  Future<TitleComment> like(String titleId, String commentId) async {
    final List<TitleComment> thread = _thread(titleId);
    for (int index = 0; index < thread.length; index++) {
      final TitleComment item = thread[index];
      if (item.id == commentId) {
        final TitleComment next = item.copyWith(
          likes: item.likedByMe ? item.likes - 1 : item.likes + 1,
          likedByMe: !item.likedByMe,
        );
        thread[index] = next;
        return next;
      }
      for (int reply = 0; reply < item.replies.length; reply++) {
        final TitleComment child = item.replies[reply];
        if (child.id != commentId) continue;
        final List<TitleComment> replies = List<TitleComment>.of(item.replies);
        final TitleComment next = child.copyWith(
          likes: child.likedByMe ? child.likes - 1 : child.likes + 1,
          likedByMe: !child.likedByMe,
        );
        replies[reply] = next;
        thread[index] = item.copyWith(replies: replies);
        return next;
      }
    }
    throw const CommentException('Comment not found.');
  }

  @override
  Future<void> report(
    String titleId,
    String commentId,
    String reason,
  ) async {
    // Demo only: no queue exists until Batch B moderation.
  }
}
