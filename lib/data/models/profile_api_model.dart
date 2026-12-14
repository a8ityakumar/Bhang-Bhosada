import '../../domain/models/app_profile.dart';

/// Raw PostgREST DTO for a row in `public.profiles`.
class ProfileApiModel {
  /// Creates a [ProfileApiModel].
  const ProfileApiModel({
    required this.id,
    required this.displayName,
    this.username,
    required this.campusTag,
    this.bio = '',
    this.statusNote = '',
    this.websiteUrl = '',
    this.avatarUrl,
    this.bannerUrl,
    this.role = ProfileRole.member,
    this.isVerified = false,
  });

  /// Constructs a [ProfileApiModel] from a Supabase JSON map.
  factory ProfileApiModel.fromJson(Map<String, dynamic> json) {
    return ProfileApiModel(
      id: json['id'] as String,
      displayName: (json['display_name'] as String?) ?? '',
      username: json['username'] as String?,
      campusTag: (json['campus_tag'] as String?) ?? '',
      bio: (json['bio'] as String?) ?? '',
      statusNote: (json['status_note'] as String?) ?? '',
      websiteUrl: (json['website_url'] as String?) ?? '',
      avatarUrl: json['avatar_url'] as String?,
      bannerUrl: json['banner_url'] as String?,
      role: ProfileRole.fromDbValue(json['role'] as String?),
      isVerified: json['is_verified'] == true,
    );
  }

  /// Unique user identifier.
  final String id;

  /// User display name.
  final String displayName;

  /// Optional handle.
  final String? username;

  /// Optional college or community label.
  final String campusTag;

  /// Short profile bio.
  final String bio;

  /// Short floating avatar note.
  final String statusNote;

  /// Optional website link.
  final String websiteUrl;

  /// Optional avatar image URL.
  final String? avatarUrl;

  /// Optional profile header banner image URL.
  final String? bannerUrl;

  /// Role tier (`owner`, `admin`, `member`).
  final ProfileRole role;

  /// Verified flag.
  final bool isVerified;

  /// Converts this API model into a clean [AppProfile] domain object.
  AppProfile toDomain() {
    return AppProfile(
      id: id,
      displayName: displayName,
      username: username,
      campusTag: campusTag,
      bio: bio,
      statusNote: statusNote,
      websiteUrl: websiteUrl,
      avatarUrl: avatarUrl,
      bannerUrl: bannerUrl,
      role: role,
      isVerified: isVerified,
    );
  }
}
