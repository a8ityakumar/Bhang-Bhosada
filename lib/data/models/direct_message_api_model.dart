import '../../domain/models/direct_message.dart';

/// Raw PostgREST DTO for a row in `public.direct_messages`.
class DirectMessageApiModel {
  /// Creates a [DirectMessageApiModel].
  const DirectMessageApiModel({
    required this.id,
    required this.senderId,
    required this.recipientId,
    required this.body,
    required this.createdAt,
    this.readAt,
  });

  /// Parses a Supabase row into a [DirectMessageApiModel].
  factory DirectMessageApiModel.fromJson(Map<String, dynamic> json) {
    final readRaw = json['read_at'] as String?;
    return DirectMessageApiModel(
      id: json['id'] as String,
      senderId: json['sender_id'] as String,
      recipientId: json['recipient_id'] as String,
      body: (json['body'] as String?) ?? '',
      createdAt: DateTime.parse(json['created_at'] as String),
      readAt: readRaw != null ? DateTime.tryParse(readRaw) : null,
    );
  }

  /// Unique message identifier.
  final String id;

  /// Sender user ID.
  final String senderId;

  /// Recipient user ID.
  final String recipientId;

  /// Plain-text message content.
  final String body;

  /// Creation timestamp.
  final DateTime createdAt;

  /// Optional read timestamp.
  final DateTime? readAt;

  /// Converts this DTO into an immutable [DirectMessage] domain entity.
  DirectMessage toDomain() {
    return DirectMessage(
      id: id,
      senderId: senderId,
      recipientId: recipientId,
      body: body,
      createdAt: createdAt,
      readAt: readAt,
    );
  }
}
