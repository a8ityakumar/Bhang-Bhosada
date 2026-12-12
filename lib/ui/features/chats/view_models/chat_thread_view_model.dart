import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../data/repositories/chat_repository.dart';
import '../../../../domain/models/app_profile.dart';
import '../../../../domain/models/direct_message.dart';

/// ViewModel managing a 1-on-1 real-time direct message thread with [peer].
class ChatThreadViewModel extends ChangeNotifier {
  /// Creates a [ChatThreadViewModel].
  ChatThreadViewModel({
    required this.peer,
    required ChatRepository chatRepository,
    required this.currentUserId,
  }) : _chatRepository = chatRepository;

  /// The member on the other end of this conversation.
  final AppProfile peer;

  /// ID of the signed-in user viewing this thread.
  final String currentUserId;

  final ChatRepository _chatRepository;
  RealtimeChannel? _channel;

  List<DirectMessage> _messages = const <DirectMessage>[];
  bool _isLoading = true;
  bool _isSending = false;
  String? _errorMessage;

  /// Chronologically ordered messages between the current user and [peer].
  List<DirectMessage> get messages => _messages;

  /// Whether initial message load is running.
  bool get isLoading => _isLoading;

  /// Whether a message send request is currently active.
  bool get isSending => _isSending;

  /// Latest thread error message, if any.
  String? get errorMessage => _errorMessage;

  /// Subscribes to live updates and loads conversation messages.
  Future<void> initialize() async {
    _channel ??= _chatRepository.watchMessages(
      'thread_${peer.id}',
      () => load(silent: true),
    );
    await load();
  }

  /// Loads thread messages and marks incoming messages as read.
  Future<void> load({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final fetched = await _chatRepository.getMessagesWith(peer.id);
      _messages = fetched;
      _errorMessage = null;
      await _chatRepository.markThreadRead(peer.id);
    } on PostgrestException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Could not load conversation.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Sends [text] to [peer] and appends the saved message immediately.
  Future<bool> sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _isSending) return false;

    _isSending = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final sent = await _chatRepository.sendMessage(
        recipientId: peer.id,
        body: trimmed,
      );
      if (!_messages.any((m) => m.id == sent.id)) {
        _messages = <DirectMessage>[..._messages, sent];
      }
      return true;
    } on PostgrestException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'Message failed to send.';
      return false;
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }
}
