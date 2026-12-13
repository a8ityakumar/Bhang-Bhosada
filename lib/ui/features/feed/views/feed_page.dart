import 'package:flutter/material.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/feed_repository.dart';
import '../../../../data/repositories/profile_repository.dart';
import '../../../../domain/models/media_kind.dart';
import '../../../../domain/models/post.dart';
import '../../../core/utils/post_actions_helper.dart';
import '../../../core/widgets/liquid_glass.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../profile/views/author_profile_page.dart';
import '../view_models/feed_view_model.dart';
import 'post_card.dart';
import 'post_detail_sheet.dart';

enum _HomeTabKind {
  all('All', null),
  images('Images', MediaKind.image),
  documents('Documents', MediaKind.document),
  videos('Videos', MediaKind.video);

  const _HomeTabKind(this.label, this.mediaKind);

  final String label;
  final MediaKind? mediaKind;
}

/// Editorial pure-black Home feed styled after the OpenCampus prototype:
/// `OpenCampus` header with saved-activity heart + profile avatar, crisp
/// `All | Images | Documents | Videos` underline tabs, and hairline timeline posts.
class FeedPage extends StatefulWidget {
  /// Creates a [FeedPage].
  const FeedPage({
    super.key,
    required this.viewModel,
    required this.feedRepository,
    required this.authRepository,
    required this.onEnsureSignedIn,
    this.profileRepository,
    this.onOpenProfileTab,
    this.onCreateTap,
  });

  /// Shared view model holding feed state.
  final FeedViewModel viewModel;

  /// Repository supplying feed posts, likes, and comments.
  final FeedRepository feedRepository;

  /// Repository managing user authentication state.
  final AuthRepository authRepository;

  /// Ensures a session exists before protected interactions.
  final Future<bool> Function() onEnsureSignedIn;

  /// Optional repository forwarded to author profile screens for follow actions.
  final ProfileRepository? profileRepository;

  /// Navigates directly to the user's Space profile tab.
  final VoidCallback? onOpenProfileTab;

