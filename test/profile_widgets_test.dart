import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_campus/domain/models/app_profile.dart';
import 'package:open_campus/domain/models/media_kind.dart';
import 'package:open_campus/domain/models/post.dart';
import 'package:open_campus/ui/core/theme/app_theme.dart';
import 'package:open_campus/ui/core/utils/count_formatter.dart';
import 'package:open_campus/ui/core/widgets/liquid_glass.dart';
import 'package:open_campus/ui/core/widgets/role_badge.dart';
import 'package:open_campus/ui/features/profile/views/profile_header_widgets.dart';

void main() {
  const sampleProfile = AppProfile(
    id: 'u1',
    displayName: 'Aditya Kumar',
    username: 'a8ityakumar',
    campusTag: 'Design • Visual Arts',
    bio: 'Sharing notes, photography, and studio files.',
    websiteUrl: 'opencampus.app',
  );

  final samplePosts = <Post>[
    Post(
      id: 'p1',
      authorId: 'u1',
      author: sampleProfile,
      caption: 'Architecture brief',
      mediaKind: MediaKind.document,
      fileName: 'Design_Brief.pdf',
      fileSizeBytes: 24000,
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
  ];

  testWidgets(
      'CampusProfileHeroCard, ProfileSegmentBar, and MediaMosaicGrid render cleanly and pass a11y checks',
      (WidgetTester tester) async {
    final handle = tester.ensureSemantics();
    try {
      var editTapped = false;
      var shareTapped = false;
      var followersTapped = false;
      Post? tappedPost;
      var segment = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: LiquidBackground(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      CampusProfileHeroCard(
                        profile: sampleProfile,
                        postCount: 17,
                        followerCount: 187,
                        followingCount: 315,
                        isOwnProfile: true,
                        onTapFollowers: () => followersTapped = true,
                        onPrimaryAction: () => editTapped = true,
                        onSecondaryAction: () => shareTapped = true,
                      ),
                      const SizedBox(height: 12),
                      ProfileSegmentBar(
                        labels: const <String>['Uploads', 'Files & Media', 'Saved'],
                        selectedIndex: segment,
                        onSelect: (i) => setState(() => segment = i),
                      ),
                      const SizedBox(height: 12),
                      MediaMosaicGrid(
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

      expect(find.text('Aditya Kumar'), findsOneWidget);
      expect(find.text('@a8ityakumar'), findsOneWidget);
      expect(find.text('17'), findsOneWidget);
      expect(find.text('187'), findsOneWidget);
      expect(find.text('315'), findsOneWidget);
      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('Share'), findsOneWidget);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.text('Edit Profile'));
      await tester.pump();
      expect(editTapped, isTrue);

      await tester.tap(find.text('Share'));
      await tester.pump();
      expect(shareTapped, isTrue);

      await tester.tap(find.text('187'));
      await tester.pump();
      expect(followersTapped, isTrue);

      await tester.tap(find.text('Files & Media'));
      await tester.pumpAndSettle();
      expect(segment, 1);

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
      'CampusProfileHeroCard renders Follow action without Message in light theme with a11y',
      (WidgetTester tester) async {
    final handle = tester.ensureSemantics();
    try {
      var followed = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: LiquidBackground(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: CampusProfileHeroCard(
                  profile: sampleProfile,
                  postCount: 2,
                  followerCount: 10900,
                  followingCount: 19,
                  isOwnProfile: false,
                  isFollowing: false,
                  onPrimaryAction: () => followed = true,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Follow'), findsOneWidget);
      expect(find.text('Message'), findsNothing);
      expect(find.text('10.9k'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('10.9k'),
          matching: find.byType(InkWell),
        ),
        findsNothing,
      );

      expect(CountFormatter.compact(10900), '10.9k');
      expect(CountFormatter.compact(11000000), '11M');
      expect(CountFormatter.compact(2000000000), '2B');
      expect(CountFormatter.compact(999), '999');

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.text('Follow'));
      await tester.pump();
      expect(followed, isTrue);
    } finally {
      handle.dispose();
    }
  });

  testWidgets(
      'ProfileBannerHeader renders banner, overlapping DP, details, bio bullets, Edit pill, compact counts, and passes a11y checks',
      (WidgetTester tester) async {
    final handle = tester.ensureSemantics();
    try {
      var bannerTapped = false;
      var avatarTapped = false;
      var editTapped = false;
      var followersTapped = false;
      var followingTapped = false;

      const richProfile = AppProfile(
        id: 'u1',
        displayName: 'Aditya',
        username: 'a8ityakumar',
        campusTag: '18, Ghaziabad, ABESIT',
        bio: "I'm a software developer\n• Building OpenCampus\n• Minimal UI",
        role: ProfileRole.owner,
        isVerified: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: LiquidBackground(
              child: ListView(
                children: [
                  ProfileBannerHeader(
                    profile: richProfile,
                    followerCount: 10900,
                    followingCount: 107,
                    isOwnProfile: true,
                    onBannerTap: () => bannerTapped = true,
                    onAvatarTap: () => avatarTapped = true,
                    onPrimaryAction: () => editTapped = true,
                    onTapFollowers: () => followersTapped = true,
                    onTapFollowing: () => followingTapped = true,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Aditya'), findsOneWidget);
      expect(find.byType(RoleBadge), findsNothing);
      expect(find.text('18, Ghaziabad, ABESIT'), findsOneWidget);
      expect(
        find.text(
          "I'm a software developer\n• Building OpenCampus\n• Minimal UI",
        ),
        findsOneWidget,
      );
      expect(find.text('Add banner'), findsOneWidget);
      expect(
        tester
            .getRect(
              find.ancestor(
                of: find.text('Add banner'),
                matching: find.byType(InkWell),
              ),
            )
            .width,
        tester.getSize(find.byType(Scaffold)).width,
      );
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('10.9k'), findsOneWidget);
      expect(find.text('107'), findsOneWidget);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.text('Add banner'));
      await tester.pump();
      expect(bannerTapped, isTrue);

      await tester.tap(find.bySemanticsLabel('Change profile photo'));
      await tester.pump();
      expect(avatarTapped, isTrue);

      await tester.tap(find.text('Edit'));
      await tester.pump();
      expect(editTapped, isTrue);

      await tester.tap(find.text('10.9k'));
      await tester.pump();
      expect(followersTapped, isTrue);

      await tester.tap(find.text('107'));
      await tester.pump();
      expect(followingTapped, isTrue);
    } finally {
      handle.dispose();
    }
  });
}
