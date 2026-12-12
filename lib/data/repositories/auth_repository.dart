import 'package:supabase_flutter/supabase_flutter.dart';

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

  /// Creates a new account with [email], [password], and optional profile fields.
  ///
  /// Returns `true` if a session was established immediately, or `false` if
  /// email confirmation is required by the Supabase project.
  Future<bool> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
    String? campusTag,
  }) async {
    final response = await _service.signUpWithEmail(
      email: email,
      password: password,
      displayName: displayName,
      campusTag: campusTag,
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
