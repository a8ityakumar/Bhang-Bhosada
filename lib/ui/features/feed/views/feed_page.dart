import 'package:flutter/material.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/chat_repository.dart';
import '../../../../data/repositories/feed_repository.dart';
import '../../../../data/repositories/profile_repository.dart';
import '../../../../domain/models/media_kind.dart';
import '../../../../domain/models/post.dart';
import '../../../core/utils/post_actions_helper.dart';
import '../../../core/widgets/liquid_glass.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../composer/views/composer_sheet.dart';
import '../../profile/views/author_profile_page.dart';
import '../view_models/feed_view_model.dart';
import 'post_card.dart';
import 'post_detail_sheet.dart';

/// Main liquid-glass social feed screen open to students and everyone.
class FeedPage extends StatelessWidget {
  /// Creates a [FeedPage].
  const FeedPage({
    super.key,
    required this.viewModel,
    required this.feedRepository,
    required this.authRepository,
    required this.onEnsureSignedIn,
    required this.onOpenExplore,
    required this.onOpenProfileTab,
    this.profileRepository,
    this.chatRepository,
  });

  /// Shared view model holding feed state.
  final FeedViewModel viewModel;

  /// Repository supplying feed posts, likes, and comments.
  final FeedRepository feedRepository;

  /// Repository managing user authentication state.
  final AuthRepository authRepository;

  /// Ensures a session exists before protected interactions.
  final Future<bool> Function() onEnsureSignedIn;

  /// Navigates to the Explore tab.
  final VoidCallback onOpenExplore;

  /// Navigates to the Profile tab.
  final VoidCallback onOpenProfileTab;

  /// Optional repository forwarded to author profile screens for follow actions.
  final ProfileRepository? profileRepository;

  /// Optional repository forwarded to author profile screens for direct chats.
  final ChatRepository? chatRepository;

  static const List<MediaKind?> _filters = <MediaKind?>[
    null,
    MediaKind.image,
    MediaKind.video,
    MediaKind.document,
    MediaKind.audio,
    MediaKind.other,
  ];

  Future<void> _openQuickComposer(
    BuildContext context, {
    bool pickPhoto = false,
    bool pickAnyFile = false,
  }) async {
    if (!await onEnsureSignedIn() || !context.mounted) return;
    final created = await ComposerSheet.show(
      context,
      feedRepository: feedRepository,
      initialPickPhoto: pickPhoto,
      initialPickAnyFile: pickAnyFile,
    );
    if (created != null) {
      viewModel.prependPost(created);
    }
  }

