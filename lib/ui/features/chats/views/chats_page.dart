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
import '../view_models/chats_view_model.dart';
import 'chat_thread_page.dart';

/// Liquid-glass Direct Messages inbox and campus member directory.
class ChatsPage extends StatefulWidget {
  /// Creates a [ChatsPage].
  const ChatsPage({
    super.key,
    required this.viewModel,
    required this.chatRepository,
    required this.authRepository,
    required this.profileRepository,
    required this.feedRepository,
    required this.feedViewModel,
    required this.onEnsureSignedIn,
  });

  /// Shared inbox view model also powering unread badges in the dock.
  final ChatsViewModel viewModel;

  /// Repository for direct messaging.
  final ChatRepository chatRepository;

  /// Repository for session checks.
  final AuthRepository authRepository;

  /// Repository for profile directory lookups.
  final ProfileRepository profileRepository;

  /// Repository passed through when opening a member's profile from a chat.
  final FeedRepository feedRepository;

  /// Shared feed view model passed through when opening a member's profile.
  final FeedViewModel feedViewModel;

  /// Prompts the user to sign in when signed out.
  final Future<bool> Function() onEnsureSignedIn;

  @override
  State<ChatsPage> createState() => _ChatsPageState();
}

class _ChatsPageState extends State<ChatsPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openThread(AppProfile peer) async {
    if (!await widget.onEnsureSignedIn() || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatThreadPage(
          peer: peer,
          chatRepository: widget.chatRepository,
          authRepository: widget.authRepository,
          profileRepository: widget.profileRepository,
          feedRepository: widget.feedRepository,
          feedViewModel: widget.feedViewModel,
        ),
      ),
    );
    if (mounted) {
      await widget.viewModel.refresh(silent: true);
    }
  }

  Future<void> _openNewChatSheet() async {
    if (!await widget.onEnsureSignedIn() || !mounted) return;
    final members = widget.viewModel.filteredDirectory;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SizedBox(
          height: MediaQuery.of(sheetContext).size.height * 0.62,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Semantics(
                    header: true,
                    child: Text(
                      'New Message',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: members.isEmpty
                    ? Center(
                        child: Text(
                          'No other members found yet.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(14),
                        itemCount: members.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (_, index) {
                          final person = members[index];
                          return _MemberChatTile(
                            profile: person,
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              _openThread(person);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final local = dt.toLocal();
    if (now.difference(local).inHours < 24 && now.day == local.day) {
      return DateFormat('h:mm a').format(local);
    }
    return DateFormat('MMM d').format(local);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        if (!widget.viewModel.isSignedIn) {
          return Scaffold(
            backgroundColor: Colors.transparent,
            extendBodyBehindAppBar: true,
            appBar: LiquidGlassAppBar(
              title: Semantics(
                header: true,
                child: Text(
                  'Chats',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
            ),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 110),
                    child: LiquidGlassSurface(
                      borderRadius: 24,
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 28,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Semantics(
                            header: true,
                            child: Text(
                              'Direct Messages',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Sign in to chat 1-on-1 with classmates, creators, and friends you follow.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: widget.onEnsureSignedIn,
                              child: const Text('Sign In to Chat'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        final threads = widget.viewModel.threads;
        final threadPeerIds = threads.map((t) => t.peer.id).toSet();
        final suggestedMembers = widget.viewModel.filteredDirectory
            .where((m) => !threadPeerIds.contains(m.id))
            .take(12)
            .toList(growable: false);

        return Scaffold(
          backgroundColor: Colors.transparent,
          extendBodyBehindAppBar: true,
          appBar: LiquidGlassAppBar(
            title: Semantics(
              header: true,
              child: Text(
                'Chats',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Start new chat',
                onPressed: _openNewChatSheet,
                icon: const Icon(Icons.edit_square),
              ),
            ],
          ),
          body: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: RefreshIndicator(
                  onRefresh: widget.viewModel.refresh,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 118),
                    children: [
                      LiquidGlassSurface(
                        borderRadius: 18,
                        blurSigma: 18,
                        padding: const EdgeInsets.all(4),
                        child: TextField(
                          controller: _searchController,
                          onChanged: widget.viewModel.setSearchQuery,
                          decoration: InputDecoration(
                            labelText: 'Search chats & people',
                            hintText: 'Name, @handle, or message...',
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: widget.viewModel.searchQuery.isNotEmpty
                                ? IconButton(
                                    tooltip: 'Clear chat search',
                                    onPressed: () {
                                      _searchController.clear();
                                      widget.viewModel.setSearchQuery('');
                                    },
                                    icon: const Icon(Icons.close_rounded),
                                  )
                                : null,
                          ),
                        ),
                      ),
                      if (widget.viewModel.errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            widget.viewModel.errorMessage!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.error,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      if (widget.viewModel.isLoading && threads.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(40),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else ...[
                        Semantics(
                          header: true,
                          child: Text(
                            'Messages',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (threads.isEmpty)
                          LiquidGlassSurface(
                            borderRadius: 20,
                            padding: const EdgeInsets.all(22),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.mark_chat_unread_outlined,
                                  size: 32,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'No conversations yet',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Tap a member below or visit someone’s profile and hit Message.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          for (var i = 0; i < threads.length; i++) ...[
                            if (i > 0) const SizedBox(height: 8),
                            _ThreadTile(
                              thread: threads[i],
                              isMineLast: threads[i].lastMessage.senderId ==
                                  widget.viewModel.currentUserId,
                              formattedTime:
                                  _formatDate(threads[i].lastMessage.createdAt),
                              onTap: () => _openThread(threads[i].peer),
                            ),
                          ],
                        if (suggestedMembers.isNotEmpty) ...[
                          const SizedBox(height: 22),
                          Semantics(
                            header: true,
                            child: Text(
                              'People on OpenCampus',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          for (var i = 0;
                              i < suggestedMembers.length;
                              i++) ...[
                            if (i > 0) const SizedBox(height: 8),
                            _MemberChatTile(
                              profile: suggestedMembers[i],
                              onTap: () => _openThread(suggestedMembers[i]),
                            ),
                          ],
                        ],
                      ],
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
}

class _ThreadTile extends StatelessWidget {
  const _ThreadTile({
    required this.thread,
    required this.isMineLast,
    required this.formattedTime,
    required this.onTap,
  });

  final ChatThreadSummary thread;
  final bool isMineLast;
  final String formattedTime;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasUnread = thread.unreadCount > 0;
    final preview = isMineLast
        ? 'You: ${thread.lastMessage.body}'
        : thread.lastMessage.body;

    return LiquidGlassSurface(
      borderRadius: 18,
      blurSigma: 14,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 54),
        child: Row(
          children: [
            UserAvatar(
              name: thread.peer.primaryLabel,
              avatarUrl: thread.peer.avatarUrl,
              radius: 23,
              decorative: true,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          thread.peer.primaryLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formattedTime,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: hasUnread
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurfaceVariant,
                          fontWeight:
                              hasUnread ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight:
                                hasUnread ? FontWeight.w700 : FontWeight.w400,
                            color: hasUnread
                                ? theme.colorScheme.onSurface
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (hasUnread) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${thread.unreadCount}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberChatTile extends StatelessWidget {
  const _MemberChatTile({
    required this.profile,
    required this.onTap,
  });

  final AppProfile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LiquidGlassSurface(
      borderRadius: 18,
      blurSigma: 14,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            UserAvatar(
              name: profile.primaryLabel,
              avatarUrl: profile.avatarUrl,
              radius: 21,
              decorative: true,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.primaryLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    profile.campusTag.trim().isNotEmpty
                        ? '${profile.handleLabel} • ${profile.campusTag.trim()}'
                        : profile.handleLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chat_bubble_outline_rounded,
              size: 18,
              color: theme.colorScheme.primary,
            ),
          ],
        ),
      ),
    );
  }
}
