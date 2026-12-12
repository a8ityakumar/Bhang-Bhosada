import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/chat_repository.dart';
import '../../../../data/repositories/feed_repository.dart';
import '../../../../data/repositories/profile_repository.dart';
import '../../../../domain/models/app_profile.dart';
import '../../../../domain/models/media_kind.dart';
import '../../../../domain/models/post.dart';
import '../../../core/utils/post_actions_helper.dart';
import '../../../core/widgets/liquid_glass.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../auth/views/auth_sheet.dart';
import '../../composer/views/composer_sheet.dart';
import '../../feed/view_models/feed_view_model.dart';
import '../../feed/views/post_card.dart';
import '../../feed/views/post_detail_sheet.dart';
import '../view_models/profile_view_model.dart';
import 'author_profile_page.dart';
import 'instagram_profile_widgets.dart';

/// Instagram-inspired Profile & Saved Space showing member avatar note,
/// follow stats, circular format highlights, and 3-column grid / feed views.
class ProfilePage extends StatefulWidget {
  /// Creates a [ProfilePage].
  const ProfilePage({
    super.key,
    required this.authRepository,
    required this.profileRepository,
    required this.feedRepository,
    required this.feedViewModel,
    this.chatRepository,
  });

  /// Repository handling sign-out and current user identity.
  final AuthRepository authRepository;

  /// Repository handling profile persistence and follow lists.
  final ProfileRepository profileRepository;

  /// Repository handling authored and bookmarked posts.
  final FeedRepository feedRepository;

  /// Shared feed view model for syncing likes, bookmarks, and deletions.
  final FeedViewModel feedViewModel;

