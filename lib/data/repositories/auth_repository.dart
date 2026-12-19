import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/utils/username_validator.dart';
import '../services/supabase_service.dart';

/// Repository encapsulating authentication state and sign-in actions.
class AuthRepository {
  /// Creates an [AuthRepository].
  AuthRepository({required SupabaseService supabaseService})
      : _service = supabaseService;

  final SupabaseService _service;

  /// The currently signed-in user, or `null` if unauthenticated.
  User? get currentUser => _service.currentUser;

  /// Whether a user session is currently active.
  bool get isSignedIn => currentUser != null;

  /// Broadcasts auth state transitions.
  Stream<AuthState> get authChanges => _service.onAuthStateChange;

  /// Signs in with [email] and [password].
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    await _service.signInWithEmail(email: email, password: password);
  }

  /// Sends a password reset email link to [email].
  Future<void> resetPasswordForEmail(String email) {
    return _service.resetPasswordForEmail(email);
  }

  /// Permanently deletes the signed-in user's account on the server.
  Future<void> deleteAccount() {
    return _service.deleteOwnAccount();
  }

  /// Creates a new account with [email], [password], and optional profile fields.
  ///
  /// Enforces permanent username uniqueness before registration when [username]
  /// is supplied. Returns `true` if a session was established immediately, or
  /// `false` if email confirmation is required by the Supabase project.
  Future<bool> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
    String? campusTag,
    String? username,
  }) async {
    final normalizedHandle = UsernameValidator.normalize(username);
    if (normalizedHandle.isNotEmpty) {
      final formatError = UsernameValidator.validate(normalizedHandle);
      if (formatError != null) {
        throw AuthException(formatError);
      }
      final available = await _service.isUsernameAvailable(
        username: normalizedHandle,
      );
      if (!available) {
        throw AuthException(
          'Username @$normalizedHandle has already been used and cannot be created again.',
        );
      }
    }

    final response = await _service.signUpWithEmail(
      email: email,
      password: password,
      displayName: displayName,
      campusTag: campusTag,
      username: normalizedHandle.isEmpty ? null : normalizedHandle,
    );
    return response.session != null;
  }

  /// Launches Google OAuth sign-in.
  Future<void> signInWithGoogle() async {
    await _service.signInWithGoogle();
  }

  /// Signs out the active user.
  Future<void> signOut() => _service.signOut();
}
