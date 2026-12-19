import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/app_profile.dart';
import '../../domain/models/saved_account.dart';
import '../services/supabase_service.dart';
import 'profile_repository.dart';

/// Abstraction over hardware-backed encrypted key-value storage for saved refresh tokens.
abstract interface class SecureAccountStore {
  /// Reads the value associated with [key], or `null` if absent.
  Future<String?> read(String key);

  /// Stores [value] under [key] encrypted at rest.
  Future<void> write(String key, String value);

  /// Deletes any value stored under [key].
  Future<void> delete(String key);
}

class _FlutterSecureAccountStore implements SecureAccountStore {
  const _FlutterSecureAccountStore([
    FlutterSecureStorage storage = const FlutterSecureStorage(),
  ]) : _storage = storage;

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Persists multiple signed-in OpenCampus accounts in Android Keystore / iOS
/// Keychain backed secure storage and switches between them via `setSession`.
class AccountRepository extends ChangeNotifier {
  /// Creates an [AccountRepository].
  AccountRepository({
    required SupabaseService supabaseService,
    required ProfileRepository profileRepository,
    SecureAccountStore? secureStore,
    Future<SharedPreferences>? preferencesFuture,
  })  : _supabaseService = supabaseService,
        _profileRepository = profileRepository,
        _secureStore = secureStore ?? const _FlutterSecureAccountStore(),
        _preferencesFuture =
            preferencesFuture ?? SharedPreferences.getInstance();

  static const String _storageKey = 'opencampus_saved_accounts_v1';

  final SupabaseService _supabaseService;
  final ProfileRepository _profileRepository;
  final SecureAccountStore _secureStore;
  final Future<SharedPreferences> _preferencesFuture;

  StreamSubscription<AuthState>? _authSub;
  List<SavedAccount> _accounts = const <SavedAccount>[];
  bool _initialized = false;
  bool _isSwitching = false;
  String? _errorMessage;

  /// Saved accounts ordered most-recently-used first.
  List<SavedAccount> get accounts => List<SavedAccount>.unmodifiable(_accounts);

  /// Active signed-in user ID, if any.
  String? get activeUserId => _supabaseService.currentUser?.id;

  /// Saved snapshot of the currently active account, if available.
  SavedAccount? get activeSavedAccount {
    final activeId = activeUserId;
    if (activeId == null) return null;
    for (final account in _accounts) {
      if (account.id == activeId) return account;
    }
    return null;
  }

  /// Whether a session switch is currently running.
  bool get isSwitching => _isSwitching;

  /// Latest account switching error message, if any.
  String? get errorMessage => _errorMessage;

  /// Clears any transient error banner in the account switcher UI.
  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  /// Loads persisted accounts and begins listening for Supabase token rotations.
  Future<void> initialize() async {
    if (!_initialized) {
      _initialized = true;
      await _loadFromStorage();
      _authSub ??= _supabaseService.onAuthStateChange.listen((state) {
        if (state.session != null) {
          recordActiveSession();
        }
      });
    }
    if (_supabaseService.currentSession != null) {
      await recordActiveSession();
    }
  }

