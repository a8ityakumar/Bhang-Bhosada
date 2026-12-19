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
    this.readAt,
  });

  /// Constructs a [DirectMessage] from a Supabase JSON map.
  factory DirectMessage.fromJson(Map<String, dynamic> json) {
    final rawCreated = json['created_at'];
    final parsedCreated = rawCreated is String
        ? (DateTime.tryParse(rawCreated)?.toLocal() ?? DateTime.now())
        : DateTime.now();
    final rawRead = json['read_at'];
    final parsedRead =
        rawRead is String && rawRead.trim().isNotEmpty
            ? DateTime.tryParse(rawRead)?.toLocal()
            : null;
    return DirectMessage(
      id: json['id']?.toString() ?? '',
      senderId: json['sender_id']?.toString() ?? '',
      recipientId: json['recipient_id']?.toString() ?? '',
      body: (json['body'] as String?) ?? '',
      createdAt: parsedCreated,
      readAt: parsedRead,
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

  /// Local timestamp when the recipient marked this message as read (`null` if unread).
  final DateTime? readAt;

  /// Returns a copy with updated fields.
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

  /// Returns whether this message was authored by [currentUserId].
  bool isMine(String? currentUserId) =>
      currentUserId != null && senderId == currentUserId;

  /// True when the recipient has seen this message.
  bool get isRead => readAt != null;

  /// Formats a human-readable read receipt label like `"Seen 5m ago"`.
  static String formatSeenLabel(DateTime readAt, [DateTime? now]) {
    final reference = (now ?? DateTime.now()).toLocal();
    final diff = reference.difference(readAt);
    if (diff.inSeconds < 60) return 'Seen just now';
    if (diff.inMinutes < 60) return 'Seen ${diff.inMinutes}m ago';
    if (diff.inHours < 24) return 'Seen ${diff.inHours}h ago';
    if (diff.inDays < 7) return 'Seen ${diff.inDays}d ago';
    return 'Seen ${(diff.inDays / 7).floor()}w ago';
  }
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
    this.unreadCount = 0,
    this.lastMessageReadAt,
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

  /// Number of unread incoming messages from [peer] (`read_at == null`).
  final int unreadCount;

  /// When [peer] read the caller's last sent message (`null` if unread or peer sent last).
  final DateTime? lastMessageReadAt;

  /// Returns a copy with updated fields.
  ChatConversationSummary copyWith({
    AppProfile? peer,
    String? lastMessage,
    DateTime? lastMessageAt,
    bool? lastMessageIsMine,
    UserPresence? presence,
    int? unreadCount,
    DateTime? lastMessageReadAt,
  }) {
    return ChatConversationSummary(
      peer: peer ?? this.peer,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      lastMessageIsMine: lastMessageIsMine ?? this.lastMessageIsMine,
      presence: presence ?? this.presence,
      unreadCount: unreadCount ?? this.unreadCount,
      lastMessageReadAt: lastMessageReadAt ?? this.lastMessageReadAt,
    );
  }

  /// True when the peer sent the latest message and there is at least one unread message.
  bool get hasUnread => !lastMessageIsMine && unreadCount > 0;

  /// True when the caller's last message has been seen by [peer].
  bool get isLastMessageSeen => lastMessageIsMine && lastMessageReadAt != null;

  /// Compact preview text prefixed with `You: ` when sent by the caller.
  String get previewText =>
      lastMessageIsMine ? 'You: $lastMessage' : lastMessage;

  /// True when the peer has presence sharing enabled and was seen in the last 2 minutes.
  bool get isPeerOnline => presence?.isOnlineAt() ?? false;
}
