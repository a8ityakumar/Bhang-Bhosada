import 'package:flutter/material.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/profile_repository.dart';
import '../../../core/widgets/user_avatar.dart';
import '../view_models/profile_view_model.dart';

/// Screen allowing members to update their display name, campus badge, and avatar.
class ProfilePage extends StatefulWidget {
  /// Creates a [ProfilePage].
  const ProfilePage({
    super.key,
    required this.authRepository,
    required this.profileRepository,
  });

  /// Repository handling sign-out and current user identity.
  final AuthRepository authRepository;

  /// Repository handling profile persistence.
  final ProfileRepository profileRepository;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final ProfileViewModel _viewModel;
  final _displayNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _campusTagController = TextEditingController();
  bool _controllersSeeded = false;

  @override
  void initState() {
    super.initState();
    _viewModel = ProfileViewModel(
      authRepository: widget.authRepository,
      profileRepository: widget.profileRepository,
    )..load();
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _usernameController.dispose();
    _campusTagController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  void _syncControllers() {
    final profile = _viewModel.profile;
    if (profile == null || _controllersSeeded) return;
    _displayNameController.text = profile.displayName;
    _usernameController.text = profile.username ?? '';
    _campusTagController.text = profile.campusTag;
    _controllersSeeded = true;
  }

  Future<void> _signOut() async {
    await _viewModel.signOut();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        _syncControllers();
        final profile = _viewModel.profile;

        return Scaffold(
          appBar: AppBar(
            title: Semantics(
              header: true,
              child: const Text('Profile'),
            ),
            actions: [
              TextButton(
                onPressed: _signOut,
                child: const Text('Sign Out'),
              ),
            ],
          ),
          body: _viewModel.isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Loading profile',
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        Center(
                          child: Column(
                            children: [
                              if (_viewModel.pendingAvatarBytes != null)
                                Semantics(
                                  image: true,
                                  excludeSemantics: true,
                                  label: 'Selected profile photo preview',
                                  child: CircleAvatar(
                                    radius: 40,
                                    backgroundImage: MemoryImage(
                                      _viewModel.pendingAvatarBytes!,
                                    ),
                                  ),
                                )
                              else
                                UserAvatar(
                                  name: profile?.primaryLabel ?? 'Member',
                                  avatarUrl: profile?.avatarUrl,
                                  radius: 40,
                                ),
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: _viewModel.isSaving
                                    ? null
                                    : _viewModel.pickAvatar,
                                child: const Text('Change Photo'),
                              ),
                            ],
                          ),
                        ),
                        if (_viewModel.email != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            _viewModel.email!,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        TextField(
                          controller: _displayNameController,
                          autofillHints: const <String>[AutofillHints.name],
                          decoration: const InputDecoration(
                            labelText: 'Display Name',
                            hintText: 'Alex Kim',
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _usernameController,
                          autofillHints: const <String>[AutofillHints.username],
                          decoration: const InputDecoration(
                            labelText: 'Handle (optional)',
                            hintText: 'alexk',
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _campusTagController,
                          decoration: const InputDecoration(
                            labelText: 'College / Community Tag (optional)',
                            hintText: 'MIT • CS, or Community',
                          ),
                        ),
                        if (_viewModel.errorMessage != null) ...[
                          const SizedBox(height: 14),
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
                        if (_viewModel.successMessage != null) ...[
                          const SizedBox(height: 14),
                          Semantics(
                            container: true,
                            liveRegion: true,
                            child: Text(
                              _viewModel.successMessage!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.secondary,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _viewModel.isSaving
                              ? null
                              : () => _viewModel.save(
                                    displayName: _displayNameController.text,
                                    campusTag: _campusTagController.text,
                                    username: _usernameController.text,
                                  ),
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
                ),
        );
      },
    );
  }
}
