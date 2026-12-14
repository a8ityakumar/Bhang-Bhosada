import 'package:flutter/foundation.dart';

/// Privilege tier assigned to an OpenCampus member profile.
enum ProfileRole {
  /// Full platform owner: can assign Admins, verify members, and moderate everything.
  owner('owner', 'Owner'),

  /// Trusted campus/community moderator: can pin posts and remove any post or comment.
  admin('admin', 'Admin'),

  /// Standard community member.
  member('member', 'Member');

  const ProfileRole(this.dbValue, this.label);

  /// Database column value stored in `public.profiles.role`.
  final String dbValue;

  /// Human-readable display label.
  final String label;

  /// Whether this role has platform Owner privileges.
  bool get isOwner => this == ProfileRole.owner;

  /// Whether this role has Admin privileges.
  bool get isAdmin => this == ProfileRole.admin;

  /// Whether this role has staff moderation powers (`owner` or `admin`).
  bool get isStaff => this == ProfileRole.owner || this == ProfileRole.admin;

  /// Parses [raw] into a [ProfileRole], defaulting to [ProfileRole.member].
  static ProfileRole fromDbValue(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    for (final role in ProfileRole.values) {
      if (role.dbValue == normalized) return role;
    }
    return ProfileRole.member;
  }
}

/// Immutable domain model representing a public member profile.
@immutable
class AppProfile {
  /// Creates an [AppProfile].
  const AppProfile({
    required this.id,
    required this.displayName,
    this.username,
    this.campusTag = '',
    this.bio = '',
    this.statusNote = '',
    this.websiteUrl = '',
    this.avatarUrl,
    this.bannerUrl,
    this.role = ProfileRole.member,
    this.isVerified = false,
  });

  /// The unique user identifier matching `auth.users.id`.
  final String id;

  /// The display name shown next to posts and comments.
  final String displayName;

  /// The optional unique handle without an `@` prefix.
  final String? username;

  /// An optional college, major, or community label.
  final String campusTag;

  /// A short optional profile bio.
  final String bio;

  /// Short Instagram-style floating bubble note shown above the avatar.
  final String statusNote;

  /// Optional external link shown on the profile header.
  final String websiteUrl;

  /// An optional public avatar image URL.
  final String? avatarUrl;

  /// An optional public header banner image URL.
  final String? bannerUrl;

  /// Profile privilege tier (`owner`, `admin`, or `member`).
  final ProfileRole role;

  /// Whether this profile carries a verified badge.
  final bool isVerified;

  /// Convenience flag for Owner-only UI and controls.
  bool get isOwner => role.isOwner;

  /// Convenience flag for Admin role checks.
  bool get isAdmin => role.isAdmin;

  /// Convenience flag for staff moderation powers (Owner or Admin).
  bool get isStaff => role.isStaff;

  /// Whether any role/verification badge should render alongside the identity.
  bool get hasBadge => isVerified || role.isStaff;

  /// The best human-readable label for this member.
  String get primaryLabel {
    if (displayName.trim().isNotEmpty) return displayName.trim();
    if (username != null && username!.trim().isNotEmpty) {
      return '@${username!.trim()}';
    }
    return 'Member';
  }

  /// Returns a handle string prefixed with `@`, falling back to [primaryLabel].
  String get handleLabel {
    if (username != null && username!.trim().isNotEmpty) {
      return '@${username!.trim()}';
    }
    return primaryLabel;
  }

  /// Returns a copy with selectively replaced fields.
  AppProfile copyWith({
    String? displayName,
    String? username,
    String? campusTag,
    String? bio,
    String? statusNote,
    String? websiteUrl,
    String? avatarUrl,
    String? bannerUrl,
    bool clearBanner = false,
    ProfileRole? role,
    bool? isVerified,
  }) {
    return AppProfile(
      id: id,
      displayName: displayName ?? this.displayName,
      username: username ?? this.username,
      campusTag: campusTag ?? this.campusTag,
      bio: bio ?? this.bio,
      statusNote: statusNote ?? this.statusNote,
      websiteUrl: websiteUrl ?? this.websiteUrl,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bannerUrl: clearBanner ? null : (bannerUrl ?? this.bannerUrl),
      role: role ?? this.role,
      isVerified: isVerified ?? this.isVerified,
    );
  }
}