  Future<void> _handleLike(BuildContext context, Post post) async {
    if (!await onEnsureSignedIn() || !context.mounted) return;
    try {
      await viewModel.toggleLike(post);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update like.')),
        );
      }
    }
  }

  Future<void> _handleBookmark(BuildContext context, Post post) async {
    if (!await onEnsureSignedIn() || !context.mounted) return;
    try {
      await viewModel.toggleBookmark(post);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update saved state.')),
        );
      }
    }
  }

  Future<void> _confirmDelete(BuildContext context, Post post) async {
    final confirmed = await PostActionsHelper.confirmDelete(context, post);
    if (confirmed && context.mounted) {
      try {
        await viewModel.deletePost(post);
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not delete post.')),
          );
        }
      }
    }
  }

  void _openAuthor(BuildContext context, Post post) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AuthorProfilePage(
          author: post.author,
          feedRepository: feedRepository,
          authRepository: authRepository,
          feedViewModel: viewModel,
          profileRepository: profileRepository,
          chatRepository: chatRepository,
          onEnsureSignedIn: onEnsureSignedIn,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final posts = viewModel.posts;
        return Scaffold(
          backgroundColor: Colors.transparent,
          extendBodyBehindAppBar: true,
          appBar: LiquidGlassAppBar(
            title: Semantics(
              header: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'OpenCampus',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Live',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Search & explore',
                onPressed: onOpenExplore,
                icon: const Icon(Icons.search_rounded),
              ),
              TextButton(
                onPressed:
                    viewModel.isSignedIn ? onOpenProfileTab : onEnsureSignedIn,
                child: Text(viewModel.isSignedIn ? 'Space' : 'Sign In'),
              ),
            ],
          ),
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        LiquidPillChip(
                          icon: Icons.public_rounded,
                          label: 'For You',
                          selected: !viewModel.followingOnly,
                          onTap: () => viewModel.setFollowingOnly(false),
                        ),
                        const SizedBox(width: 8),
                        LiquidPillChip(
                          icon: Icons.people_outline_rounded,
                          label: 'Following',
                          selected: viewModel.followingOnly,
                          onTap: () async {
                            if (!viewModel.isSignedIn &&
                                !await onEnsureSignedIn()) {
                              return;
                            }
                            viewModel.setFollowingOnly(true);
                          },
                        ),
                        const SizedBox(width: 10),
                        for (var i = 0; i < _filters.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          LiquidPillChip(
                            label:
                                _filters[i] == null ? 'All' : _filters[i]!.label,
                            selected: viewModel.selectedFilter == _filters[i],
                            onTap: () => viewModel.setFilter(_filters[i]),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: viewModel.refresh,
                    child: _buildFeedBody(context, theme, posts),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuickShareBar(BuildContext context, ThemeData theme) {
    final userName = authRepository.currentUser?.email ?? 'You';
    return LiquidGlassSurface(
      borderRadius: 22,
      blurSigma: 18,
      onTap: () => _openQuickComposer(context),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          UserAvatar(
            name: userName,
            radius: 17,
            decorative: true,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Drop notes, a photo, video, or any file...',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Upload photo',
            onPressed: () => _openQuickComposer(context, pickPhoto: true),
            icon: const Icon(Icons.image_outlined, size: 20),
          ),
          IconButton(
            tooltip: 'Upload any file',
            onPressed: () => _openQuickComposer(context, pickAnyFile: true),
            icon: const Icon(Icons.attach_file_rounded, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedBody(
    BuildContext context,
    ThemeData theme,
    List<Post> posts,
  ) {
    if (viewModel.isLoading && viewModel.allPosts.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(semanticsLabel: 'Loading feed'),
      );
    }

    if (viewModel.errorMessage != null && viewModel.allPosts.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 80),
          Icon(
            Icons.cloud_off_rounded,
            size: 40,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Semantics(
            container: true,
            liveRegion: true,
            child: Text(
              viewModel.errorMessage!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: OutlinedButton(
              onPressed: viewModel.refresh,
              child: const Text('Retry'),
            ),
          ),
        ],
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 118),
          children: [
            _buildQuickShareBar(context, theme),
            const SizedBox(height: 14),
            if (posts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: LiquidGlassSurface(
                  borderRadius: 22,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 36,
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.upload_file_rounded,
                        size: 42,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 12),
                      Semantics(
                        header: true,
                        child: Text(
                          'Nothing here yet',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        viewModel.followingOnly
                            ? 'Follow creators from the feed or Search to see their uploads here.'
                            : 'Tap the composer bar above or + in the dock to upload anything.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (viewModel.followingOnly) ...[
                        const SizedBox(height: 14),
                        OutlinedButton(
                          onPressed: () => viewModel.setFollowingOnly(false),
                          child: const Text('Switch to For You'),
                        ),
                      ],
                    ],
                  ),
                ),
              )
            else
              for (var i = 0; i < posts.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                PostCard(
                  post: posts[i],
                  isOwner: viewModel.currentUserId == posts[i].authorId,
                  onAuthorTap: () => _openAuthor(context, posts[i]),
                  onToggleLike: () => _handleLike(context, posts[i]),
                  onToggleBookmark: () => _handleBookmark(context, posts[i]),
                  onShare: () =>
                      PostActionsHelper.sharePost(context, posts[i]),
                  onOpenAttachment: () =>
                      PostActionsHelper.openAttachment(context, posts[i]),
                  onDelete: () => _confirmDelete(context, posts[i]),
                  onOpenComments: () => PostDetailSheet.show(
                    context,
                    post: posts[i],
                    feedRepository: feedRepository,
                    authRepository: authRepository,
                    onCommentCountDelta: (delta) =>
                        viewModel.incrementCommentCount(posts[i].id, delta),
                  ),
                ),
              ],
          ],
        ),
      ),
    );
  }
}
