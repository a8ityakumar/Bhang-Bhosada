import 'package:flutter/material.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/feed_repository.dart';
import '../../../../data/repositories/profile_repository.dart';
import '../../../../domain/models/media_kind.dart';
import '../../../../domain/models/post.dart';
import '../../../core/utils/post_actions_helper.dart';
import '../../../core/widgets/liquid_glass.dart';
import '../../feed/view_models/feed_view_model.dart';
import '../../feed/views/post_card.dart';
import '../../feed/views/post_detail_sheet.dart';
import '../../profile/views/author_profile_page.dart';

/// Liquid-glass Explore & Search screen for discovering files, media, and communities.
class ExplorePage extends StatefulWidget {
  /// Creates an [ExplorePage].
  const ExplorePage({
    super.key,
    required this.viewModel,
    required this.feedRepository,
    required this.authRepository,
    required this.onEnsureSignedIn,
    this.profileRepository,
  });

  /// Shared feed view model powering search and filter state.
  final FeedViewModel viewModel;

  /// Repository for post comments and author queries.
  final FeedRepository feedRepository;

  /// Repository for auth checks.
  final AuthRepository authRepository;

  /// Prompts the user to sign in when a protected action is tapped.
  final Future<bool> Function() onEnsureSignedIn;

  /// Optional repository forwarded to author profiles for follow actions.
  final ProfileRepository? profileRepository;

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final _searchController = TextEditingController();

  static const List<MediaKind> _browseKinds = <MediaKind>[
    MediaKind.image,
    MediaKind.video,
    MediaKind.document,
    MediaKind.audio,
    MediaKind.other,
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  IconData _iconFor(MediaKind kind) {
    switch (kind) {
      case MediaKind.image:
        return Icons.image_outlined;
      case MediaKind.video:
        return Icons.play_circle_outline_rounded;
      case MediaKind.document:
        return Icons.description_outlined;
      case MediaKind.audio:
        return Icons.graphic_eq_rounded;
      case MediaKind.text:
      case MediaKind.other:
        return Icons.folder_open_rounded;
    }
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

  Future<void> _handleDelete(Post post) async {
    final confirmed = await PostActionsHelper.confirmDelete(context, post);
    if (!confirmed || !mounted) return;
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

  Future<void> _handleTogglePin(Post post) async {
    try {
      await widget.viewModel.togglePin(post);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update pin state.')),
        );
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final campusTags = widget.viewModel.availableCampusTags;
        final results = widget.viewModel.posts;
        final hasActiveFilters = widget.viewModel.selectedFilter != null ||
            widget.viewModel.selectedCampusTag != null ||
            widget.viewModel.followingOnly ||
            widget.viewModel.searchQuery.trim().isNotEmpty;

        return Scaffold(
          backgroundColor: Colors.transparent,
          extendBodyBehindAppBar: true,
          appBar: LiquidGlassAppBar(
            title: Semantics(
              header: true,
              child: Text(
                'Search & Explore',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            actions: [
              if (hasActiveFilters)
                TextButton(
                  onPressed: () {
                    _searchController.clear();
                    widget.viewModel.clearFilters();
                  },
                  child: const Text('Clear'),
                ),
            ],
          ),
          body: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: RefreshIndicator(
                  onRefresh: widget.viewModel.refresh,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 118),
                    children: [
                      LiquidGlassSurface(
                        borderRadius: 18,
                        blurSigma: 18,
                        padding: const EdgeInsets.all(4),
                        child: TextField(
                          controller: _searchController,
                          onChanged: widget.viewModel.setSearchQuery,
                          decoration: InputDecoration(
                            labelText: 'Search OpenCampus',
                            hintText:
                                'Notes, PDFs, photos, people, or colleges...',
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon:
                                widget.viewModel.searchQuery.isNotEmpty
                                    ? IconButton(
                                        tooltip: 'Clear search',
                                        onPressed: () {
                                          _searchController.clear();
                                          widget.viewModel.setSearchQuery('');
                                        },
                                        icon: const Icon(Icons.close_rounded),
                                      )
                                    : null,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          LiquidPillChip(
                            icon: Icons.public_rounded,
                            label: 'For You',
                            selected: !widget.viewModel.followingOnly,
                            onTap: () => widget.viewModel.setFollowingOnly(false),
                          ),
                          LiquidPillChip(
                            icon: Icons.people_outline_rounded,
                            label: 'Following',
                            selected: widget.viewModel.followingOnly,
                            onTap: () async {
                              if (!widget.viewModel.isSignedIn &&
                                  !await widget.onEnsureSignedIn()) {
                                return;
                              }
                              widget.viewModel.setFollowingOnly(true);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Semantics(
                        header: true,
                        child: Text(
                          'Browse by format',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final kind in _browseKinds)
                            LiquidPillChip(
                              icon: _iconFor(kind),
                              label:
                                  '${kind.label} (${widget.viewModel.countByKind(kind)})',
                              selected: widget.viewModel.selectedFilter == kind,
                              onTap: () => widget.viewModel.setFilter(
                                widget.viewModel.selectedFilter == kind
                                    ? null
                                    : kind,
                              ),
                            ),
                        ],
                      ),
                      if (campusTags.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Semantics(
                          header: true,
                          child: Text(
                            'Colleges & Communities',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final tag in campusTags)
                              LiquidPillChip(
                                label: tag,
                                selected:
                                    widget.viewModel.selectedCampusTag == tag,
                                onTap: () => widget.viewModel.setCampusTag(tag),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              hasActiveFilters
                                  ? 'Matching Uploads'
                                  : 'Recent Across OpenCampus',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${results.length}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (results.isEmpty)
                        LiquidGlassSurface(
                          borderRadius: 20,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 32,
                          ),
                          child: Text(
                            'No matching posts or files found.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      else
                        for (var i = 0; i < results.length; i++) ...[
                          if (i > 0) const SizedBox(height: 12),
                          PostCard(
                            post: results[i],
                            isOwner: widget.viewModel.currentUserId ==
                                results[i].authorId,
                            canModerate: widget.viewModel.currentUserIsStaff,
                            onAuthorTap: () => _openAuthor(results[i]),
                            onToggleLike: () => _handleLike(results[i]),
                            onToggleBookmark: () => _handleBookmark(results[i]),
                            onShare: () => PostActionsHelper.sharePost(
                              context,
                              results[i],
                            ),
                            onOpenAttachment: () =>
                                PostActionsHelper.openAttachment(
                              context,
                              results[i],
                            ),
                            onTogglePin: widget.viewModel.currentUserIsStaff
                                ? () => _handleTogglePin(results[i])
                                : null,
                            onDelete: () => _handleDelete(results[i]),
                            onOpenComments: () => PostDetailSheet.show(
                              context,
                              post: results[i],
                              feedRepository: widget.feedRepository,
                              authRepository: widget.authRepository,
                              canModerate: widget.viewModel.currentUserIsStaff,
                              onCommentCountDelta: (delta) =>
                                  widget.viewModel.incrementCommentCount(
                                results[i].id,
                                delta,
                              ),
                            ),
                          ),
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
}
