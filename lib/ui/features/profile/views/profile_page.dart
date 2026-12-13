import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../data/repositories/account_repository.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/feed_repository.dart';
import '../../../../data/repositories/profile_repository.dart';
import '../../../../domain/models/app_profile.dart';
import '../../../../domain/models/post.dart';
import '../../../core/utils/post_actions_helper.dart';
import '../../../core/widgets/liquid_glass.dart';
import '../../../core/widgets/role_badge.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../auth/views/auth_sheet.dart';
import '../../feed/view_models/feed_view_model.dart';
import '../../feed/views/post_card.dart';
import '../../feed/views/post_detail_sheet.dart';
import '../view_models/profile_view_model.dart';
import 'admin_console_sheet.dart';
import 'author_profile_page.dart';
import 'profile_header_widgets.dart';

/// Minimal Liquid Glass Space screen displaying member identity, follow stats,
/// and original segmented views for Uploads, Files & Media, and Saved bookmarks.
class ProfilePage extends StatefulWidget {
  /// Creates a [ProfilePage].
  const ProfilePage({
    super.key,
    required this.authRepository,
    required this.profileRepository,
    required this.feedRepository,
    required this.feedViewModel,
    this.accountRepository,
  });

  /// Repository handling sign-out and current user identity.
  final AuthRepository authRepository;

  /// Repository handling profile persistence and follow lists.
  final ProfileRepository profileRepository;

  /// Repository handling authored and bookmarked posts.
  final FeedRepository feedRepository;

  /// Shared feed view model for syncing likes, bookmarks, and deletions.
  final FeedViewModel feedViewModel;

  /// Optional multi-account switcher repository.
  final AccountRepository? accountRepository;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final ProfileViewModel _viewModel;
  StreamSubscription<AuthState>? _authSub;
  int _selectedSegment = 0;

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

  Future<void> _handleSignOut() async {
    final userId = widget.authRepository.currentUser?.id;
    final accountRepo = widget.accountRepository;
    if (accountRepo != null && userId != null) {
      await accountRepo.removeAccount(userId);
      if (mounted) {
        await _viewModel.load();
        await widget.feedViewModel.refresh(silent: true);
      }
      return;
    }
    await _viewModel.signOut();
  }

  Future<void> _openAdminConsole() async {
    await AdminConsoleSheet.show(
      context,
      profileRepository: widget.profileRepository,
      onAccessUpdated: () {
        _viewModel.load();
        widget.feedViewModel.refresh(silent: true);
      },
    );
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
      totalCount:
          followers ? _viewModel.followerCount : _viewModel.followingCount,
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
                        labelText: 'Link (optional)',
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
                                websiteUrl: websiteController.text,
                              );
                              if (ok && sheetContext.mounted) {
                                final updatedProfile = _viewModel.profile;
                                if (updatedProfile != null) {
                                  await widget.accountRepository
                                      ?.updateProfileSnapshot(updatedProfile);
                                }
                                if (sheetContext.mounted) {
                                  Navigator.of(sheetContext).pop();
                                }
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
    websiteController.dispose();
    bioController.dispose();
  }

  Future<void> _openPostModal(Post post) async {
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
                            'Sign in to manage your uploads, follow creators, and keep saved posts.',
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
        final activePosts =
            _selectedSegment == 2 ? _viewModel.savedPosts : _viewModel.myPosts;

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
            actions: [
              if (profile.isOwner)
                IconButton(
                  tooltip: 'Open Owner Console',
                  onPressed: _openAdminConsole,
                  icon: const Icon(Icons.admin_panel_settings_outlined),
                ),
              TextButton(
                onPressed: _handleSignOut,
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
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
                          children: [
                            CampusProfileHeroCard(
                              profile: profile,
                              postCount: _viewModel.myPosts.length,
                              followerCount: _viewModel.followerCount,
                              followingCount: _viewModel.followingCount,
                              isOwnProfile: true,
                              onTapFollowers: () =>
                                  _openFollowList(followers: true),
                              onTapFollowing: () =>
                                  _openFollowList(followers: false),
                              onPrimaryAction: _openEditProfile,
                              onSecondaryAction: () => _shareProfile(profile),
                            ),
                            if (profile.isOwner) ...[
                              const SizedBox(height: 12),
                              _OwnerConsoleCard(onTap: _openAdminConsole),
                            ] else if (profile.isAdmin) ...[
                              const SizedBox(height: 12),
                              const _AdminPowersBanner(),
                            ],
                            const SizedBox(height: 14),
                            ProfileSegmentBar(
                              labels: const <String>[
                                'Uploads',
                                'Files & Media',
                                'Saved',
                              ],
                              selectedIndex: _selectedSegment,
                              onSelect: (index) =>
                                  setState(() => _selectedSegment = index),
                            ),
                            const SizedBox(height: 14),
                            if (activePosts.isEmpty)
                              LiquidGlassSurface(
                                borderRadius: 22,
                                padding: const EdgeInsets.all(26),
                                child: Column(
                                  children: [
                                    Icon(
                                      _selectedSegment == 2
                                          ? Icons.bookmark_border_rounded
                                          : Icons.collections_outlined,
                                      size: 32,
                                      color:
                                          theme.colorScheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      _selectedSegment == 2
                                          ? 'No saved posts yet'
                                          : 'Nothing uploaded yet',
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _selectedSegment == 2
                                          ? 'Bookmark posts from the feed to save them here.'
                                          : 'Tap + on the Home page to upload notes, photos, videos, or files.',
                                      textAlign: TextAlign.center,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else if (_selectedSegment == 1)
                              MediaMosaicGrid(
                                posts: activePosts,
                                onTapPost: _openPostModal,
                              )
                            else ...[
                              for (var i = 0; i < activePosts.length; i++) ...[
                                if (i > 0) const SizedBox(height: 12),
                                _buildCard(context, activePosts[i]),
                              ],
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
    final canModerate = widget.feedViewModel.currentUserIsStaff;
    return PostCard(
      post: post,
      isOwner: widget.feedViewModel.currentUserId == post.authorId,
      canModerate: canModerate,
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
      onTogglePin: canModerate
          ? () async {
              await widget.feedViewModel.togglePin(post);
              if (mounted) await _viewModel.load();
            }
          : null,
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
        canModerate: canModerate,
        onCommentCountDelta: (delta) {
          widget.feedViewModel.incrementCommentCount(post.id, delta);
          _viewModel.load();
        },
      ),
    );
  }
}

class _OwnerConsoleCard extends StatelessWidget {
  const _OwnerConsoleCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? const Color(0xFFFAD15A) : const Color(0xFF704200);
    final bg = isDark ? const Color(0xFF171204) : const Color(0xFFFFF7E0);
    final border = accent.withValues(alpha: 0.35);

    return Semantics(
      button: true,
      label: 'Owner Console. Promote Admins and verify member profiles',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border),
            ),
            child: Row(
              children: [
                Icon(Icons.admin_panel_settings_rounded, color: accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Owner Console',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Manage Admins, verify profiles & moderate everything',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminPowersBanner extends StatelessWidget {
  const _AdminPowersBanner();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? const Color(0xFFFAD15A) : const Color(0xFF704200);
    final bg = isDark ? const Color(0xFF171204) : const Color(0xFFFFF7E0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const RoleBadge.fromRole(
            role: ProfileRole.admin,
            isVerified: true,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Admin powers active — you can pin announcements and moderate posts or comments.',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
