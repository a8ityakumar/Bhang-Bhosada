import 'package:flutter/foundation.dart';

import 'app_profile.dart';

/// Immutable domain model representing a 1-on-1 direct message between members.
@immutable
class DirectMessage {
  /// Creates a [DirectMessage].
  const DirectMessage({
    required this.id,
    required this.senderId,
    required this.recipientId,
    required this.body,
    required this.createdAt,
    this.readAt,
  });

  /// Unique message identifier.
  final String id;

  /// Profile ID of the user who sent this message.
  final String senderId;

  /// Profile ID of the user receiving this message.
  final String recipientId;

  /// Plain-text message content.
  final String body;

  /// UTC timestamp when the message was created.
  final DateTime createdAt;

  /// Timestamp when the recipient opened the thread, or `null` if unread.
  final DateTime? readAt;

  /// Returns `true` when this message has not been marked read.
  bool get isUnread => readAt == null;

  /// Returns a copy with selectively updated fields.
  DirectMessage copyWith({
    DateTime? readAt,
  }) {
    return DirectMessage(
      id: id,
      senderId: senderId,
      recipientId: recipientId,
      body: body,
      createdAt: createdAt,
      readAt: readAt ?? this.readAt,
    );
  }
}

/// Conversation summary pairing another member's [AppProfile] with latest activity.
@immutable
class ChatThreadSummary {
  /// Creates a [ChatThreadSummary].
  const ChatThreadSummary({
    required this.peer,
    required this.lastMessage,
    this.unreadCount = 0,
  });

  /// The other member in the 1-on-1 conversation.
  final AppProfile peer;

  /// Most recent message exchanged with [peer].
  final DirectMessage lastMessage;

  /// Count of unread incoming messages from [peer].
  final int unreadCount;
}
