import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/feed_repository.dart';
import '../../../../data/repositories/profile_repository.dart';
import '../../../../domain/models/media_kind.dart';
import '../../../../domain/models/post.dart';
import '../../auth/views/auth_sheet.dart';
import '../../composer/views/composer_sheet.dart';
import '../../profile/views/profile_page.dart';
import '../view_models/feed_view_model.dart';
import 'post_card.dart';
import 'post_detail_sheet.dart';

/// Main minimalist social feed screen open to students and everyone.
class FeedPage extends StatefulWidget {
  /// Creates a [FeedPage].
  const FeedPage({
    super.key,
    required this.feedRepository,
    required this.authRepository,
    required this.profileRepository,
  });

  /// Repository supplying feed posts, likes, and comments.
  final FeedRepository feedRepository;

  /// Repository managing user authentication state.
  final AuthRepository authRepository;

  /// Repository managing member profiles.
  final ProfileRepository profileRepository;

  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage> {
  late final FeedViewModel _viewModel;

  static const List<MediaKind?> _filters = <MediaKind?>[
    null,
    MediaKind.image,
    MediaKind.video,
    MediaKind.document,
    MediaKind.audio,
    MediaKind.other,
  ];

  @override
  void initState() {
    super.initState();
    _viewModel = FeedViewModel(
      feedRepository: widget.feedRepository,
      authRepository: widget.authRepository,
    )..initialize();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<bool> _ensureSignedIn() async {
    if (_viewModel.isSignedIn) return true;
    return AuthSheet.show(
      context,
      authRepository: widget.authRepository,
    );
  }

  Future<void> _openComposer() async {
    if (!await _ensureSignedIn() || !mounted) return;
    final created = await ComposerSheet.show(
      context,
      feedRepository: widget.feedRepository,
    );
    if (created != null && mounted) {
      _viewModel.prependPost(created);
    }
  }

  Future<void> _openProfileOrSignIn() async {
    if (!await _ensureSignedIn() || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfilePage(
          authRepository: widget.authRepository,
          profileRepository: widget.profileRepository,
        ),
      ),
    );
    if (mounted) {
      _viewModel.refresh(silent: true);
    }
  }

  Future<void> _handleLike(Post post) async {
    if (!await _ensureSignedIn() || !mounted) return;
    try {
      await _viewModel.toggleLike(post);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update like.')),
        );
      }
    }
  }

  Future<void> _confirmDelete(Post post) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete post?'),
        content: const Text(
          'This removes the post and any attached file permanently.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await _viewModel.deletePost(post);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not delete post.')),
          );
        }
      }
    }
  }

  Future<void> _openAttachment(Post post) async {
    final rawUrl = post.mediaUrl;
    if (rawUrl == null || rawUrl.isEmpty) return;

    if (post.mediaKind == MediaKind.image) {
      await showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          insetPadding: const EdgeInsets.all(16),
          child: Stack(
            children: [
              InteractiveViewer(
                child: Image.network(
                  rawUrl,
                  fit: BoxFit.contain,
                  semanticLabel:
                      'Image attachment ${post.fileName ?? ''}'.trim(),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton.filled(
                  tooltip: 'Close image preview',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ],
          ),
        ),
      );
      return;
    }

    final uri = Uri.tryParse(rawUrl);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open attachment URL.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        return FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: Scaffold(
            appBar: AppBar(
              title: Semantics(
                header: true,
                child: Text(
                  'OpenCampus',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: TextButton.icon(
                    onPressed: _openProfileOrSignIn,
                    icon: Icon(
                      _viewModel.isSignedIn
                          ? Icons.person_outline_rounded
                          : Icons.login_rounded,
                      size: 18,
                    ),
                    label: Text(_viewModel.isSignedIn ? 'Profile' : 'Sign In'),
                  ),
                ),
              ],
            ),
            body: Column(
              children: [
                FocusTraversalOrder(
                  order: const NumericFocusOrder(1),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          for (var i = 0; i < _filters.length; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            ChoiceChip(
                              label: Text(
                                _filters[i] == null ? 'All' : _filters[i]!.label,
                              ),
                              selected: _viewModel.selectedFilter == _filters[i],
                              onSelected: (_) =>
                                  _viewModel.setFilter(_filters[i]),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: FocusTraversalOrder(
                    order: const NumericFocusOrder(3),
                    child: RefreshIndicator(
                      onRefresh: _viewModel.refresh,
                      child: _buildFeedBody(theme),
                    ),
                  ),
                ),
              ],
            ),
            floatingActionButton: FocusTraversalOrder(
              order: const NumericFocusOrder(2),
              child: FloatingActionButton.extended(
                onPressed: _openComposer,
                tooltip: 'Upload a post or file',
                icon: const Icon(Icons.add_rounded),
                label: const Text('Upload'),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFeedBody(ThemeData theme) {
    if (_viewModel.isLoading && _viewModel.posts.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(semanticsLabel: 'Loading feed'),
      );
    }

    if (_viewModel.errorMessage != null && _viewModel.posts.isEmpty) {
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
              _viewModel.errorMessage!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: OutlinedButton(
              onPressed: _viewModel.refresh,
              child: const Text('Retry'),
            ),
          ),
        ],
      );
    }

    if (_viewModel.posts.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 80),
          Icon(
            Icons.upload_file_rounded,
            size: 44,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: Text(
              'Nothing posted yet',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tap Upload to share a thought, photo, video, PDF, or any file.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          itemCount: _viewModel.posts.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final post = _viewModel.posts[index];
            return PostCard(
              post: post,
              isOwner: _viewModel.currentUserId == post.authorId,
              onToggleLike: () => _handleLike(post),
              onOpenAttachment: () => _openAttachment(post),
              onDelete: () => _confirmDelete(post),
              onOpenComments: () => PostDetailSheet.show(
                context,
                post: post,
                feedRepository: widget.feedRepository,
                authRepository: widget.authRepository,
                onCommentCountDelta: (delta) =>
                    _viewModel.incrementCommentCount(post.id, delta),
              ),
            );
          },
        ),
      ),
    );
  }
}
