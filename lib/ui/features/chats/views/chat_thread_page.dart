import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/chat_repository.dart';
import '../../../../data/repositories/feed_repository.dart';
import '../../../../data/repositories/profile_repository.dart';
import '../../../../domain/models/app_profile.dart';
import '../../../../domain/models/direct_message.dart';
import '../../../core/widgets/liquid_glass.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../feed/view_models/feed_view_model.dart';
import '../../profile/views/author_profile_page.dart';
import '../view_models/chat_thread_view_model.dart';

/// Real-time 1-on-1 liquid-glass direct message thread with [peer].
class ChatThreadPage extends StatefulWidget {
  /// Creates a [ChatThreadPage].
  const ChatThreadPage({
    super.key,
    required this.peer,
    required this.chatRepository,
    required this.authRepository,
    this.profileRepository,
    this.feedRepository,
    this.feedViewModel,
  });

  /// The member on the other side of this direct message conversation.
  final AppProfile peer;

  /// Repository handling direct messages.
  final ChatRepository chatRepository;

  /// Repository providing current user identity.
  final AuthRepository authRepository;

  /// Optional profile repository to pass through when opening [peer]'s profile.
  final ProfileRepository? profileRepository;

  /// Optional feed repository to pass through when opening [peer]'s profile.
  final FeedRepository? feedRepository;

  /// Optional feed view model to pass through when opening [peer]'s profile.
  final FeedViewModel? feedViewModel;

  @override
  State<ChatThreadPage> createState() => _ChatThreadPageState();
}

class _ChatThreadPageState extends State<ChatThreadPage> {
  late final ChatThreadViewModel _viewModel;
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  int _lastRenderedCount = 0;

  @override
  void initState() {
    super.initState();
    final myId = widget.authRepository.currentUser?.id ?? '';
    _viewModel = ChatThreadViewModel(
      peer: widget.peer,
      chatRepository: widget.chatRepository,
      currentUserId: myId,
    )..initialize();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _messageController.text;
    if (text.trim().isEmpty) return;
    _messageController.clear();
    final ok = await _viewModel.sendMessage(text);
    if (ok && mounted) {
      _scrollToBottom();
    } else if (!ok && mounted) {
      _messageController.text = text;
    }
  }

  void _openPeerProfile() {
    if (widget.feedRepository == null || widget.feedViewModel == null) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AuthorProfilePage(
          author: widget.peer,
          feedRepository: widget.feedRepository!,
          authRepository: widget.authRepository,
          feedViewModel: widget.feedViewModel!,
          profileRepository: widget.profileRepository,
          chatRepository: widget.chatRepository,
          onEnsureSignedIn: () async => widget.authRepository.isSignedIn,
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) => DateFormat('h:mm a').format(dt.toLocal());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final canOpenProfile =
        widget.feedRepository != null && widget.feedViewModel != null;

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final messages = _viewModel.messages;
        if (messages.length != _lastRenderedCount) {
          _lastRenderedCount = messages.length;
          _scrollToBottom();
        }

        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: LiquidGlassAppBar(
            title: Semantics(
              header: true,
              button: canOpenProfile,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: canOpenProfile ? _openPeerProfile : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      UserAvatar(
                        name: widget.peer.primaryLabel,
                        avatarUrl: widget.peer.avatarUrl,
                        radius: 17,
                        decorative: true,
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.peer.primaryLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              widget.peer.handleLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          body: LiquidBackground(
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Column(
                    children: [
                      Expanded(
                        child: _buildMessagesBody(
                          context,
                          theme,
                          isDark,
                          messages,
                        ),
                      ),
                      if (_viewModel.errorMessage != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              _viewModel.errorMessage!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.error,
                              ),
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                        child: LiquidGlassSurface(
                          borderRadius: 28,
                          blurSigma: 22,
                          padding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _messageController,
                                  textInputAction: TextInputAction.send,
                                  minLines: 1,
                                  maxLines: 4,
                                  onSubmitted: (_) => _send(),
                                  decoration: const InputDecoration(
                                    labelText: 'Message',
                                    hintText: 'Write a message...',
                                    filled: false,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    contentPadding:
                                        EdgeInsets.symmetric(vertical: 10),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton.filled(
                                tooltip: 'Send message',
                                onPressed: _viewModel.isSending ? null : _send,
                                icon: _viewModel.isSending
                                    ? SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: theme.colorScheme.onPrimary,
                                        ),
                                      )
                                    : const Icon(Icons.arrow_upward_rounded),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMessagesBody(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    List<DirectMessage> messages,
  ) {
    if (_viewModel.isLoading && messages.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: LiquidGlassSurface(
            borderRadius: 24,
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                UserAvatar(
                  name: widget.peer.primaryLabel,
                  avatarUrl: widget.peer.avatarUrl,
                  radius: 30,
                ),
                const SizedBox(height: 12),
                Text(
                  widget.peer.primaryLabel,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (widget.peer.campusTag.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    widget.peer.campusTag.trim(),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Text(
                  'Say hello and start a direct conversation.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final msg = messages[index];
        final isMine = msg.senderId == _viewModel.currentUserId;
        final bubbleBg = isMine
            ? theme.colorScheme.primary
            : (isDark
                ? Colors.white.withValues(alpha: 0.12)
                : Colors.white.withValues(alpha: 0.85));
        final bubbleFg =
            isMine ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface;
        final timeColor = isMine
            ? theme.colorScheme.onPrimary.withValues(alpha: 0.82)
            : theme.colorScheme.onSurfaceVariant;

        return Align(
          alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.76,
            ),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: bubbleBg,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isMine ? 18 : 6),
                  bottomRight: Radius.circular(isMine ? 6 : 18),
                ),
                border: isMine
                    ? null
                    : Border.all(
                        color: theme.colorScheme.outlineVariant
                            .withValues(alpha: 0.5),
                      ),
              ),
              child: Column(
                crossAxisAlignment:
                    isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    msg.body,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: bubbleFg,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTime(msg.createdAt),
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10,
                      color: timeColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
