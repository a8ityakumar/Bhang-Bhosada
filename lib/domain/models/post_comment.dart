import 'package:flutter/foundation.dart';

import 'app_profile.dart';

/// Immutable domain model representing a comment on a [Post].
@immutable
class PostComment {
  /// Creates a [PostComment].
  const PostComment({
    required this.id,
    required this.postId,
    required this.authorId,
    required this.author,
    required this.body,
    required this.createdAt,
  });

  /// The unique comment identifier.
  final String id;

  /// The identifier of the parent post.
  final String postId;

  /// The identifier of the comment author.
  final String authorId;

  /// The resolved author profile summary.
  final AppProfile author;

  /// The comment text content.
  final String body;

  /// The creation timestamp.
  final DateTime createdAt;
}
