import 'package:flutter/material.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/chat_repository.dart';
import '../../../../data/repositories/feed_repository.dart';
import '../../../../data/repositories/profile_repository.dart';
import '../../../../domain/models/app_profile.dart';
import '../../../../domain/models/media_kind.dart';
import '../../../../domain/models/post.dart';
import '../../../core/utils/post_actions_helper.dart';
import '../../../core/widgets/liquid_glass.dart';
import '../../chats/views/chat_thread_page.dart';
import '../../feed/view_models/feed_view_model.dart';
import '../../feed/views/post_card.dart';
import '../../feed/views/post_detail_sheet.dart';
import 'instagram_profile_widgets.dart';

/// Public Instagram-style member profile with Follow / Unfollow, Message,
/// follower stats, circular format highlights, and 3-column uploads grid.
class AuthorProfilePage extends StatefulWidget {
  /// Creates an [AuthorProfilePage].
  const AuthorProfilePage({
    super.key,
    required this.author,
    required this.feedRepository,
    required this.authRepository,
    required this.feedViewModel,
    required this.onEnsureSignedIn,
    this.profileRepository,
    this.chatRepository,
  });

  /// Profile of the member being viewed.
  final AppProfile author;

  /// Repository used to load comments.
  final FeedRepository feedRepository;

  /// Repository used for auth state.
  final AuthRepository authRepository;

  /// Shared feed view model supplying live post state and follow graph.
  final FeedViewModel feedViewModel;

  /// Prompts sign-in when needed for likes, bookmarks, follow, or chats.
  final Future<bool> Function() onEnsureSignedIn;

  /// Optional repository for live follower/following counts & member lookup.
  final ProfileRepository? profileRepository;

  /// Optional repository for opening 1-on-1 direct message threads.
  final ChatRepository? chatRepository;

  @override
  State<AuthorProfilePage> createState() => _AuthorProfilePageState();
}

class _AuthorProfilePageState extends State<AuthorProfilePage> {
  AppProfile? _freshProfile;
  int _followerCount = 0;
  int _followingCount = 0;
  bool _followBusy = false;
  int _selectedTab = 0;
  MediaKind? _highlightFilter;

