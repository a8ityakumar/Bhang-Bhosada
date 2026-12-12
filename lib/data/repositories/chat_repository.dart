import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/app_profile.dart';
import '../../domain/models/direct_message.dart';
import '../models/direct_message_api_model.dart';
import '../models/profile_api_model.dart';
import '../services/supabase_service.dart';

/// Repository handling direct-message conversations, unread counts, and realtime sync.
class ChatRepository {
  /// Creates a [ChatRepository].
  ChatRepository({required SupabaseService supabaseService})
      : _service = supabaseService;

  final SupabaseService _service;

  /// Loads inbox conversation summaries for the signed-in user, newest first.
  Future<List<ChatThreadSummary>> getThreads() async {
    final myId = _service.currentUser?.id;
    if (myId == null) return const <ChatThreadSummary>[];

    final messageRows = await _service.fetchMyMessages(myId);
    if (messageRows.isEmpty) return const <ChatThreadSummary>[];

    final messages = messageRows
        .map((row) => DirectMessageApiModel.fromJson(row).toDomain())
        .toList(growable: false);

    final latestByPeer = <String, DirectMessage>{};
    final unreadByPeer = <String, int>{};

    for (final msg in messages) {
      final peerId = msg.senderId == myId ? msg.recipientId : msg.senderId;
      latestByPeer.putIfAbsent(peerId, () => msg);
      if (msg.recipientId == myId && msg.isUnread) {
        unreadByPeer[peerId] = (unreadByPeer[peerId] ?? 0) + 1;
      }
    }

    final peerIds = latestByPeer.keys.toList(growable: false);
    final profileRows = await _service.fetchProfilesByIds(peerIds);
    final profileMap = <String, AppProfile>{
      for (final row in profileRows)
        row['id'] as String: ProfileApiModel.fromJson(row).toDomain(),
    };

    final threads = <ChatThreadSummary>[];
    for (final peerId in peerIds) {
      final lastMessage = latestByPeer[peerId]!;
      final peer = profileMap[peerId] ??
          AppProfile(id: peerId, displayName: 'Member');
      threads.add(
        ChatThreadSummary(
          peer: peer,
          lastMessage: lastMessage,
          unreadCount: unreadByPeer[peerId] ?? 0,
        ),
      );
    }

    threads.sort(
      (a, b) => b.lastMessage.createdAt.compareTo(a.lastMessage.createdAt),
    );
    return threads;
  }

  /// Loads the 1-on-1 message history between the current user and [peerId].
  Future<List<DirectMessage>> getMessagesWith(String peerId) async {
    final myId = _service.currentUser?.id;
    if (myId == null) return const <DirectMessage>[];

    final rows = await _service.fetchMessagesBetween(
      myId: myId,
      otherId: peerId,
    );
    return rows
        .map((row) => DirectMessageApiModel.fromJson(row).toDomain())
        .toList(growable: false);
  }

  /// Sends a text message to [recipientId] and returns the created [DirectMessage].
  Future<DirectMessage> sendMessage({
    required String recipientId,
    required String body,
  }) async {
    final myId = _service.currentUser?.id;
    if (myId == null) {
      throw StateError('Sign in required to send messages.');
    }

    final row = await _service.sendDirectMessage(
      senderId: myId,
      recipientId: recipientId,
      body: body,
    );
    return DirectMessageApiModel.fromJson(row).toDomain();
  }

  /// Marks all incoming unread messages from [peerId] as read.
  Future<void> markThreadRead(String peerId) async {
    final myId = _service.currentUser?.id;
    if (myId == null) return;
    await _service.markConversationRead(myId: myId, senderId: peerId);
  }

  /// Subscribes to live changes on `public.direct_messages`.
  RealtimeChannel watchMessages(
    String channelKey,
    void Function() onChanged,
  ) {
    return _service.subscribeToDirectMessages(channelKey, onChanged);
  }
}
