import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_campus/domain/models/app_profile.dart';
import 'package:open_campus/domain/models/media_kind.dart';
import 'package:open_campus/domain/models/post.dart';
import 'package:open_campus/ui/core/theme/app_theme.dart';
import 'package:open_campus/ui/features/feed/views/post_card.dart';

void main() {
  testWidgets(
      'PostCard renders author, campus tag, document card, and passes a11y checks',
      (WidgetTester tester) async {
    final handle = tester.ensureSemantics();
    try {
      var likeTapped = false;
      var commentTapped = false;
      var attachmentTapped = false;
      var bookmarkTapped = false;
      var shareTapped = false;
      var authorTapped = false;

      final post = Post(
        id: 'post-1',
        authorId: 'user-1',
        author: const AppProfile(
          id: 'user-1',
          displayName: 'Priya',
          campusTag: 'CS 2027',
        ),
        caption: 'Uploaded lecture 4 summary PDF for everyone.',
        mediaKind: MediaKind.document,
        mediaUrl: 'https://example.com/lecture4.pdf',
        fileName: 'lecture4.pdf',
        fileSizeBytes: 1536,
        createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
        likeCount: 4,
        commentCount: 2,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          home: Scaffold(
            body: PostCard(
              post: post,
              isOwner: true,
              onAuthorTap: () => authorTapped = true,
              onToggleLike: () => likeTapped = true,
              onOpenComments: () => commentTapped = true,
              onToggleBookmark: () => bookmarkTapped = true,
              onShare: () => shareTapped = true,
              onOpenAttachment: () => attachmentTapped = true,
              onDelete: () {},
            ),
          ),
        ),
      );

      expect(find.text('Priya'), findsOneWidget);
      expect(find.text('CS 2027'), findsOneWidget);
      expect(
        find.text('Uploaded lecture 4 summary PDF for everyone.'),
        findsOneWidget,
      );
      expect(find.text('lecture4.pdf'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.text('Priya'));
      await tester.pump();
      expect(authorTapped, isTrue);

      await tester.tap(find.text('lecture4.pdf'));
      await tester.pump();
      expect(attachmentTapped, isTrue);

      await tester.tap(find.byIcon(Icons.favorite_border_rounded));
      await tester.pump();
      expect(likeTapped, isTrue);

      await tester.tap(find.byIcon(Icons.chat_bubble_outline_rounded));
      await tester.pump();
      expect(commentTapped, isTrue);

      await tester.tap(find.byIcon(Icons.bookmark_border_rounded));
      await tester.pump();
      expect(bookmarkTapped, isTrue);

      await tester.tap(find.byIcon(Icons.ios_share_rounded));
      await tester.pump();
      expect(shareTapped, isTrue);
    } finally {
      handle.dispose();
    }
  });
}