  /// Records or refreshes the currently active session in persistent storage.
  Future<void> recordActiveSession({AppProfile? profile}) async {
    await _ensureLoaded();
    final session = _supabaseService.currentSession;
    final user = _supabaseService.currentUser ?? session?.user;
    if (session == null || user == null) return;

    final existingIndex = _accounts.indexWhere((a) => a.id == user.id);
    final existing = existingIndex >= 0 ? _accounts[existingIndex] : null;
    final refreshToken = (session.refreshToken?.trim().isNotEmpty ?? false)
        ? session.refreshToken!.trim()
        : (existing?.refreshToken ?? '');
    if (refreshToken.isEmpty) return;

    final metadata = user.userMetadata ?? const <String, dynamic>{};
    final metaName =
        (metadata['full_name'] ?? metadata['name'])?.toString().trim();
    final metaAvatar =
        (metadata['avatar_url'] ?? metadata['picture'])?.toString().trim();
    final email = user.email?.trim() ?? existing?.email;

    final updated = SavedAccount(
      id: user.id,
      refreshToken: refreshToken,
      lastUsedAt: DateTime.now().toUtc(),
      email: (email != null && email.isNotEmpty) ? email : existing?.email,
      displayName: _firstNonEmpty(<String?>[
        profile?.displayName,
        existing?.displayName,
        metaName,
      ]),
      username: _firstNonEmpty(<String?>[
        profile?.username,
        existing?.username,
      ]),
      avatarUrl: _firstNonEmpty(<String?>[
        profile?.avatarUrl,
        existing?.avatarUrl,
        metaAvatar,
      ]),
      role: profile?.role ?? existing?.role ?? ProfileRole.member,
      isVerified: profile?.isVerified ?? existing?.isVerified ?? false,
    );

    _upsertAccount(updated);
    await _saveToStorage();
    notifyListeners();

    if (profile == null) {
      unawaited(_enrichProfileSnapshot(user.id));
    }
  }

  /// Updates saved display name, username, and avatar URL after profile edits.
  Future<void> updateProfileSnapshot(AppProfile profile) async {
    await _ensureLoaded();
    final index = _accounts.indexWhere((a) => a.id == profile.id);
    if (index < 0) return;

    final current = _accounts[index];
    final next = current.copyWith(
      displayName: _firstNonEmpty(<String?>[
        profile.displayName,
        current.displayName,
      ]),
      username: _firstNonEmpty(<String?>[
        profile.username,
        current.username,
      ]),
      avatarUrl: _firstNonEmpty(<String?>[
        profile.avatarUrl,
        current.avatarUrl,
      ]),
      role: profile.role,
      isVerified: profile.isVerified,
    );
    _upsertAccount(next);
    await _saveToStorage();
    notifyListeners();
  }

  /// Switches the active Supabase session to [userId] without revoking other
  /// saved accounts on this device.
  Future<bool> switchToAccount(
    String userId, {
    bool recordCurrentBeforeSwitch = true,
  }) async {
    await _ensureLoaded();
    final targetIndex = _accounts.indexWhere((a) => a.id == userId);
    if (targetIndex < 0) return false;
    final target = _accounts[targetIndex];

    if (_supabaseService.currentUser?.id == userId) {
      _upsertAccount(target.copyWith(lastUsedAt: DateTime.now().toUtc()));
      await _saveToStorage();
      notifyListeners();
      return true;
    }

    if (recordCurrentBeforeSwitch) {
      // Persist the current session's latest refresh token before switching away.
      await recordActiveSession();
    }

    _isSwitching = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _supabaseService.switchSession(target.refreshToken);
      final newSession = response.session;
      final refreshedToken =
          (newSession?.refreshToken?.trim().isNotEmpty ?? false)
              ? newSession!.refreshToken!.trim()
              : target.refreshToken;
      _upsertAccount(
        target.copyWith(
          refreshToken: refreshedToken,
          lastUsedAt: DateTime.now().toUtc(),
        ),
      );
      await _saveToStorage();
      unawaited(_enrichProfileSnapshot(userId));
      return true;
    } on AuthException {
      _accounts =
          _accounts.where((a) => a.id != userId).toList(growable: false);
      await _saveToStorage();
      _errorMessage =
          'Session for ${target.handleLabel} expired. Tap "Add another account" to sign in again.';
      return false;
    } catch (_) {
      _errorMessage =
          'Could not switch to ${target.handleLabel}. Check your connection and try again.';
      return false;
    } finally {
      _isSwitching = false;
      notifyListeners();
    }
  }