  /// Optional chat repository forwarded when opening another member's profile.
  final ChatRepository? chatRepository;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final ProfileViewModel _viewModel;
  StreamSubscription<AuthState>? _authSub;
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
      icon: Icons.bookmark_outline_rounded,
      label: 'Saved posts',
    ),
    ProfileTabDescriptor(
      icon: Icons.view_agenda_outlined,
      label: 'Feed list view',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _viewModel = ProfileViewModel(
      authRepository: widget.authRepository,
      profileRepository: widget.profileRepository,
      feedRepository: widget.feedRepository,
    )..load();
    _authSub = widget.authRepository.authChanges.listen((_) {
      _viewModel.load();
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _openSignIn() async {
    final signedIn = await AuthSheet.show(
      context,
      authRepository: widget.authRepository,
    );
    if (signedIn && mounted) {
      await _viewModel.load();
    }
  }

  Future<void> _openNewPost() async {
    final created = await ComposerSheet.show(
      context,
      feedRepository: widget.feedRepository,
    );
    if (created != null && mounted) {
      widget.feedViewModel.prependPost(created);
      await _viewModel.load();
    }
  }

  Future<void> _openNoteDialog() async {
    final controller = TextEditingController(
      text: _viewModel.profile?.statusNote ?? '',
    );
    final saved = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Share a Note'),
          content: TextField(
            controller: controller,
            maxLength: 60,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Status note',
              hintText: 'Studying in library, dropping notes soon...',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(''),
              child: const Text('Clear'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text),
              child: const Text('Share'),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (saved == null || !mounted) return;
    final ok = await _viewModel.saveStatusNote(saved);
    if (ok && mounted) {
      await widget.feedViewModel.refresh(silent: true);
    }
  }

  Future<void> _shareProfile(AppProfile profile) async {
    final summary =
        '${profile.primaryLabel} (${profile.handleLabel}) on OpenCampus';
    await Clipboard.setData(ClipboardData(text: summary));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile handle copied to clipboard.')),
      );
    }
  }

  void _openFollowList({required bool followers}) {
    final userId = _viewModel.profile?.id;
    if (userId == null) return;
    FollowListSheet.show(
      context,
      title: followers ? 'Followers' : 'Following',
      futureProfiles: followers
          ? widget.profileRepository.getFollowerProfiles(userId)
          : widget.profileRepository.getFollowingProfiles(userId),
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
              onEnsureSignedIn: () async => widget.authRepository.isSignedIn,
            ),
          ),
        );
      },
    );
  }

  Future<void> _openEditProfile() async {
    final profile = _viewModel.profile;
    final nameController =
        TextEditingController(text: profile?.displayName ?? '');
    final handleController =
        TextEditingController(text: profile?.username ?? '');
    final campusController =
        TextEditingController(text: profile?.campusTag ?? '');
    final noteController =
        TextEditingController(text: profile?.statusNote ?? '');
    final websiteController =
        TextEditingController(text: profile?.websiteUrl ?? '');
    final bioController = TextEditingController(text: profile?.bio ?? '');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final bottomInset = MediaQuery.of(sheetContext).viewInsets.bottom;
        return ListenableBuilder(
          listenable: _viewModel,
          builder: (sheetContext, _) {
            final theme = Theme.of(sheetContext);
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Edit Profile',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Column(
                        children: [
                          if (_viewModel.pendingAvatarBytes != null)
                            Semantics(
                              image: true,
                              excludeSemantics: true,
                              label: 'Selected profile photo preview',
                              child: CircleAvatar(
                                radius: 36,
                                backgroundImage: MemoryImage(
                                  _viewModel.pendingAvatarBytes!,
                                ),
                              ),
                            )
                          else
                            UserAvatar(
                              name: profile?.primaryLabel ?? 'Member',
                              avatarUrl: profile?.avatarUrl,
                              radius: 36,
                            ),
                          TextButton(
                            onPressed: _viewModel.isSaving
                                ? null
                                : _viewModel.pickAvatar,
                            child: const Text('Change Photo'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: nameController,
                      autofillHints: const <String>[AutofillHints.name],
                      decoration: const InputDecoration(
                        labelText: 'Display Name',
                        hintText: 'Alex Kim',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: handleController,
                      autofillHints: const <String>[AutofillHints.username],
                      decoration: const InputDecoration(
                        labelText: 'Handle (optional)',
                        hintText: 'alexk',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: noteController,
                      maxLength: 60,
                      decoration: const InputDecoration(
                        labelText: 'Avatar Note (optional)',
                        hintText: 'Note...',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: campusController,
                      decoration: const InputDecoration(
                        labelText: 'College / Community Tag (optional)',
                        hintText: 'MIT • CS, or Community',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: websiteController,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'Website / Portfolio Link (optional)',
                        hintText: 'github.com/alexk',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: bioController,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Bio (optional)',
                        hintText: 'Sharing notes, projects, and photos...',
                      ),
                    ),
                    if (_viewModel.errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Semantics(
                        container: true,
                        liveRegion: true,
                        child: Text(
                          _viewModel.errorMessage!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.error,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: _viewModel.isSaving
                          ? null
                          : () async {
                              final ok = await _viewModel.save(
                                displayName: nameController.text,
                                campusTag: campusController.text,
                                username: handleController.text,
                                bio: bioController.text,
                                statusNote: noteController.text,
                                websiteUrl: websiteController.text,
                              );
                              if (ok && sheetContext.mounted) {
                                Navigator.of(sheetContext).pop();
                                await widget.feedViewModel
                                    .refresh(silent: true);
                              }
                            },
                      child: _viewModel.isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                semanticsLabel: 'Saving profile',
                              ),
                            )
                          : const Text('Save Profile'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    nameController.dispose();
    handleController.dispose();
    campusController.dispose();
    noteController.dispose();
    websiteController.dispose();
    bioController.dispose();
  }

  List<Post> _visiblePosts() {
    List<Post> base;
    if (_selectedTab == 1) {
      base = _viewModel.myPosts
          .where((p) =>
              p.mediaKind == MediaKind.video || p.mediaKind == MediaKind.audio)
          .toList(growable: false);
    } else if (_selectedTab == 2) {
      base = _viewModel.savedPosts;
    } else {
      base = _viewModel.myPosts;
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

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        if (!_viewModel.isSignedIn) {
          return Scaffold(
            backgroundColor: Colors.transparent,
            extendBodyBehindAppBar: true,
            appBar: LiquidGlassAppBar(
              title: Semantics(
                header: true,
                child: Text(
                  'Space',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
            ),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 110),
                    child: LiquidGlassSurface(
                      borderRadius: 24,
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.person_outline_rounded,
                              size: 30,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Semantics(
                            header: true,
                            child: Text(
                              'Your OpenCampus Space',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Sign in to build your Instagram-style portfolio, connect with followers, and save posts.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: _openSignIn,
                              child: const Text('Sign In / Create Account'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        final profile = _viewModel.profile ??
            const AppProfile(id: 'me', displayName: 'Member');
        final activePosts = _visiblePosts();

        return Scaffold(
          backgroundColor: Colors.transparent,
          extendBodyBehindAppBar: true,
          appBar: LiquidGlassAppBar(
            title: Semantics(
              header: true,
              child: Text(
                profile.handleLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'New post or file upload',
                onPressed: _openNewPost,
                icon: const Icon(Icons.add_box_outlined),
              ),
              TextButton(
                onPressed: _viewModel.signOut,
                child: const Text('Sign Out'),
              ),
            ],
          ),
          body: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: RefreshIndicator(
                  onRefresh: _viewModel.load,
                  child: _viewModel.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : ListView(
                          padding: const EdgeInsets.only(bottom: 120),
                          children: [
                            InstagramProfileHeader(
                              profile: profile,
                              postCount: _viewModel.myPosts.length,
                              followerCount: _viewModel.followerCount,
                              followingCount: _viewModel.followingCount,
                              isOwnProfile: true,
                              onTapStatusNote: _openNoteDialog,
                              onTapFollowers: () =>
                                  _openFollowList(followers: true),
                              onTapFollowing: () =>
                                  _openFollowList(followers: false),
                              onPrimaryAction: _openEditProfile,
                              onSecondaryAction: () => _shareProfile(profile),
                            ),
                            const SizedBox(height: 6),
                            InstagramHighlightsStrip(
                              posts: _viewModel.myPosts,
                              selectedFilter: _highlightFilter,
                              onSelectFilter: (kind) {
                                setState(() {
                                  _highlightFilter =
                                      (_highlightFilter == kind) ? null : kind;
                                });
                              },
                              showNewAction: true,
                              onNewTap: _openNewPost,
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
                                  child: Column(
                                    children: [
                                      Icon(
                                        _selectedTab == 2
                                            ? Icons.bookmark_border_rounded
                                            : Icons.collections_outlined,
                                        size: 32,
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        _selectedTab == 2
                                            ? 'No saved posts yet'
                                            : 'Nothing uploaded here yet',
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _selectedTab == 2
                                            ? 'Bookmark posts from the feed to keep quick access here.'
                                            : 'Tap + to upload photos, videos, PDFs, audio, or notes.',
                                        textAlign: TextAlign.center,
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: theme
                                              .colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else if (_selectedTab == 3)
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 14, 16, 0),
                                child: Column(
                                  children: [
                                    for (var i = 0;
                                        i < activePosts.length;
                                        i++) ...[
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
        );
      },
    );
  }

  Widget _buildCard(BuildContext context, Post post) {
    return PostCard(
      post: post,
      isOwner: widget.feedViewModel.currentUserId == post.authorId,
      onToggleLike: () async {
        await widget.feedViewModel.toggleLike(post);
        await _viewModel.load();
      },
      onToggleBookmark: () async {
        await widget.feedViewModel.toggleBookmark(post);
        await _viewModel.load();
      },
      onShare: () => PostActionsHelper.sharePost(context, post),
      onOpenAttachment: () => PostActionsHelper.openAttachment(context, post),
      onDelete: () async {
        final ok = await PostActionsHelper.confirmDelete(context, post);
        if (!ok) return;
        await widget.feedViewModel.deletePost(post);
        if (mounted) await _viewModel.load();
      },
      onOpenComments: () => PostDetailSheet.show(
        context,
        post: post,
        feedRepository: widget.feedRepository,
        authRepository: widget.authRepository,
        onCommentCountDelta: (delta) {
          widget.feedViewModel.incrementCommentCount(post.id, delta);
          _viewModel.load();
        },
      ),
    );
  }
}
