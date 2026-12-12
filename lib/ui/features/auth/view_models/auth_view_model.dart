import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
  }) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || password.length < 6) {
      _errorMessage = 'Enter a valid email and a password of 6+ characters.';
      notifyListeners();
      return false;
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
      _errorMessage = error.message;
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
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Google sign-in could not be started.';
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
