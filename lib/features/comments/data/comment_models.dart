enum CommentSort { top, newest }

class TitleComment {
  const TitleComment({
    required this.id,
    required this.titleId,
    required this.author,
    required this.body,
    required this.createdAt,
    this.likes = 0,
    this.likedByMe = false,
    this.spoiler = false,
    this.replies = const <TitleComment>[],
  });

  final String id;
  final String titleId;
  final String author;
  final String body;
  final DateTime createdAt;
  final int likes;
  final bool likedByMe;
  final bool spoiler;
  final List<TitleComment> replies;

  TitleComment copyWith({
    int? likes,
    bool? likedByMe,
    bool? spoiler,
    List<TitleComment>? replies,
  }) {
    return TitleComment(
      id: id,
      titleId: titleId,
      author: author,
      body: body,
      createdAt: createdAt,
      likes: likes ?? this.likes,
      likedByMe: likedByMe ?? this.likedByMe,
      spoiler: spoiler ?? this.spoiler,
      replies: replies ?? this.replies,
    );
  }
}

class CommentPage {
  const CommentPage({
    required this.comments,
    required this.total,
    required this.hasNext,
  });

  final List<TitleComment> comments;
  final int total;
  final bool hasNext;
}

class CommentDraft {
  const CommentDraft({
    required this.titleId,
    required this.body,
    this.spoiler = false,
    this.replyTo,
  });

  final String titleId;
  final String body;
  final bool spoiler;
  final String? replyTo;
}

class CommentException implements Exception {
  const CommentException(this.message);
  final String message;

  @override
  String toString() => 'CommentException: $message';
}