  /// Removes [userId] from the device switcher; if it was currently active,
  /// activates the next saved account or signs out locally when none remain.
  Future<void> removeAccount(String userId) async {
    await _ensureLoaded();
    final removingActive = _supabaseService.currentUser?.id == userId;
    _accounts = _accounts.where((a) => a.id != userId).toList(growable: false);
    await _saveToStorage();
    _errorMessage = null;
    notifyListeners();

    if (removingActive) {
      try {
        await _supabaseService.signOut(scope: SignOutScope.global);
      } catch (_) {
        await _supabaseService.signOut(scope: SignOutScope.local);
      }
      if (_accounts.isNotEmpty) {
        await switchToAccount(
          _accounts.first.id,
          recordCurrentBeforeSwitch: false,
        );
      }
    }
  }

  Future<void> _enrichProfileSnapshot(String userId) async {
    try {
      final profile = await _profileRepository.getProfile(userId);
      if (profile == null) return;
      final index = _accounts.indexWhere((a) => a.id == userId);
      if (index < 0) return;

      final current = _accounts[index];
      _upsertAccount(
        current.copyWith(
          displayName: _firstNonEmpty(<String?>[
            profile.displayName,
            current.displayName,
          ]),
          username: _firstNonEmpty(<String?>[
            profile.username,
            current.username,
          ]),
          avatarUrl: _firstNonEmpty(<String?>[
            profile.avatarUrl,
            current.avatarUrl,
          ]),
          role: profile.role,
          isVerified: profile.isVerified,
        ),
      );
      await _saveToStorage();
      notifyListeners();
    } catch (_) {
      // Non-critical metadata enrichment failure.
    }
  }

  Future<void> _ensureLoaded() async {
    if (!_initialized) {
      await _loadFromStorage();
      _initialized = true;
    }
  }

  Future<void> _loadFromStorage() async {
    try {
      var raw = await _secureStore.read(_storageKey);
      if (raw == null || raw.trim().isEmpty) {
        final prefs = await _preferencesFuture;
        final legacyRaw = prefs.getString(_storageKey);
        if (legacyRaw != null && legacyRaw.trim().isNotEmpty) {
          raw = legacyRaw;
          await _secureStore.write(_storageKey, legacyRaw);
          await prefs.remove(_storageKey);
        }
      } else {
        // Ensure any leftover plaintext SharedPreferences token cache is scrubbed.
        try {
          final prefs = await _preferencesFuture;
          if (prefs.containsKey(_storageKey)) {
            await prefs.remove(_storageKey);
          }
        } catch (_) {}
      }

      if (raw == null || raw.trim().isEmpty) {
        _accounts = const <SavedAccount>[];
        return;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        _accounts = const <SavedAccount>[];
        return;
      }
      final parsed = decoded
          .whereType<Map<String, dynamic>>()
          .map(SavedAccount.fromJson)
          .where((a) => a.id.isNotEmpty && a.refreshToken.isNotEmpty)
          .toList()
        ..sort((a, b) => b.lastUsedAt.compareTo(a.lastUsedAt));
      _accounts = parsed;
    } catch (_) {
      _accounts = const <SavedAccount>[];
    }
  }

  Future<void> _saveToStorage() async {
    try {
      final encoded = jsonEncode(
        _accounts.map((account) => account.toJson()).toList(growable: false),
      );
      await _secureStore.write(_storageKey, encoded);
      try {
        final prefs = await _preferencesFuture;
        if (prefs.containsKey(_storageKey)) {
          await prefs.remove(_storageKey);
        }
      } catch (_) {}
    } catch (_) {
      // Ignore storage persistence errors on restricted contexts.
    }
  }

  void _upsertAccount(SavedAccount account) {
    final next = _accounts
        .where((item) => item.id != account.id)
        .toList(growable: true)
      ..add(account)
      ..sort((a, b) => b.lastUsedAt.compareTo(a.lastUsedAt));
    _accounts = next;
  }

  static String? _firstNonEmpty(List<String?> candidates) {
    for (final candidate in candidates) {
      final trimmed = candidate?.trim();
      if (trimmed != null && trimmed.isNotEmpty) {
        return trimmed;
      }
    }
    return null;
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
