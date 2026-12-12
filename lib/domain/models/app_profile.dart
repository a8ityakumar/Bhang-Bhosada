import 'package:flutter/foundation.dart';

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
    );
  }
}
