import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_campus/data/repositories/account_repository.dart';
import 'package:open_campus/data/repositories/auth_repository.dart';
import 'package:open_campus/data/repositories/profile_repository.dart';
import 'package:open_campus/data/services/supabase_service.dart';
import 'package:open_campus/domain/models/app_profile.dart';
import 'package:open_campus/domain/models/saved_account.dart';
import 'package:open_campus/ui/core/theme/app_theme.dart';
import 'package:open_campus/ui/features/auth/views/account_switcher_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeUser extends Fake implements User {
  _FakeUser({
    required this.id,
    this.email,
    this.userMetadata,
  });

  @override
  final String id;

  @override
  final String? email;

  @override
  final Map<String, dynamic>? userMetadata;
}

class _FakeSession extends Fake implements Session {
  _FakeSession({
    required this.user,
    required this.refreshToken,
  });

  @override
  final User user;

  @override
  final String? refreshToken;
}

class _FakeSupabaseService extends Fake implements SupabaseService {
  final StreamController<AuthState> _authController =
      StreamController<AuthState>.broadcast();

  User? _user;
  Session? _session;
  SignOutScope? lastSignOutScope;
  final Map<String, ({User user, String nextRefreshToken})> _tokenDirectory =
      <String, ({User user, String nextRefreshToken})>{};

  void setActiveSession(User? user, String? refreshToken) {
    _user = user;
    _session = (user != null && refreshToken != null)
        ? _FakeSession(user: user, refreshToken: refreshToken)
        : null;
  }

  void registerSwitchableToken(
    String refreshToken, {
    required User user,
    required String nextRefreshToken,
  }) {
    _tokenDirectory[refreshToken] = (
      user: user,
      nextRefreshToken: nextRefreshToken,
    );
  }

  @override
  User? get currentUser => _user;

  @override
  Session? get currentSession => _session;

  @override
  Stream<AuthState> get onAuthStateChange => _authController.stream;

  @override
  Future<AuthResponse> switchSession(String refreshToken) async {
    final target = _tokenDirectory[refreshToken];
    if (target == null) {
      throw const AuthException('Invalid Refresh Token');
    }
    _user = target.user;
    _session = _FakeSession(
      user: target.user,
      refreshToken: target.nextRefreshToken,
    );
    return AuthResponse(session: _session, user: _user);
  }

  @override
  Future<void> signOut({SignOutScope scope = SignOutScope.local}) async {
    lastSignOutScope = scope;
    _user = null;
    _session = null;
  }

  Future<void> close() => _authController.close();
}

class _FakeProfileRepository extends Fake implements ProfileRepository {
  final Map<String, AppProfile> profiles = <String, AppProfile>{};

  @override
  Future<AppProfile?> getProfile(String userId) async => profiles[userId];
}

class _MemorySecureAccountStore implements SecureAccountStore {
  final Map<String, String> data = <String, String>{};

  @override
  Future<String?> read(String key) async => data[key];

  @override
  Future<void> write(String key, String value) async {
    data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    data.remove(key);
  }
}