  static const List<ProfileTabDescriptor> _tabs = <ProfileTabDescriptor>[
    ProfileTabDescriptor(
      icon: Icons.grid_on_rounded,
      label: 'Posts grid',
    ),
    ProfileTabDescriptor(
      icon: Icons.play_circle_outline_rounded,
      label: 'Videos and audio',
    ),
    ProfileTabDescriptor(
      icon: Icons.description_outlined,
      label: 'Notes and documents',
    ),
    ProfileTabDescriptor(
      icon: Icons.view_agenda_outlined,
      label: 'Feed list view',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadSocialStats();
  }

  Future<void> _loadSocialStats() async {
    final repo = widget.profileRepository;
    if (repo == null) return;
    try {
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        repo.getProfile(widget.author.id),
        repo.getFollowerIds(widget.author.id),
        repo.getFollowingIds(widget.author.id),
      ]);
      if (!mounted) return;
      setState(() {
        _freshProfile = results[0] as AppProfile?;
        _followerCount = (results[1] as Set<String>).length;
        _followingCount = (results[2] as Set<String>).length;
      });
    } catch (_) {
      // Fall back smoothly to initial author snapshot if offline.
    }
  }

  Future<void> _handleToggleFollow() async {
    if (!await widget.onEnsureSignedIn() || !mounted) return;
    if (_followBusy) return;
    final wasFollowing = widget.feedViewModel.isFollowing(widget.author.id);
    setState(() {
      _followBusy = true;
      _followerCount =
          (_followerCount + (wasFollowing ? -1 : 1)).clamp(0, 1000000);
    });
    try {
      await widget.feedViewModel.toggleFollow(widget.author.id);
    } catch (_) {
      if (mounted) {
        setState(() {
          _followerCount =
              (_followerCount + (wasFollowing ? 1 : -1)).clamp(0, 1000000);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update follow status.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _followBusy = false);
      }
    }
  }

  Future<void> _openMessageThread(AppProfile profile) async {
    if (!await widget.onEnsureSignedIn() || !mounted) return;
    final chatRepo = widget.chatRepository;
    if (chatRepo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Open the Chats tab to start messaging.')),
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatThreadPage(
          peer: profile,
          chatRepository: chatRepo,
          authRepository: widget.authRepository,
          profileRepository: widget.profileRepository,
          feedRepository: widget.feedRepository,
          feedViewModel: widget.feedViewModel,
        ),
      ),
    );
  }

  void _openFollowList({required bool followers}) {
    final repo = widget.profileRepository;
    if (repo == null) return;
    FollowListSheet.show(
      context,
      title: followers ? 'Followers' : 'Following',
      futureProfiles: followers
          ? repo.getFollowerProfiles(widget.author.id)
          : repo.getFollowingProfiles(widget.author.id),
      onSelectProfile: (member) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => AuthorProfilePage(
              author: member,
              feedRepository: widget.feedRepository,
              authRepository: widget.authRepository,
              feedViewModel: widget.feedViewModel,
              profileRepository: widget.profileRepository,
              chatRepository: widget.chatRepository,
              onEnsureSignedIn: widget.onEnsureSignedIn,
            ),
          ),
        );
      },
    );
  }

  List<Post> _visiblePosts(List<Post> authorPosts) {
    List<Post> base;
    if (_selectedTab == 1) {
      base = authorPosts
          .where((p) =>
              p.mediaKind == MediaKind.video || p.mediaKind == MediaKind.audio)
          .toList(growable: false);
    } else if (_selectedTab == 2) {
      base = authorPosts
          .where((p) =>
              p.mediaKind == MediaKind.document ||
              p.mediaKind == MediaKind.text ||
              p.mediaKind == MediaKind.other)
          .toList(growable: false);
    } else {
      base = authorPosts;
    }

    if (_highlightFilter == null) return base;
    return base
        .where((p) => p.mediaKind == _highlightFilter)
        .toList(growable: false);
  }

  Future<void> _openGridPostModal(Post post) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return ListenableBuilder(
          listenable: widget.feedViewModel,
          builder: (sheetContext, _) {
            final livePost = widget.feedViewModel.allPosts.firstWhere(
              (item) => item.id == post.id,
              orElse: () => post,
            );
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              child: _buildCard(sheetContext, livePost),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = _freshProfile ?? widget.author;
    final isOwnProfile = widget.feedViewModel.currentUserId == profile.id;

    return ListenableBuilder(
      listenable: widget.feedViewModel,
      builder: (context, _) {
        final authorPosts = widget.feedViewModel.allPosts
            .where((post) => post.authorId == profile.id)
            .toList(growable: false);
        final activePosts = _visiblePosts(authorPosts);
        final isFollowing = widget.feedViewModel.isFollowing(profile.id);

        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: LiquidGlassAppBar(
            title: Semantics(
              header: true,
              child: Text(
                profile.handleLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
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
                  child: RefreshIndicator(
                    onRefresh: () async {
                      await Future.wait<void>(<Future<void>>[
                        _loadSocialStats(),
                        widget.feedViewModel.refresh(silent: true),
                      ]);
                    },
                    child: ListView(
                      padding: const EdgeInsets.only(bottom: 36),
                      children: [
                        InstagramProfileHeader(
                          profile: profile,
                          postCount: authorPosts.length,
                          followerCount: _followerCount,
                          followingCount: _followingCount,
                          isOwnProfile: isOwnProfile,
                          isFollowing: isFollowing,
                          followBusy: _followBusy,
                          onTapFollowers: widget.profileRepository != null
                              ? () => _openFollowList(followers: true)
                              : null,
                          onTapFollowing: widget.profileRepository != null
                              ? () => _openFollowList(followers: false)
                              : null,
                          onPrimaryAction:
                              isOwnProfile ? null : _handleToggleFollow,
                          onSecondaryAction: isOwnProfile
                              ? null
                              : () => _openMessageThread(profile),
                        ),
                        const SizedBox(height: 6),
                        InstagramHighlightsStrip(
                          posts: authorPosts,
                          selectedFilter: _highlightFilter,
                          onSelectFilter: (kind) {
                            setState(() {
                              _highlightFilter =
                                  (_highlightFilter == kind) ? null : kind;
                            });
                          },
                        ),
                        const SizedBox(height: 8),
                        InstagramIconTabBar(
                          tabs: _tabs,
                          selectedIndex: _selectedTab,
                          onSelect: (index) =>
                              setState(() => _selectedTab = index),
                        ),
                        if (activePosts.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: LiquidGlassSurface(
                              borderRadius: 20,
                              padding: const EdgeInsets.all(22),
                              child: Text(
                                'No uploads match this view yet.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          )
                        else if (_selectedTab == 3)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                            child: Column(
                              children: [
                                for (var i = 0; i < activePosts.length; i++) ...[
                                  if (i > 0) const SizedBox(height: 12),
                                  _buildCard(context, activePosts[i]),
                                ],
                              ],
                            ),
                          )
                        else
                          InstagramMediaGrid(
                            posts: activePosts,
                            onTapPost: _openGridPostModal,
                          ),
                      ],
                    ),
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
      isOwner: widget.feedViewModel.currentUserId == post.authorId,
      onToggleLike: () async {
        if (!await widget.onEnsureSignedIn()) return;
        await widget.feedViewModel.toggleLike(post);
      },
      onToggleBookmark: () async {
        if (!await widget.onEnsureSignedIn()) return;
        await widget.feedViewModel.toggleBookmark(post);
      },
      onShare: () => PostActionsHelper.sharePost(context, post),
      onOpenAttachment: () => PostActionsHelper.openAttachment(context, post),
      onDelete: () async {
        final ok = await PostActionsHelper.confirmDelete(context, post);
        if (ok) await widget.feedViewModel.deletePost(post);
      },
      onOpenComments: () => PostDetailSheet.show(
        context,
        post: post,
        feedRepository: widget.feedRepository,
        authRepository: widget.authRepository,
        onCommentCountDelta: (delta) =>
            widget.feedViewModel.incrementCommentCount(post.id, delta),
      ),
    );
  }
}
