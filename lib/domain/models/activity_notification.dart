import 'package:flutter/foundation.dart';

import 'app_profile.dart';

/// Category of activity surfaced in the Home notifications sheet.
enum ActivityKind {
  /// Another member liked one of your posts.
  like,

  /// Another member commented on one of your posts.
  comment,

  /// Another member started following you.
  follow,
}

/// Immutable notification item representing a like, comment, or new follower.
@immutable
class ActivityNotification {
  /// Creates an [ActivityNotification].
  const ActivityNotification({
    required this.id,
    required this.kind,
    required this.actor,
    required this.createdAt,
    this.postId,
    this.commentId,
    this.postPreview,
    this.commentBody,
    this.isRead = false,
  });

  /// Deterministic notification identifier.
  final String id;

  /// Interaction type (`like`, `comment`, or `follow`).
  final ActivityKind kind;

  /// Member who triggered this notification.
  final AppProfile actor;

  /// Timestamp when the interaction occurred.
  final DateTime createdAt;

  /// Related post ID when [kind] is `like` or `comment`.
  final String? postId;

  /// Related comment ID when [kind] is `comment`.
  final String? commentId;

  /// Short snippet or filename from the target post.
  final String? postPreview;

  /// Comment text excerpt when [kind] is `comment`.
  final String? commentBody;

  /// Whether this notification has been read by the recipient.
  final bool isRead;

  /// Returns a copy with [isRead] updated.
  ActivityNotification copyWith({bool? isRead}) {
    return ActivityNotification(
      id: id,
      kind: kind,
      actor: actor,
      createdAt: createdAt,
      postId: postId,
      commentId: commentId,
      postPreview: postPreview,
      commentBody: commentBody,
      isRead: isRead ?? this.isRead,
    );
  }
}