class _FakeAuthRepository extends Fake implements AuthRepository {}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('SavedAccount model', () {
    test('serializes to JSON and falls back cleanly for labels', () {
      final now = DateTime.utc(2026, 12, 13, 18, 30);
      final account = SavedAccount(
        id: 'u1',
        refreshToken: 'rt-1',
        lastUsedAt: now,
        email: 'aditya@campus.edu',
        displayName: 'Aditya Kumar',
        username: 'a8ityakumar',
        avatarUrl: 'https://example.com/dp.png',
      );

      final roundTripped = SavedAccount.fromJson(account.toJson());
      expect(roundTripped.id, 'u1');
      expect(roundTripped.refreshToken, 'rt-1');
      expect(roundTripped.primaryLabel, 'Aditya Kumar');
      expect(roundTripped.handleLabel, '@a8ityakumar');
      expect(roundTripped.avatarUrl, 'https://example.com/dp.png');

      final emailOnly = SavedAccount(
        id: 'u2',
        refreshToken: 'rt-2',
        lastUsedAt: now,
        email: 'club.lead@college.edu',
      );
      expect(emailOnly.primaryLabel, 'club.lead');
      expect(emailOnly.handleLabel, 'club.lead@college.edu');
    });
  });

  group('AccountRepository', () {
    test('persists multiple accounts, switches tokens, and removes locally',
        () async {
      final supabase = _FakeSupabaseService();
      final profiles = _FakeProfileRepository();
      profiles.profiles['u1'] = const AppProfile(
        id: 'u1',
        displayName: 'Aditya Kumar',
        username: 'a8ityakumar',
      );
      profiles.profiles['u2'] = const AppProfile(
        id: 'u2',
        displayName: 'Design Club',
        username: 'designclub',
      );

      final u1 = _FakeUser(
        id: 'u1',
        email: 'aditya@campus.edu',
        userMetadata: const <String, dynamic>{'full_name': 'Aditya Kumar'},
      );
      final u2 = _FakeUser(
        id: 'u2',
        email: 'design@campus.edu',
        userMetadata: const <String, dynamic>{'full_name': 'Design Club'},
      );

      supabase.setActiveSession(u1, 'rt-u1-a');
      final secureStore = _MemorySecureAccountStore();
      final repo = AccountRepository(
        supabaseService: supabase,
        profileRepository: profiles,
        secureStore: secureStore,
      );
      await repo.initialize();

      // Switch active mock auth to second account (simulating Add another account).
      supabase.setActiveSession(u2, 'rt-u2-a');
      await repo.recordActiveSession(profile: profiles.profiles['u2']);

      expect(repo.accounts.length, 2);
      expect(repo.accounts.first.id, 'u2');
      expect(secureStore.data.containsKey('opencampus_saved_accounts_v1'), isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('opencampus_saved_accounts_v1'), isFalse);

      supabase.registerSwitchableToken(
        'rt-u1-a',
        user: u1,
        nextRefreshToken: 'rt-u1-b',
      );
      final switched = await repo.switchToAccount('u1');
      expect(switched, isTrue);
      expect(repo.activeUserId, 'u1');
      expect(repo.activeSavedAccount?.refreshToken, 'rt-u1-b');

      // Remove active account -> switches to u2 automatically instead of full signOut.
      supabase.registerSwitchableToken(
        'rt-u2-a',
        user: u2,
        nextRefreshToken: 'rt-u2-b',
      );
      await repo.removeAccount('u1');
      expect(repo.accounts.length, 1);
      expect(repo.activeUserId, 'u2');

      // Removing last remaining account revokes session server-side too.
      await repo.removeAccount('u2');
      expect(repo.accounts, isEmpty);
      expect(supabase.lastSignOutScope, SignOutScope.global);

      repo.dispose();
      await supabase.close();
    });
  });

  group('AccountSwitcherSheet widget', () {
    testWidgets(
        'lists saved accounts in OLED dark mode, switches on tap, and meets a11y guidelines',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final handle = tester.ensureSemantics();
      final supabase = _FakeSupabaseService();
      final profiles = _FakeProfileRepository();
      final authRepo = _FakeAuthRepository();

      final u1 = _FakeUser(
        id: 'u1',
        email: 'aditya@campus.edu',
        userMetadata: const <String, dynamic>{'full_name': 'Aditya Kumar'},
      );
      final u2 = _FakeUser(
        id: 'u2',
        email: 'photo@campus.edu',
        userMetadata: const <String, dynamic>{'full_name': 'Photo Society'},
      );

      supabase.setActiveSession(u1, 'rt-1');
      final accountRepo = AccountRepository(
        supabaseService: supabase,
        profileRepository: profiles,
        secureStore: _MemorySecureAccountStore(),
      );
      await accountRepo.initialize();
      await accountRepo.recordActiveSession(
        profile: const AppProfile(
          id: 'u1',
          displayName: 'Aditya Kumar',
          username: 'a8ityakumar',
        ),
      );
      supabase.setActiveSession(u2, 'rt-2');
      await accountRepo.recordActiveSession(
        profile: const AppProfile(
          id: 'u2',
          displayName: 'Photo Society',
          username: 'photosoc',
        ),
      );
      supabase.registerSwitchableToken(
        'rt-1',
        user: u1,
        nextRefreshToken: 'rt-1-next',
      );

      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark(),
            home: Scaffold(
              body: AccountSwitcherSheet(
                accountRepository: accountRepo,
                authRepository: authRepo,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Accounts'), findsOneWidget);
        expect(find.text('Aditya Kumar'), findsOneWidget);
        expect(find.text('@a8ityakumar'), findsOneWidget);
        expect(find.text('Photo Society'), findsOneWidget);
        expect(find.text('@photosoc'), findsOneWidget);
        expect(find.text('Add another account'), findsOneWidget);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        await tester.tap(find.text('Aditya Kumar'));
        await tester.pumpAndSettle();
        expect(accountRepo.activeUserId, 'u1');
      } finally {
        accountRepo.dispose();
        await supabase.close();
        handle.dispose();
      }
    });
  });
}
