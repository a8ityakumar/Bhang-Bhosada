import 'package:flutter/material.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../core/widgets/frosted_glass.dart';
import '../view_models/auth_view_model.dart';
import 'forgot_password_dialog.dart';

/// Modal bottom sheet allowing anyone to sign in or create an account.
class AuthSheet extends StatefulWidget {
  /// Creates an [AuthSheet].
  const AuthSheet({super.key, required this.authRepository});

  /// Repository used to perform authentication calls.
  final AuthRepository authRepository;

  /// Presents [AuthSheet] and resolves to `true` if a session becomes active.
  static Future<bool> show(
    BuildContext context, {
    required AuthRepository authRepository,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FrostedGlassSheet(
        child: AuthSheet(authRepository: authRepository),
      ),
    );
    return result ?? false;
  }

  @override
  State<AuthSheet> createState() => _AuthSheetState();
}

class _AuthSheetState extends State<AuthSheet> {
  late final AuthViewModel _viewModel;
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _viewModel = AuthViewModel(authRepository: widget.authRepository);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    final success = await _viewModel.submitEmail(
      email: _emailController.text,
      password: _passwordController.text,
      displayName: _nameController.text,
      username: _usernameController.text,
    );
    if (success && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
          child: SingleChildScrollView(
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      _viewModel.isSignUpMode
                          ? 'Join OpenCampus'
                          : 'Sign in to post & comment',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Open to college students and everyone.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _viewModel.isSubmitting
                        ? null
                        : _viewModel.signInWithGoogle,
                    icon: const Icon(Icons.login_rounded, size: 18),
                    label: const Text('Continue with Google'),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          'or with email',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (_viewModel.isSignUpMode) ...[
                    TextField(
                      controller: _nameController,
                      autofillHints: const <String>[AutofillHints.name],
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Display name',
                        hintText: 'Alex Kim',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _usernameController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Username (optional, unique)',
                        hintText: 'alex_kim',
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const <String>[AutofillHints.email],
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      hintText: 'you@example.com',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    autofillHints: <String>[
                      _viewModel.isSignUpMode
                          ? AutofillHints.newPassword
                          : AutofillHints.password,
                    ],
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _onSubmit(),
                    decoration: InputDecoration(
                      labelText: 'Password',
                      hintText: 'At least 6 characters',
                      suffixIcon: IconButton(
                        tooltip: _obscurePassword
                            ? 'Show password'
                            : 'Hide password',
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                  ),
                  if (!_viewModel.isSignUpMode)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _viewModel.isSubmitting
                            ? null
                            : () => showForgotPasswordDialog(
                                  context,
                                  viewModel: _viewModel,
                                  initialEmail: _emailController.text,
                                ),
                        child: const Text('Forgot password?'),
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
                  if (_viewModel.infoMessage != null) ...[
                    const SizedBox(height: 12),
                    Semantics(
                      container: true,
                      liveRegion: true,
                      child: Text(
                        _viewModel.infoMessage!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.secondary,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _viewModel.isSubmitting ? null : _onSubmit,
                    child: _viewModel.isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              semanticsLabel: 'Submitting authentication',
                            ),
                          )
                        : Text(
                            _viewModel.isSignUpMode
                                ? 'Create Account'
                                : 'Sign In',
                          ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _viewModel.isSubmitting
                        ? null
                        : _viewModel.toggleMode,
                    child: Text(
                      _viewModel.isSignUpMode
                          ? 'Already have an account? Sign in'
                          : 'New here? Create an account',
                    ),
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
