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
import '../../auth/views/account_switcher_sheet.dart';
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

  Future<void> _openAccountSwitcher() async {
    final accountRepo = widget.accountRepository;
    if (accountRepo == null) return;
    final changed = await AccountSwitcherSheet.show(
      context,
      accountRepository: accountRepo,
      authRepository: widget.authRepository,
    );
    if (changed && mounted) {
      await Future.wait<void>(<Future<void>>[
        _viewModel.load(),
        widget.feedViewModel.refresh(silent: true),
      ]);
    }
  }

  Future<void> _handleBannerTap(AppProfile profile) async {
    final hasBanner = (profile.bannerUrl ?? '').trim().isNotEmpty;
    if (!hasBanner) {
      final ok = await _viewModel.pickAndSaveBanner();
      if (ok && mounted) {
        await widget.feedViewModel.refresh(silent: true);
      }
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Change Banner'),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    final ok = await _viewModel.pickAndSaveBanner();
                    if (ok && mounted) {
                      await widget.feedViewModel.refresh(silent: true);
                    }
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    color: Theme.of(sheetContext).colorScheme.error,
                  ),
                  title: Text(
                    'Remove Banner',
                    style: TextStyle(
                      color: Theme.of(sheetContext).colorScheme.error,
                    ),
                  ),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    final ok = await _viewModel.removeSavedBanner();
                    if (ok && mounted) {
                      await widget.feedViewModel.refresh(silent: true);
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openSavedPostsSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.94,
          builder: (sheetContext, scrollController) {
            return ListenableBuilder(
              listenable: _viewModel,
              builder: (sheetContext, _) {
                final theme = Theme.of(sheetContext);
                final saved = _viewModel.savedPosts;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                      child: Semantics(
                        header: true,
                        child: Text(
                          'Saved Posts',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: theme.colorScheme.outlineVariant,
                    ),
                    Expanded(
                      child: saved.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  'Bookmark posts from the feed to save them here.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            )
                          : ListView.separated(
                              controller: scrollController,
                              padding: const EdgeInsets.only(bottom: 24),
                              itemCount: saved.length,
                              separatorBuilder: (_, __) => Divider(
                                height: 1,
                                thickness: 1,
                                color: theme.colorScheme.outlineVariant,
                              ),
                              itemBuilder: (context, index) =>
                                  _buildCard(context, saved[index]),
                            ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _openAccountMenu(AppProfile profile) async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final ownerAccent = theme.brightness == Brightness.dark
            ? const Color(0xFFFAD15A)
            : const Color(0xFF704200);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: const Text('Edit Profile & Banner'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _openEditProfile();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.bookmark_outline_rounded),
                  title: const Text('Saved Posts'),
                  trailing: Text(
                    '${_viewModel.savedPosts.length}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _openSavedPostsSheet();
                  },
                ),
                if (widget.accountRepository != null)
                  ListTile(
                    leading: const Icon(Icons.switch_account_outlined),
                    title: const Text('Switch / Add Account'),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _openAccountSwitcher();
                    },
                  ),
                if (profile.isOwner)
                  ListTile(
                    leading: Icon(
                      Icons.admin_panel_settings_rounded,
                      color: ownerAccent,
                    ),
                    title: const Text('Owner Console'),
                    subtitle: const Text(
                      'Assign Admins & verify member profiles',
                    ),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _openAdminConsole();
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.ios_share_rounded),
                  title: const Text('Copy Profile Handle'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _shareProfile(profile);
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.logout_rounded,
                    color: theme.colorScheme.error,
                  ),
                  title: Text(
                    'Sign Out',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _handleSignOut();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openEditProfile() async {
    _viewModel.discardDraftMedia();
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
            final hasExistingBanner =
                (profile?.bannerUrl ?? '').trim().isNotEmpty;
            final showBannerUrl =
                hasExistingBanner && !_viewModel.clearBanner;
            final hasBannerPreview =
                _viewModel.pendingBannerBytes != null || showBannerUrl;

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
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        height: 110,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHigh,
                          border: Border.all(
                            color: theme.colorScheme.outlineVariant,
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (_viewModel.pendingBannerBytes != null)
                              Image.memory(
                                _viewModel.pendingBannerBytes!,
                                fit: BoxFit.cover,
                              )
                            else if (showBannerUrl)
                              Image.network(
                                profile!.bannerUrl!.trim(),
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Center(
                                  child: Icon(Icons.broken_image_outlined),
                                ),
                              )
                            else
                              Center(
                                child: Text(
                                  'No banner image',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TextButton.icon(
                          onPressed:
                              _viewModel.isSaving ? null : _viewModel.pickBanner,
                          icon: const Icon(Icons.photo_library_outlined, size: 18),
                          label: Text(
                            hasBannerPreview ? 'Change Banner' : 'Add Banner',
                          ),
                        ),
                        if (hasBannerPreview)
                          TextButton(
                            onPressed: _viewModel.isSaving
                                ? null
                                : _viewModel.clearSelectedBanner,
                            child: Text(
                              'Remove',
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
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
                        labelText: 'Name',
                        hintText: 'Aditya Kumar',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: handleController,
                      autofillHints: const <String>[AutofillHints.username],
                      decoration: const InputDecoration(
                        labelText: 'Username (optional)',
                        hintText: 'a8ityakumar',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: campusController,
                      decoration: const InputDecoration(
                        labelText: 'Details / Campus (optional)',
                        hintText: '18, Ghaziabad, ABESIT',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: bioController,
                      minLines: 3,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'Bio (optional)',
                        hintText:
                            'I\'m a software developer\n• Sharing projects\n• Campus life',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: websiteController,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'Link (optional)',
                        hintText: 'github.com/username',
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

    _viewModel.discardDraftMedia();
    nameController.dispose();
    handleController.dispose();
    campusController.dispose();
    websiteController.dispose();
    bioController.dispose();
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
        final myPosts = _viewModel.myPosts;

        return Scaffold(
          backgroundColor: Colors.transparent,
          extendBodyBehindAppBar: true,
          appBar: LiquidGlassAppBar(
            centerTitle: true,
            title: Semantics(
              header: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      profile.handleLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  if (profile.hasBadge) ...[
                    const SizedBox(width: 6),
                    RoleBadge(profile: profile, compact: true),
                  ],
                ],
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Account options',
                onPressed: () => _openAccountMenu(profile),
                icon: const Icon(Icons.more_horiz_rounded),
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
                            ProfileBannerHeader(
                              profile: profile,
                              followerCount: _viewModel.followerCount,
                              followingCount: _viewModel.followingCount,
                              isOwnProfile: true,
                              bannerBusy: _viewModel.isSaving,
                              onBannerTap: () => _handleBannerTap(profile),
                              onAvatarTap: _openEditProfile,
                              onPrimaryAction: _openEditProfile,
                              onTapFollowers: () =>
                                  _openFollowList(followers: true),
                              onTapFollowing: () =>
                                  _openFollowList(followers: false),
                            ),
                            if (myPosts.isEmpty)
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(24, 36, 24, 24),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.collections_outlined,
                                      size: 32,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'No posts yet',
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Tap + to share notes, photos, videos, or files.',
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
                            else ...[
                              for (var i = 0; i < myPosts.length; i++) ...[
                                if (i > 0)
                                  Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: theme.colorScheme.outlineVariant,
                                  ),
                                _buildCard(context, myPosts[i]),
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
      flatTimeline: true,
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