  /// Opens the post/file creation composer when the empty state CTA is tapped.
  final VoidCallback? onCreateTap;

  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage> {
  _HomeTabKind _selectedTab = _HomeTabKind.all;

  List<Post> _filteredPosts() {
    final kind = _selectedTab.mediaKind;
    if (kind == null) return widget.viewModel.allPosts;
    return widget.viewModel.allPosts
        .where((post) => post.mediaKind == kind)
        .toList(growable: false);
  }

  Future<void> _handleLike(Post post) async {
    if (!await widget.onEnsureSignedIn() || !mounted) return;
    try {
      await widget.viewModel.toggleLike(post);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update like.')),
        );
      }
    }
  }

  Future<void> _handleBookmark(Post post) async {
    if (!await widget.onEnsureSignedIn() || !mounted) return;
    try {
      await widget.viewModel.toggleBookmark(post);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update saved state.')),
        );
      }
    }
  }

  Future<void> _confirmDelete(Post post) async {
    final confirmed = await PostActionsHelper.confirmDelete(context, post);
    if (confirmed && mounted) {
      try {
        await widget.viewModel.deletePost(post);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not delete post.')),
          );
        }
      }
    }
  }

  void _openAuthor(Post post) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AuthorProfilePage(
          author: post.author,
          feedRepository: widget.feedRepository,
          authRepository: widget.authRepository,
          feedViewModel: widget.viewModel,
          profileRepository: widget.profileRepository,
          onEnsureSignedIn: widget.onEnsureSignedIn,
        ),
      ),
    );
  }

  Future<void> _openSavedSheet() async {
    if (!await widget.onEnsureSignedIn() || !mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return ListenableBuilder(
          listenable: widget.viewModel,
          builder: (sheetContext, _) {
            final saved = widget.viewModel.allPosts
                .where((post) => post.isBookmarkedByMe)
                .toList(growable: false);
            return SizedBox(
              height: MediaQuery.of(sheetContext).size.height * 0.72,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Saved & Activity',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: saved.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'Bookmark posts in your feed to revisit them here.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.only(bottom: 24),
                            itemCount: saved.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (_, index) =>
                                _buildTimelinePost(saved[index]),
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTimelinePost(Post post) {
    return PostCard(
      post: post,
      flatTimeline: true,
      isOwner: widget.viewModel.currentUserId == post.authorId,
      onAuthorTap: () => _openAuthor(post),
      onToggleLike: () => _handleLike(post),
      onToggleBookmark: () => _handleBookmark(post),
      onShare: () => PostActionsHelper.sharePost(context, post),
      onOpenAttachment: () => PostActionsHelper.openAttachment(context, post),
      onDelete: () => _confirmDelete(post),
      onOpenComments: () => PostDetailSheet.show(
        context,
        post: post,
        feedRepository: widget.feedRepository,
        authRepository: widget.authRepository,
        onCommentCountDelta: (delta) =>
            widget.viewModel.incrementCommentCount(post.id, delta),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final userEmail = widget.authRepository.currentUser?.email;
    final avatarLabel = (userEmail != null && userEmail.trim().isNotEmpty)
        ? userEmail.trim()
        : 'A';

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final posts = _filteredPosts();
        return Scaffold(
          backgroundColor: isDark ? Colors.black : Colors.transparent,
          body: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 12, 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: Text(
                                'OpenCampus',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.9,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Saved posts',
                            onPressed: _openSavedSheet,
                            icon: Icon(
                              Icons.favorite_border_rounded,
                              size: 24,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          Semantics(
                            button: true,
                            excludeSemantics: true,
                            label: widget.viewModel.isSignedIn
                                ? 'Open Space profile'
                                : 'Sign in or open Space',
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: widget.viewModel.isSignedIn
                                  ? widget.onOpenProfileTab
                                  : widget.onEnsureSignedIn,
                              child: SizedBox(
                                width: 48,
                                height: 48,
                                child: Center(
                                  child: UserAvatar(
                                    name: avatarLabel,
                                    radius: 17,
                                    decorative: true,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _HomeUnderlineTabs(
                      selected: _selectedTab,
                      onSelect: (tab) => setState(() => _selectedTab = tab),
                    ),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: widget.viewModel.refresh,
                        child: _buildFeedBody(context, theme, posts),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFeedBody(
    BuildContext context,
    ThemeData theme,
    List<Post> posts,
  ) {
    if (widget.viewModel.isLoading && widget.viewModel.allPosts.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(semanticsLabel: 'Loading feed'),
      );
    }

    if (widget.viewModel.errorMessage != null &&
        widget.viewModel.allPosts.isEmpty) {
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
              widget.viewModel.errorMessage!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: OutlinedButton(
              onPressed: widget.viewModel.refresh,
              child: const Text('Retry'),
            ),
          ),
        ],
      );
    }

    if (posts.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(24, 60, 24, 120),
        children: [
          LiquidGlassSurface(
            borderRadius: 24,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
            child: Column(
              children: [
                Icon(
                  Icons.upload_file_rounded,
                  size: 40,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 12),
                Semantics(
                  header: true,
                  child: Text(
                    'Nothing in ${_selectedTab.label} yet',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tap + below to share notes, photos, PDFs, or videos.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (widget.onCreateTap != null) ...[
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: widget.onCreateTap,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Create Post'),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 108),
      itemCount: posts.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, index) => _buildTimelinePost(posts[index]),
    );
  }
}

class _HomeUnderlineTabs extends StatelessWidget {
  const _HomeUnderlineTabs({
    required this.selected,
    required this.onSelect,
  });

  final _HomeTabKind selected;
  final ValueChanged<_HomeTabKind> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.outlineVariant,
            width: 0.8,
          ),
        ),
      ),
      child: Row(
        children: [
          for (final tab in _HomeTabKind.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: tab == selected,
                excludeSemantics: true,
                label: tab.label,
                child: InkWell(
                  onTap: () => onSelect(tab),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            tab.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: tab == selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: tab == selected
                                  ? theme.colorScheme.onSurface
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          height: 2,
                          width: tab == selected ? 58 : 0,
                          color: theme.colorScheme.onSurface,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
