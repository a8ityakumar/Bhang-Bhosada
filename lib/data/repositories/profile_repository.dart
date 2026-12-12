import 'dart:typed_data';

import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;

import '../../domain/models/app_profile.dart';
import '../models/profile_api_model.dart';
import '../services/supabase_service.dart';

/// Repository responsible for loading and updating member profiles.
class ProfileRepository {
  /// Creates a [ProfileRepository].
  ProfileRepository({required SupabaseService supabaseService})
      : _service = supabaseService;

  final SupabaseService _service;

  /// Loads the profile for [userId], or `null` if not yet created.
  Future<AppProfile?> getProfile(String userId) async {
    final json = await _service.fetchProfile(userId);
    if (json == null) return null;
    return ProfileApiModel.fromJson(json).toDomain();
  }

  /// Updates the signed-in user's profile details and returns the saved [AppProfile].
  Future<AppProfile> saveProfile({
    required String userId,
    required String displayName,
    required String campusTag,
    String bio = '',
    String? username,
    Uint8List? avatarBytes,
    String? avatarFileName,
  }) async {
    String? avatarUrl;
    if (avatarBytes != null && avatarFileName != null) {
      final ext = p.extension(avatarFileName).toLowerCase();
      final sanitizedExt = ext.isEmpty ? '.jpg' : ext;
      final storagePath =
          '$userId/avatar_${DateTime.now().millisecondsSinceEpoch}$sanitizedExt';
      avatarUrl = await _service.uploadBytes(
        storagePath: storagePath,
        bytes: avatarBytes,
        contentType: lookupMimeType(avatarFileName) ?? 'image/jpeg',
      );
    }

    final json = await _service.upsertProfile(
      userId: userId,
      displayName: displayName,
      campusTag: campusTag,
      bio: bio,
      username: username,
      avatarUrl: avatarUrl,
    );
    return ProfileApiModel.fromJson(json).toDomain();
  }
}
