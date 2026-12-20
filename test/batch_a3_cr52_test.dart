import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:movexa/core/settings/app_settings.dart';
import 'package:movexa/core/theme/app_theme.dart';
import 'package:movexa/features/comments/comments_section.dart';
import 'package:movexa/features/comments/data/comment_models.dart';
import 'package:movexa/features/comments/data/local_demo_comments_repository.dart';

void main() {
  group('CR-52 repository', () {
    test('one thread per title, count includes replies, pages of two',
        () async {
      final LocalDemoCommentsRepository repo = LocalDemoCommentsRepository();
      final CommentPage first = await repo.fetch('astra-vale');
      expect(first.comments.length, 2);
      expect(first.hasNext, isTrue);
      expect(first.total, 4);
      final CommentPage second = await repo.fetch('astra-vale', page: 2);
      expect(second.comments.length, 1);
      expect(second.hasNext, isFalse);
      final CommentPage other = await repo.fetch('other-title');
      expect(other.total, 4);
      expect(other.comments, isNotEmpty);
    });

    test('Top sorts by likes and Newest by time', () async {
      final LocalDemoCommentsRepository repo = LocalDemoCommentsRepository();
      final CommentPage top = await repo.fetch('t', sort: CommentSort.top);
      expect(top.comments.first.likes,
          greaterThanOrEqualTo(top.comments.last.likes));
      final CommentPage newest =
          await repo.fetch('t', sort: CommentSort.newest);
      expect(
        newest.comments.first.createdAt.isAfter(newest.comments.last.createdAt),
        isTrue,
      );
    });

    test('composer enforces 500 characters and masks profanity', () async {
      final LocalDemoCommentsRepository repo = LocalDemoCommentsRepository();
      await expectLater(
        repo.add(const CommentDraft(titleId: 't', body: '   ')),
        throwsA(isA<CommentException>()),
      );
      await expectLater(
        repo.add(CommentDraft(titleId: 't', body: 'x' * 501)),
        throwsA(isA<CommentException>()),
      );
      final TitleComment posted = await repo.add(
        const CommentDraft(titleId: 't', body: 'This is shit but fine'),
      );
      expect(posted.body, contains('****'));
      expect(posted.body, isNot(contains('shit')));
    });

    test('reply is one level deep and like toggles', () async {
      final LocalDemoCommentsRepository repo = LocalDemoCommentsRepository();
      final CommentPage page = await repo.fetch('t');
      final String parent = page.comments.first.id;
      final TitleComment reply = await repo.add(
        CommentDraft(titleId: 't', body: 'Reply', replyTo: parent),
      );
      expect(reply.id, isNotEmpty);
      final CommentPage after = await repo.fetch('t', sort: CommentSort.newest);
      expect(after.total, 5);
      final int likes = page.comments.first.likes;
      final TitleComment liked = await repo.like('t', parent);
      expect(liked.likes, likes + 1);
      expect(liked.likedByMe, isTrue);
      final TitleComment unliked = await repo.like('t', parent);
      expect(unliked.likes, likes);
      expect(unliked.likedByMe, isFalse);
    });
  });

  group('CR-52 widget', () {
    testWidgets('composer posts, spoiler blurs and report asks a reason',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final AppSettingsController settings = AppSettingsController(prefs);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(light: false, accent: AppColors.accent),
          home: AppSettingsScope(
            settings: settings,
            child: const Scaffold(
              body: SingleChildScrollView(
                child: CommentsSection(titleId: 'astra-vale'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('comments-section')),
          findsOneWidget);
      expect(find.text('Demo comments'), findsOneWidget);
      expect(find.textContaining('Comments · 4'), findsOneWidget);
      expect(find.text('Spoiler — tap to reveal'), findsOneWidget);
      await tester.tap(find.text('Spoiler — tap to reveal'));
      await tester.pumpAndSettle();
      expect(find.textContaining('recontextualises'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey<String>('comments-composer')),
        'A new local comment',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('comments-send')));
      await tester.pumpAndSettle();
      expect(find.textContaining('A new local comment'), findsWidgets);

      await tester.tap(
        find.byKey(ValueKey<String>('comments-report-astra-vale-c3')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Report comment'), findsOneWidget);
      expect(find.text('Spam'), findsOneWidget);
      await tester.tap(find.text('Spam'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Report saved'), findsOneWidget);
    });
  });
}
