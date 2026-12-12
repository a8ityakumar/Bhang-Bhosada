import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_campus/domain/models/app_profile.dart';
import 'package:open_campus/domain/models/media_kind.dart';
import 'package:open_campus/domain/models/post.dart';
import 'package:open_campus/ui/core/theme/app_theme.dart';
import 'package:open_campus/ui/core/widgets/liquid_glass.dart';
import 'package:open_campus/ui/features/profile/views/instagram_profile_widgets.dart';

void main() {
  const sampleProfile = AppProfile(
    id: 'u1',
    displayName: 'Aditya Kumar',
    username: 'a8ityakumar',
    campusTag: 'Design • Visual Arts',
    bio: 'graphic designer • visual artist',
    statusNote: 'Note...',
    websiteUrl: 'sptfy.in/d7I4',
  );

  final samplePosts = <Post>[
    Post(
      id: 'p1',
      authorId: 'u1',
      author: sampleProfile,
      caption: 'Sunset water reflections',
      mediaKind: MediaKind.document,
      fileName: 'Design_Brief.pdf',
      createdAt: DateTime(2026, 12, 12),
    ),
    Post(
      id: 'p2',
      authorId: 'u1',
      author: sampleProfile,
      caption: 'Acoustic sketch',
      mediaKind: MediaKind.audio,
      fileName: 'Track_01.mp3',
      createdAt: DateTime(2026, 12, 12),
    ),
    Post(
      id: 'p3',
      authorId: 'u1',
      author: sampleProfile,
      caption: 'Campus study note',
      mediaKind: MediaKind.text,
      createdAt: DateTime(2026, 12, 12),
    ),
  ];

  testWidgets(
      'Instagram profile widgets render stats, note bubble, highlights, tabs, grid, and pass a11y checks',
      (WidgetTester tester) async {
    final handle = tester.ensureSemantics();
    try {
      var noteTapped = false;
      var editTapped = false;
      var shareTapped = false;
      var followersTapped = false;
      Post? tappedPost;
      var selectedTab = 0;
      MediaKind? selectedHighlight;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: LiquidBackground(
                  child: ListView(
                    children: [
                      InstagramProfileHeader(
                        profile: sampleProfile,
                        postCount: 17,
                        followerCount: 187,
                        followingCount: 315,
                        isOwnProfile: true,
                        onTapStatusNote: () => noteTapped = true,
                        onTapFollowers: () => followersTapped = true,
                        onPrimaryAction: () => editTapped = true,
                        onSecondaryAction: () => shareTapped = true,
                      ),
                      InstagramHighlightsStrip(
                        posts: samplePosts,
                        selectedFilter: selectedHighlight,
                        onSelectFilter: (kind) =>
                            setState(() => selectedHighlight = kind),
                        showNewAction: true,
                      ),
                      InstagramIconTabBar(
                        tabs: const <ProfileTabDescriptor>[
                          ProfileTabDescriptor(
                            icon: Icons.grid_on_rounded,
                            label: 'Posts grid',
                          ),
                          ProfileTabDescriptor(
                            icon: Icons.play_circle_outline_rounded,
                            label: 'Videos',
                          ),
                        ],
                        selectedIndex: selectedTab,
                        onSelect: (i) => setState(() => selectedTab = i),
                      ),
                      InstagramMediaGrid(
                        posts: samplePosts,
                        onTapPost: (post) => tappedPost = post,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );

      expect(find.text('@a8ityakumar'), findsOneWidget);
      expect(find.text('Aditya Kumar'), findsOneWidget);
      expect(find.text('Note...'), findsOneWidget);
      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('Share Profile'), findsOneWidget);
      expect(find.text('Design_Brief.pdf'), findsOneWidget);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.text('Note...'));
      await tester.pump();
      expect(noteTapped, isTrue);

      await tester.tap(find.text('Edit Profile'));
      await tester.pump();
      expect(editTapped, isTrue);

      await tester.tap(find.text('Share Profile'));
      await tester.pump();
      expect(shareTapped, isTrue);

      await tester.tap(find.bySemanticsLabel('187 followers'));
      await tester.pump();
      expect(followersTapped, isTrue);

      await tester.drag(find.byType(ListView).first, const Offset(0, -180));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Design_Brief.pdf'));
      await tester.pump();
      expect(tappedPost?.id, 'p1');
    } finally {
      handle.dispose();
    }
  });

  testWidgets(
      'InstagramProfileHeader renders Follow and Message actions for other profiles',
      (WidgetTester tester) async {
    final handle = tester.ensureSemantics();
    try {
      var followed = false;
      var messaged = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: LiquidBackground(
              child: InstagramProfileHeader(
                profile: sampleProfile,
                postCount: 3,
                followerCount: 42,
                followingCount: 19,
                isOwnProfile: false,
                isFollowing: false,
                onPrimaryAction: () => followed = true,
                onSecondaryAction: () => messaged = true,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Follow'), findsOneWidget);
      expect(find.text('Message'), findsOneWidget);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.text('Follow'));
      await tester.pump();
      expect(followed, isTrue);

      await tester.tap(find.text('Message'));
      await tester.pump();
      expect(messaged, isTrue);
    } finally {
      handle.dispose();
    }
  });
}
