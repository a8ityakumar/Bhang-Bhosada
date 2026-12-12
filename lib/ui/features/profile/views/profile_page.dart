import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/feed_repository.dart';
import '../../../../data/repositories/profile_repository.dart';
import '../../../../domain/models/post.dart';
import '../../../core/utils/post_actions_helper.dart';
import '../../../core/widgets/liquid_glass.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../auth/views/auth_sheet.dart';
import '../../feed/view_models/feed_view_model.dart';
import '../../feed/views/post_card.dart';
import '../../feed/views/post_detail_sheet.dart';
import '../view_models/profile_view_model.dart';

/// Liquid-glass Profile & Saved hub showing member identity, uploads, and bookmarks.
class ProfilePage extends StatefulWidget {
  /// Creates a [ProfilePage].
  const ProfilePage({
    super.key,
    required this.authRepository,
    required this.profileRepository,
    required this.feedRepository,
    required this.feedViewModel,
  });

  /// Repository handling sign-out and current user identity.
  final AuthRepository authRepository;

  /// Repository handling profile persistence.
  final ProfileRepository profileRepository;

  /// Repository handling authored and bookmarked posts.
  final FeedRepository feedRepository;

  /// Shared feed view model for syncing likes, bookmarks, and deletions.
  final FeedViewModel feedViewModel;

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

  Future<void> _openSignIn() async {
    final signedIn = await AuthSheet.show(
      context,
      authRepository: widget.authRepository,
    );
    if (signedIn && mounted) {
      await _viewModel.load();
    }
  }

  Future<void> _openEditProfile() async {
    final profile = _viewModel.profile;
    final nameController =
        TextEditingController(text: profile?.displayName ?? '');
    final handleController =
        TextEditingController(text: profile?.username ?? '');
    final campusController =
        TextEditingController(text: profile?.campusTag ?? '');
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
                            'Sign in to upload files, customize your profile, and keep saved posts.',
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

        final profile = _viewModel.profile;
        final activePosts =
            _selectedSegment == 0 ? _viewModel.myPosts : _viewModel.savedPosts;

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
              TextButton(
                onPressed: _viewModel.signOut,
                child: const Text('Sign Out'),
              ),
            ],
          ),
          body: SafeArea(
            bottom: false,
            child: _viewModel.isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Loading profile',
                    ),
                  )
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: RefreshIndicator(
                        onRefresh: _viewModel.load,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 118),
                          children: [
                            LiquidGlassSurface(
                              borderRadius: 24,
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      UserAvatar(
                                        name: profile?.primaryLabel ?? 'Member',
                                        avatarUrl: profile?.avatarUrl,
                                        radius: 34,
                                        decorative: true,
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              profile?.primaryLabel ?? 'Member',
                                              style: theme.textTheme.titleMedium
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            if (profile?.username != null &&
                                                profile!.username!
                                                    .trim()
                                                    .isNotEmpty)
                                              Text(
                                                '@${profile.username}',
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                  color: theme.colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                              ),
                                            if (_viewModel.email != null)
                                              Text(
                                                _viewModel.email!,
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                  color: theme.colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (profile != null &&
                                      profile.campusTag.trim().isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme
                                            .surfaceContainerHighest,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        profile.campusTag.trim(),
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                  if (profile != null &&
                                      profile.bio.trim().isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Text(
                                      profile.bio.trim(),
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ],
                                  const SizedBox(height: 14),
                                  Row(
                                    children: [
                                      Text(
                                        '${_viewModel.myPosts.length} Uploads  •  ${_viewModel.savedPosts.length} Saved',
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                          color: theme
                                              .colorScheme.onSurfaceVariant,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const Spacer(),
                                      OutlinedButton(
                                        onPressed: _openEditProfile,
                                        child: const Text('Edit Profile'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            LiquidGlassSurface(
                              borderRadius: 20,
                              padding: const EdgeInsets.all(6),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: LiquidPillChip(
                                      icon: Icons.upload_file_rounded,
                                      label: 'My Uploads',
                                      selected: _selectedSegment == 0,
                                      onTap: () =>
                                          setState(() => _selectedSegment = 0),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: LiquidPillChip(
                                      icon: Icons.bookmark_outline_rounded,
                                      label: 'Saved',
                                      selected: _selectedSegment == 1,
                                      onTap: () =>
                                          setState(() => _selectedSegment = 1),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            if (activePosts.isEmpty)
                              LiquidGlassSurface(
                                borderRadius: 20,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 32,
                                ),
                                child: Text(
                                  _selectedSegment == 0
                                      ? 'You have not uploaded anything yet.'
                                      : 'No saved posts yet. Tap the bookmark icon on any post to save it here.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              )
                            else
                              for (var i = 0; i < activePosts.length; i++) ...[
                                if (i > 0) const SizedBox(height: 12),
                                _buildPostCard(activePosts[i]),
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

  Widget _buildPostCard(Post post) {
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
        await _viewModel.load();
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
