import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/chat_repository.dart';
import '../../../../data/repositories/profile_repository.dart';
import '../../../../domain/models/app_profile.dart';
import '../../../../domain/models/direct_message.dart';
import '../../../../domain/models/user_presence.dart';
import '../../../core/widgets/frosted_glass.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../feed/view_models/feed_view_model.dart';
import 'chat_thread_page.dart';

/// Direct-messages inbox matching the minimal OLED Chat layout with live updates and search.
class ChatsPage extends StatefulWidget {
  /// Creates a [ChatsPage].
  const ChatsPage({
    super.key,
    required this.authRepository,
    required this.profileRepository,
    required this.chatRepository,
    required this.feedViewModel,
    required this.onEnsureSignedIn,
    this.onOpenProfileTab,
    this.onLongPressAccount,
  });

  /// Repository supplying active auth session.
  final AuthRepository authRepository;

  /// Repository for searching users and loading presence/suggested members.
  final ProfileRepository profileRepository;

  /// Repository managing direct message conversations and realtime streams.
  final ChatRepository chatRepository;

  /// Shared feed view model for current user profile snapshot.
  final FeedViewModel feedViewModel;

  /// Prompts sign-in when a guest attempts to open chats or start a DM.
  final Future<bool> Function() onEnsureSignedIn;

  /// Optional callback when tapping the left account avatar.
  final VoidCallback? onOpenProfileTab;

  /// Optional callback when long-pressing the left account avatar to switch accounts.
  final VoidCallback? onLongPressAccount;

  @override
  State<ChatsPage> createState() => _ChatsPageState();
}

