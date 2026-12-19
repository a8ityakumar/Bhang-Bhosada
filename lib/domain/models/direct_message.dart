import 'package:flutter/foundation.dart';

import 'app_profile.dart';
import 'user_presence.dart';

/// A single direct message row from `public.direct_messages`.
@immutable
class DirectMessage {
  /// Creates a [DirectMessage].
  const DirectMessage({
    required this.id,
    required this.senderId,
    required this.recipientId,
    required this.body,
    required this.createdAt,
  });

  /// Constructs a [DirectMessage] from a Supabase JSON map.
  factory DirectMessage.fromJson(Map<String, dynamic> json) {
    final rawCreated = json['created_at'];
    final parsed = rawCreated is String
        ? (DateTime.tryParse(rawCreated)?.toLocal() ?? DateTime.now())
        : DateTime.now();
    return DirectMessage(
      id: json['id']?.toString() ?? '',
      senderId: json['sender_id']?.toString() ?? '',
      recipientId: json['recipient_id']?.toString() ?? '',
      body: (json['body'] as String?) ?? '',
      createdAt: parsed,
    );
  }

  /// Message UUID.
  final String id;

  /// Sender user UUID.
  final String senderId;

  /// Recipient user UUID.
  final String recipientId;

  /// Message text body (1–2000 characters).
  final String body;

  /// Local creation timestamp.
  final DateTime createdAt;

  /// Returns whether this message was authored by [currentUserId].
  bool isMine(String? currentUserId) =>
      currentUserId != null && senderId == currentUserId;
}

/// Summary row shown in the Chats inbox list.
@immutable
class ChatConversationSummary {
  /// Creates a [ChatConversationSummary].
  const ChatConversationSummary({
    required this.peer,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.lastMessageIsMine,
    this.presence,
  });

  /// Conversation partner profile.
  final AppProfile peer;

  /// Body text of the most recent message.
  final String lastMessage;

  /// Timestamp of the most recent message.
  final DateTime lastMessageAt;

  /// True when the signed-in user sent the most recent message.
  final bool lastMessageIsMine;

  /// Optional online / last-seen presence for [peer] (`null` when hidden/unavailable).
  final UserPresence? presence;

  /// Returns a copy with updated [presence].
  ChatConversationSummary copyWith({
    AppProfile? peer,
    String? lastMessage,
    DateTime? lastMessageAt,
    bool? lastMessageIsMine,
    UserPresence? presence,
  }) {
    return ChatConversationSummary(
      peer: peer ?? this.peer,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      lastMessageIsMine: lastMessageIsMine ?? this.lastMessageIsMine,
      presence: presence ?? this.presence,
    );
  }

  /// Compact preview text prefixed with `You: ` when sent by the caller.
  String get previewText =>
      lastMessageIsMine ? 'You: $lastMessage' : lastMessage;

  /// True when the peer has presence sharing enabled and was seen in the last 2 minutes.
  bool get isPeerOnline => presence?.isOnlineAt() ?? false;
}
