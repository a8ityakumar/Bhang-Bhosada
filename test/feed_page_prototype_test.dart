import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_campus/data/repositories/auth_repository.dart';
import 'package:open_campus/data/repositories/feed_repository.dart';
import 'package:open_campus/domain/models/activity_notification.dart';
import 'package:open_campus/domain/models/app_profile.dart';
import 'package:open_campus/domain/models/media_kind.dart';
import 'package:open_campus/domain/models/post.dart';
import 'package:open_campus/ui/core/theme/app_theme.dart';
import 'package:open_campus/ui/features/feed/view_models/feed_view_model.dart';
import 'package:open_campus/ui/features/feed/views/feed_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuthRepository extends Fake implements AuthRepository {
  @override
  Stream<AuthState> get authChanges => const Stream<AuthState>.empty();

  @override
  User? get currentUser => null;

  @override
  bool get isSignedIn => false;
}

class _FakeFeedRepository extends Fake implements FeedRepository {
  _FakeFeedRepository(this._posts);

  final List<Post> _posts;

  @override
  Future<List<Post>> getPosts({MediaKind? mediaKind, String? authorId}) async {
    return _posts;
  }

  @override
  Future<List<ActivityNotification>> getNotifications() async {
    return const <ActivityNotification>[];
  }
}

void main() {
  testWidgets(
      'FeedPage prototype renders pitch-black dark mode, All/Images/Documents/Videos underline tabs, and passes a11y checks',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final handle = tester.ensureSemantics();
    try {
      const author = AppProfile(
        id: 'u1',
        displayName: 'Aditya Kumar',
        username: 'a8ityakumar',
      );
      final posts = <Post>[
        Post(
          id: 'p1',
          authorId: 'u1',
          author: author,
          caption: 'Call??',
          mediaKind: MediaKind.document,
          mediaUrl: 'https://example.com/notes.pdf',
          fileName: 'Architecture_Notes.pdf',
          createdAt: DateTime.now().subtract(const Duration(hours: 19)),
          likeCount: 1300000,
          commentCount: 273,
        ),
        Post(
          id: 'p2',
          authorId: 'u1',
          author: author,
          caption: 'Campus reel',
          mediaKind: MediaKind.video,
          mediaUrl: 'https://example.com/tour.mp4',
          fileName: 'tour.mp4',
          createdAt: DateTime.now().subtract(const Duration(hours: 2)),
        ),
      ];

      final feedVm = FeedViewModel(
        feedRepository: _FakeFeedRepository(posts),
        authRepository: _FakeAuthRepository(),
      );
      await feedVm.refresh();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: FeedPage(
            viewModel: feedVm,
            feedRepository: _FakeFeedRepository(posts),
            authRepository: _FakeAuthRepository(),
            onEnsureSignedIn: () async => true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, Colors.black);
      expect(find.text('OpenCampus'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Images'), findsOneWidget);
      expect(find.text('Documents'), findsOneWidget);
      expect(find.text('Videos'), findsOneWidget);
      expect(find.text('@a8ityakumar'), findsNWidgets(2));
      expect(find.text('1.3M'), findsOneWidget);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.text('Documents'));
      await tester.pumpAndSettle();
      expect(find.text('Architecture_Notes.pdf'), findsOneWidget);
      expect(find.text('tour.mp4'), findsNothing);

      await tester.tap(find.text('Videos'));
      await tester.pumpAndSettle();
      expect(find.text('tour.mp4'), findsOneWidget);
      expect(find.text('Architecture_Notes.pdf'), findsNothing);

      feedVm.dispose();
    } finally {
      handle.dispose();
    }
  });
}