class _ChatsPageState extends State<ChatsPage> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  RealtimeChannel? _channel;
  String? _subscribedUserId;

  List<ChatConversationSummary> _conversations =
      const <ChatConversationSummary>[];
  List<AppProfile> _suggestedProfiles = const <AppProfile>[];
  List<AppProfile> _searchProfiles = const <AppProfile>[];
  bool _isLoading = true;
  bool _isSearching = false;
  String _query = '';

  String? get _myId => widget.authRepository.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _loadInbox();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _removeSubscription();
    super.dispose();
  }

  void _removeSubscription() {
    final channel = _channel;
    _channel = null;
    _subscribedUserId = null;
    if (channel != null) {
      unawaited(widget.chatRepository.removeRealtimeChannel(channel));
    }
  }

  void _syncSubscription(String? userId) {
    if (userId == null) {
      _removeSubscription();
      return;
    }
    if (_subscribedUserId == userId && _channel != null) return;
    _removeSubscription();
    _subscribedUserId = userId;
    _channel = widget.chatRepository.watchIncomingMessages(
      userId,
      (_) => unawaited(_loadInbox(silent: true)),
      channelSuffix: 'inbox',
    );
  }

  Future<void> _loadInbox({bool silent = false}) async {
    final myId = _myId;
    _syncSubscription(myId);

    if (myId == null) {
      if (mounted) {
        setState(() {
          _conversations = const <ChatConversationSummary>[];
          _suggestedProfiles = const <AppProfile>[];
          _isLoading = false;
        });
      }
      return;
    }

    if (!silent && mounted) {
      setState(() => _isLoading = true);
    }

    try {
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        widget.chatRepository.getConversations(myId),
        widget.profileRepository.getAllProfiles(limit: 25),
      ]);
      if (!mounted) return;
      final conversations = results[0] as List<ChatConversationSummary>;
      final allProfiles = results[1] as List<AppProfile>;
      final peerIds = conversations.map((c) => c.peer.id).toSet();
      final suggested = allProfiles
          .where((p) => p.id != myId && !peerIds.contains(p.id))
          .take(10)
          .toList(growable: false);
      setState(() {
        _conversations = conversations;
        _suggestedProfiles = suggested;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _onSearchChanged(String raw) {
    final query = raw.trim();
    setState(() => _query = query);
    _searchDebounce?.cancel();
    if (query.isEmpty) {
      setState(() {
        _searchProfiles = const <AppProfile>[];
        _isSearching = false;
      });
      return;
    }
    setState(() => _isSearching = true);
    _searchDebounce = Timer(const Duration(milliseconds: 280), () async {
      try {
        final found = await widget.profileRepository.searchProfiles(
          query: query,
          limit: 20,
        );
        if (!mounted || _query != query) return;
        final myId = _myId;
        setState(() {
          _searchProfiles = found
              .where((p) => p.id != myId)
              .toList(growable: false);
          _isSearching = false;
        });
      } catch (_) {
        if (mounted && _query == query) {
          setState(() => _isSearching = false);
        }
      }
    });
  }

  Future<void> _openThread(AppProfile peer, {UserPresence? presence}) async {
    if (!await widget.onEnsureSignedIn() || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatThreadPage(
          peer: peer,
          chatRepository: widget.chatRepository,
          authRepository: widget.authRepository,
          profileRepository: widget.profileRepository,
          initialPresence: presence,
        ),
      ),
    );
    if (mounted) {
      await _loadInbox(silent: true);
    }
  }

  String _formatRelativeTime(DateTime timestamp) {
    final diff = DateTime.now().difference(timestamp);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${(diff.inDays / 7).floor()}w';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final myProfile = widget.feedViewModel.currentProfile;
    final queryLower = _query.toLowerCase();

    final filteredConversations = queryLower.isEmpty
        ? _conversations
        : _conversations
            .where((c) {
              return c.peer.primaryLabel.toLowerCase().contains(queryLower) ||
                  c.peer.handleLabel.toLowerCase().contains(queryLower) ||
                  c.lastMessage.toLowerCase().contains(queryLower);
            })
            .toList(growable: false);

    final existingPeerIds = _conversations.map((c) => c.peer.id).toSet();
    final newChatMatches = _query.isEmpty
        ? const <AppProfile>[]
        : _searchProfiles
            .where((p) => !existingPeerIds.contains(p.id))
            .toList(growable: false);

    return Scaffold(
      body: FrostedBackdrop(
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                    child: SizedBox(
                      height: 40,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: GestureDetector(
                              onTap: widget.onOpenProfileTab,
                              onLongPress: widget.onLongPressAccount,
                              child: UserAvatar(
                                name: myProfile?.primaryLabel ?? 'Me',
                                avatarUrl: myProfile?.avatarUrl,
                                radius: 17,
                              ),
                            ),
                          ),
                          Text(
                            'Chat',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                              color: scheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                    child: FrostedGlassSurface(
                      borderRadius: 999,
                      blurSigma: 16,
                      tintColor:
                          isDark ? const Color(0xFF141519) : Colors.white,
                      backgroundOpacity: isDark ? 0.80 : 0.90,
                      showShadow: false,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: SizedBox(
                        height: 44,
                        child: Row(
                          children: [
                            Icon(
                              Icons.search_rounded,
                              size: 20,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                onChanged: _onSearchChanged,
                                decoration: InputDecoration(
                                  hintText: 'Search',
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  filled: false,
                                  isDense: true,
                                  hintStyle:
                                      theme.textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                            if (_query.isNotEmpty)
                              IconButton(
                                tooltip: 'Clear search',
                                onPressed: () {
                                  _searchController.clear();
                                  _onSearchChanged('');
                                },
                                icon: Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _loadInbox,
                      child: _myId == null
                          ? ListView(
                              padding: const EdgeInsets.all(28),
                              children: [
                                const SizedBox(height: 64),
                                Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  size: 38,
                                  color: scheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'Sign in to chat',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Message anyone on OpenCampus directly.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Center(
                                  child: FilledButton(
                                    onPressed: () async {
                                      final ok =
                                          await widget.onEnsureSignedIn();
                                      if (ok && mounted) await _loadInbox();
                                    },
                                    child: const Text('Sign in'),
                                  ),
                                ),
                              ],
                            )
                          : _isLoading
                              ? const Center(child: CircularProgressIndicator())
                              : ListView(
                                  padding:
                                      const EdgeInsets.fromLTRB(0, 0, 0, 120),
                                  children: [
                                    if (filteredConversations.isNotEmpty)
                                      for (final convo
                                          in filteredConversations) ...[
                                        _ConversationTile(
                                          summary: convo,
                                          timeLabel: _formatRelativeTime(
                                            convo.lastMessageAt,
                                          ),
                                          onTap: () => _openThread(
                                            convo.peer,
                                            presence: convo.presence,
                                          ),
                                        ),
                                      ],
                                    if (_query.isNotEmpty) ...[
                                      if (_isSearching)
                                        const Padding(
                                          padding: EdgeInsets.all(20),
                                          child: Center(
                                            child: SizedBox(
                                              width: 22,
                                              height: 22,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            ),
                                          ),
                                        )
                                      else if (newChatMatches.isNotEmpty) ...[
                                        Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                            16,
                                            18,
                                            16,
                                            8,
                                          ),
                                          child: Text(
                                            'Start a new chat',
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        for (final person in newChatMatches)
                                          _SuggestedUserTile(
                                            profile: person,
                                            onChatTap: () =>
                                                _openThread(person),
                                          ),
                                      ] else if (filteredConversations.isEmpty)
                                        Padding(
                                          padding: const EdgeInsets.all(32),
                                          child: Text(
                                            'No chats or people found for "$_query".',
                                            textAlign: TextAlign.center,
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                    ] else if (_conversations.isEmpty) ...[
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          24,
                                          28,
                                          24,
                                          28,
                                        ),
                                        child: Column(
                                          children: [
                                            Icon(
                                              Icons.chat_bubble_outline_rounded,
                                              size: 38,
                                              color: scheme.onSurface,
                                            ),
                                            const SizedBox(height: 14),
                                            Text(
                                              'Your inbox is empty',
                                              style: theme.textTheme.titleMedium
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              'Conversations you have will show up here',
                                              textAlign: TextAlign.center,
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Divider(
                                        height: 1,
                                        indent: 16,
                                        endIndent: 16,
                                        color: scheme.outlineVariant,
                                      ),
                                      if (_suggestedProfiles.isNotEmpty) ...[
                                        Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                            16,
                                            18,
                                            16,
                                            10,
                                          ),
                                          child: Text(
                                            'Suggested',
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                        for (final person in _suggestedProfiles)
                                          _SuggestedUserTile(
                                            profile: person,
                                            onChatTap: () =>
                                                _openThread(person),
                                          ),
                                      ],
                                    ],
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
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.summary,
    required this.timeLabel,
    required this.onTap,
  });

  final ChatConversationSummary summary;
  final String timeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final online = summary.isPeerOnline;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                UserAvatar(
                  name: summary.peer.primaryLabel,
                  avatarUrl: summary.peer.avatarUrl,
                  radius: 24,
                ),
                if (online)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: const Color(0xFF22C55E),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: theme.scaffoldBackgroundColor,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          summary.peer.primaryLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      if ((summary.peer.username ?? '').trim().isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            summary.peer.handleLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    summary.previewText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              timeLabel,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuggestedUserTile extends StatelessWidget {
  const _SuggestedUserTile({
    required this.profile,
    required this.onChatTap,
  });

  final AppProfile profile;
  final VoidCallback onChatTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          UserAvatar(
            name: profile.primaryLabel,
            avatarUrl: profile.avatarUrl,
            radius: 23,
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
                    color: scheme.onSurface,
                  ),
                ),
                Text(
                  profile.handleLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          FilledButton.tonal(
            onPressed: onChatTap,
            style: FilledButton.styleFrom(
              backgroundColor:
                  isDark ? const Color(0xFF2B313B) : const Color(0xFFE9ECF1),
              foregroundColor: scheme.onSurface,
              minimumSize: const Size(74, 34),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              shape: const StadiumBorder(),
              textStyle: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            child: const Text('Chat'),
          ),
        ],
      ),
    );
  }
}
