import 'app_profile.dart';

/// Lightweight local snapshot of a signed-in OpenCampus account used for fast
/// multi-account switching via saved Supabase refresh tokens.
class SavedAccount {
  /// Creates a [SavedAccount].
  const SavedAccount({
    required this.id,
    required this.refreshToken,
    required this.lastUsedAt,
    this.email,
    this.displayName,
    this.username,
    this.avatarUrl,
    this.role = ProfileRole.member,
    this.isVerified = false,
  });

  /// Supabase Auth user UUID (`profiles.id`).
  final String id;

  /// Latest Supabase refresh token for restoring this session locally.
  final String refreshToken;

  /// Last time this account was active or authenticated on this device.
  final DateTime lastUsedAt;

  /// Email address associated with the account, if any.
  final String? email;

  /// Member display name.
  final String? displayName;

  /// Member `@username` handle without leading `@`.
  final String? username;

  /// Public URL of the member's profile photo (DP).
  final String? avatarUrl;

  /// Cached privilege role (`owner`, `admin`, `member`).
  final ProfileRole role;

  /// Cached verified badge flag.
  final bool isVerified;

  /// Human-friendly display title for rows and avatar fallback initials.
  String get primaryLabel {
    final name = displayName?.trim() ?? '';
    if (name.isNotEmpty) return name;
    final handle = username?.trim() ?? '';
    if (handle.isNotEmpty) return '@$handle';
    final mail = email?.trim() ?? '';
    if (mail.contains('@')) return mail.split('@').first;
    if (mail.isNotEmpty) return mail;
    return 'OpenCampus Member';
  }

  /// Secondary handle or email label shown beneath [primaryLabel].
  String get handleLabel {
    final handle = username?.trim() ?? '';
    if (handle.isNotEmpty) return '@$handle';
    final mail = email?.trim() ?? '';
    if (mail.isNotEmpty) return mail;
    return 'Member';
  }

  /// Creates a [SavedAccount] from persisted JSON.
  factory SavedAccount.fromJson(Map<String, dynamic> json) {
    final parsedDate = DateTime.tryParse(
          json['last_used_at']?.toString() ?? '',
        ) ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    return SavedAccount(
      id: (json['id'] ?? '').toString(),
      refreshToken: (json['refresh_token'] ?? '').toString(),
      lastUsedAt: parsedDate,
      email: json['email']?.toString(),
      displayName: json['display_name']?.toString(),
      username: json['username']?.toString(),
      avatarUrl: json['avatar_url']?.toString(),
      role: ProfileRole.fromDbValue(json['role']?.toString()),
      isVerified: json['is_verified'] == true,
    );
  }

  /// Serializes this [SavedAccount] for local persistence.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'refresh_token': refreshToken,
      'last_used_at': lastUsedAt.toUtc().toIso8601String(),
      'email': email,
      'display_name': displayName,
      'username': username,
      'avatar_url': avatarUrl,
      'role': role.dbValue,
      'is_verified': isVerified,
    };
  }

  /// Returns a copy with updated metadata or tokens.
  SavedAccount copyWith({
    String? refreshToken,
    DateTime? lastUsedAt,
    String? email,
    String? displayName,
    String? username,
    String? avatarUrl,
    ProfileRole? role,
    bool? isVerified,
  }) {
    return SavedAccount(
      id: id,
      refreshToken: refreshToken ?? this.refreshToken,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      role: role ?? this.role,
      isVerified: isVerified ?? this.isVerified,
    );
  }
}
