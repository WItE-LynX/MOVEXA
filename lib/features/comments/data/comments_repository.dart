import 'comment_models.dart';

/// Batch A3 CR-52 boundary. The real backend arrives with Batch B accounts and
/// moderation; only [LocalDemoCommentsRepository] exists in this build.
abstract class CommentsRepository {
  Future<CommentPage> fetch(
    String titleId, {
    CommentSort sort = CommentSort.top,
    int page = 1,
  });

  Future<TitleComment> add(CommentDraft draft);

  Future<TitleComment> like(String titleId, String commentId);

  Future<void> report(String titleId, String commentId, String reason);

  bool get isDemo;
}

const int kCommentMaxLength = 500;

const List<String> kProfanity = <String>[
  'damn',
  'hell',
  'shit',
  'fuck',
  'bitch',
  'asshole',
];

/// Local-only profanity filter. Batch B adds the server-side equivalent.
bool containsProfanity(String body) {
  final String lower = body.toLowerCase();
  return kProfanity.any((String word) => lower.contains(word));
}

String maskProfanity(String body) {
  String result = body;
  for (final String word in kProfanity) {
    result = result.replaceAll(
      RegExp(RegExp.escape(word), caseSensitive: false),
      '*' * word.length,
    );
  }
  return result;
}
