import 'package:flutter/material.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/feed_repository.dart';
import '../../../../domain/models/app_profile.dart';
import '../../../../domain/models/post.dart';
import '../../../core/utils/post_actions_helper.dart';
import '../../../core/widgets/liquid_glass.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../feed/view_models/feed_view_model.dart';
import '../../feed/views/post_card.dart';
import '../../feed/views/post_detail_sheet.dart';

/// Public profile screen showing any member's bio, campus tag, and uploads.
class AuthorProfilePage extends StatelessWidget {
  /// Creates an [AuthorProfilePage].
  const AuthorProfilePage({
    super.key,
    required this.author,
    required this.feedRepository,
    required this.authRepository,
    required this.feedViewModel,
    required this.onEnsureSignedIn,
  });

  /// Profile of the member being viewed.
  final AppProfile author;

  /// Repository used to load comments.
  final FeedRepository feedRepository;

  /// Repository used for auth state.
  final AuthRepository authRepository;

  /// Shared feed view model supplying live post state and actions.
  final FeedViewModel feedViewModel;

  /// Prompts sign-in when needed for likes/bookmarks.
  final Future<bool> Function() onEnsureSignedIn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: feedViewModel,
      builder: (context, _) {
        final authorPosts = feedViewModel.allPosts
            .where((post) => post.authorId == author.id)
            .toList(growable: false);

        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: LiquidGlassAppBar(
            title: Semantics(
              header: true,
              child: Text(
                author.primaryLabel,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          body: LiquidBackground(
            child: SafeArea(
              bottom: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                    children: [
                      LiquidGlassSurface(
                        borderRadius: 22,
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                UserAvatar(
                                  name: author.primaryLabel,
                                  avatarUrl: author.avatarUrl,
                                  radius: 32,
                                  decorative: true,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        author.primaryLabel,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if (author.username != null &&
                                          author.username!.trim().isNotEmpty)
                                        Text(
                                          '@${author.username}',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: theme
                                                .colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      if (author.campusTag.trim().isNotEmpty)
                                        ...[
                                          const SizedBox(height: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: theme.colorScheme
                                                  .surfaceContainerHighest,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              author.campusTag.trim(),
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (author.bio.trim().isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(
                                author.bio.trim(),
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                            const SizedBox(height: 12),
                            Text(
                              '${authorPosts.length} ${authorPosts.length == 1 ? 'upload' : 'uploads'}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      for (var i = 0; i < authorPosts.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12),
                        _buildCard(context, authorPosts[i]),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCard(BuildContext context, Post post) {
    return PostCard(
      post: post,
      isOwner: feedViewModel.currentUserId == post.authorId,
      onToggleLike: () async {
        if (!await onEnsureSignedIn()) return;
        await feedViewModel.toggleLike(post);
      },
      onToggleBookmark: () async {
        if (!await onEnsureSignedIn()) return;
        await feedViewModel.toggleBookmark(post);
      },
      onShare: () => PostActionsHelper.sharePost(context, post),
      onOpenAttachment: () => PostActionsHelper.openAttachment(context, post),
      onDelete: () async {
        final ok = await PostActionsHelper.confirmDelete(context, post);
        if (ok) await feedViewModel.deletePost(post);
      },
      onOpenComments: () => PostDetailSheet.show(
        context,
        post: post,
        feedRepository: feedRepository,
        authRepository: authRepository,
        onCommentCountDelta: (delta) =>
            feedViewModel.incrementCommentCount(post.id, delta),
      ),
    );
  }
}
