import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_campus/core/utils/username_validator.dart';
import 'package:open_campus/data/repositories/auth_repository.dart';
import 'package:open_campus/data/repositories/feed_repository.dart';
import 'package:open_campus/data/repositories/profile_repository.dart';
import 'package:open_campus/domain/models/app_profile.dart';
import 'package:open_campus/ui/features/auth/view_models/auth_view_model.dart';
import 'package:open_campus/ui/features/profile/view_models/profile_view_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeUser extends Fake implements User {
  @override
  String get id => 'user-2';

  @override
  String? get email => 'newuser@campus.edu';
}

class _FakeAuthRepository extends Fake implements AuthRepository {
  _FakeAuthRepository({this.throwUsedError = false});

  final bool throwUsedError;
  String? capturedUsername;

  @override
  User? get currentUser => _FakeUser();

  @override
  bool get isSignedIn => true;

  @override
  Future<bool> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
    String? campusTag,
    String? username,
  }) async {
    capturedUsername = username;
    if (throwUsedError) {
      throw AuthException(
        'Username @$username has already been used and cannot be created again.',
      );
    }
    return true;
  }
}

class _FakeProfileRepository extends Fake implements ProfileRepository {
  _FakeProfileRepository({this.takenHandles = const <String>{}});

  final Set<String> takenHandles;

  @override
  Future<bool> isUsernameAvailable({
    required String username,
    String? userId,
  }) async {
    return !takenHandles.contains(UsernameValidator.normalize(username));
  }

  @override
  Future<AppProfile> saveProfile({
    required String userId,
    required String displayName,
    required String campusTag,
    String bio = '',
    String? statusNote,
    String? websiteUrl,
    String? username,
    Uint8List? avatarBytes,
    String? avatarFileName,
    Uint8List? bannerBytes,
    String? bannerFileName,
    bool clearBanner = false,
  }) async {
    return AppProfile(
      id: userId,
      displayName: displayName,
      username: UsernameValidator.normalize(username),
      campusTag: campusTag,
    );
  }
}

class _FakeFeedRepository extends Fake implements FeedRepository {}

void main() {
  group('UsernameValidator', () {
    test('normalizes @ prefix, whitespace, and casing and enforces format', () {
      expect(UsernameValidator.normalize('  @A8ityaKumar  '), 'a8ityakumar');
      expect(UsernameValidator.validate('a8ityakumar'), isNull);
      expect(UsernameValidator.validate('@ab'), isNotNull);
      expect(UsernameValidator.validate('bad handle!'), isNotNull);
      expect(UsernameValidator.validate('', required: false), isNull);
      expect(UsernameValidator.validate('', required: true), isNotNull);
    });
  });

  group('Unique username enforcement', () {
    test('AuthViewModel rejects invalid handle and surfaces already-used handle error',
        () async {
      final repo = _FakeAuthRepository(throwUsedError: true);
      final vm = AuthViewModel(authRepository: repo)..setSignUpMode(true);

      final invalidOk = await vm.submitEmail(
        email: 'new@campus.edu',
        password: 'password123',
        username: 'a!',
      );
      expect(invalidOk, isFalse);
      expect(vm.errorMessage, contains('3-30 characters'));

      final duplicateOk = await vm.submitEmail(
        email: 'new@campus.edu',
        password: 'password123',
        username: '@A8ityaKumar',
      );
      expect(duplicateOk, isFalse);
      expect(repo.capturedUsername, 'a8ityakumar');
      expect(vm.errorMessage, contains('already been used'));

      vm.dispose();
    });

    test('ProfileViewModel blocks previously claimed username before upsert',
        () async {
      final vm = ProfileViewModel(
        authRepository: _FakeAuthRepository(),
        profileRepository: _FakeProfileRepository(
          takenHandles: const <String>{'a8ityakumar', 'old_retired_handle'},
        ),
        feedRepository: _FakeFeedRepository(),
      );

      final takenOk = await vm.save(
        displayName: 'Another Student',
        campusTag: 'ECE',
        username: '@A8ITYAKUMAR',
        bio: '',
      );
      expect(takenOk, isFalse);
      expect(vm.errorMessage, contains('already been used'));

      final retiredOk = await vm.save(
        displayName: 'Another Student',
        campusTag: 'ECE',
        username: 'old_retired_handle',
        bio: '',
      );
      expect(retiredOk, isFalse);
      expect(vm.errorMessage, contains('already been used'));

      final freshOk = await vm.save(
        displayName: 'Another Student',
        campusTag: 'ECE',
        username: '@Fresh_Student_26',
        bio: '',
      );
      expect(freshOk, isTrue);
      expect(vm.profile?.username, 'fresh_student_26');

      vm.dispose();
    });
  });
}
