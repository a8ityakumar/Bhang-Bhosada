import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/utils/app_error_mapper.dart';
import '../../../../core/utils/username_validator.dart';
import '../../../../data/repositories/auth_repository.dart';

/// ViewModel managing email and Google sign-in interactions.
class AuthViewModel extends ChangeNotifier {
  /// Creates an [AuthViewModel].
  AuthViewModel({required AuthRepository authRepository})
      : _authRepository = authRepository;

  final AuthRepository _authRepository;

  bool _isSignUpMode = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _infoMessage;

  /// Whether the form is currently in account-creation mode.
  bool get isSignUpMode => _isSignUpMode;

  /// Whether an authentication request is currently in flight.
  bool get isSubmitting => _isSubmitting;

  /// The latest user-facing error message, if any.
  String? get errorMessage => _errorMessage;

  /// Informational confirmation message (such as a verification email prompt).
  String? get infoMessage => _infoMessage;

  /// Sets [isSignUpMode] explicitly and clears transient messages.
  void setSignUpMode(bool signUp) {
    if (_isSignUpMode == signUp) return;
    _isSignUpMode = signUp;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();
  }

  /// Toggles between sign-in and sign-up modes.
  void toggleMode() => setSignUpMode(!_isSignUpMode);

  /// Submits the email/password form and returns `true` if a session is active.
  Future<bool> submitEmail({
    required String email,
    required String password,
    String? displayName,
    String? campusTag,
    String? username,
  }) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || password.length < 6) {
      _errorMessage = 'Enter a valid email and a password of 6+ characters.';
      notifyListeners();
      return false;
    }

    final normalizedHandle = UsernameValidator.normalize(username);
    if (_isSignUpMode && normalizedHandle.isNotEmpty) {
      final usernameError = UsernameValidator.validate(normalizedHandle);
      if (usernameError != null) {
        _errorMessage = usernameError;
        notifyListeners();
        return false;
      }
    }

    _isSubmitting = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      if (_isSignUpMode) {
        final hasSession = await _authRepository.signUpWithEmail(
          email: trimmedEmail,
          password: password,
          displayName: displayName,
          campusTag: campusTag,
          username: normalizedHandle.isEmpty ? null : normalizedHandle,
        );
        if (!hasSession) {
          _infoMessage =
              'Account created! Check your email to confirm, then sign in.';
          _isSignUpMode = false;
          return false;
        }
        return true;
      } else {
        await _authRepository.signInWithEmail(
          email: trimmedEmail,
          password: password,
        );
        return true;
      }
    } on AuthException catch (error) {
      _errorMessage = _friendlyAuthError(error);
      return false;
    } catch (_) {
      _errorMessage = 'Could not complete authentication. Try again.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Initiates Google OAuth sign-in.
  Future<void> signInWithGoogle() async {
    _isSubmitting = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      await _authRepository.signInWithGoogle();
    } on AuthException catch (error) {
      _errorMessage = _friendlyAuthError(error);
    } catch (_) {
      _errorMessage = 'Google sign-in could not be started.';
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Dispatches a password reset email link to [email].
  Future<bool> sendPasswordReset(String email) async {
    final trimmed = email.trim();
    if (!trimmed.contains('@')) {
      _errorMessage = 'Enter a valid email address first.';
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      await _authRepository.resetPasswordForEmail(trimmed);
      _infoMessage =
          'Password reset link sent to $trimmed. Check your inbox.';
      return true;
    } catch (error) {
      _errorMessage = error is AuthException
          ? _friendlyAuthError(error)
          : AppErrorMapper.friendly(
              error,
              fallback: 'Could not send password reset email.',
            );
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  String _friendlyAuthError(AuthException error) {
    final msg = error.message.toLowerCase();
    final code = (error.code ?? '').toLowerCase();
    if (msg.contains('provider is not enabled') || code == 'validation_failed') {
      return 'Google Sign-In is not enabled in Supabase yet. Enable Google under Authentication > Providers, or sign up with email below.';
    }
    if (code == 'email_not_confirmed' || msg.contains('email not confirmed')) {
      return 'Please confirm your email via the link sent to your inbox, or turn off "Confirm email" in Supabase Auth settings.';
    }
    if (msg.contains('already been used') ||
        msg.contains('database error saving new user') ||
        msg.contains('duplicate') ||
        msg.contains('unique')) {
      return 'That username has already been used and cannot be created again.';
    }
    return AppErrorMapper.friendly(error);
  }
}
