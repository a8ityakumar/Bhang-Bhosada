import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/chat_repository.dart';
import '../../../../data/repositories/profile_repository.dart';
import '../../../../domain/models/app_profile.dart';
import '../../../../domain/models/direct_message.dart';

/// ViewModel managing the direct-message inbox, member directory, and unread badge count.
class ChatsViewModel extends ChangeNotifier {
  /// Creates a [ChatsViewModel].
  ChatsViewModel({
    required ChatRepository chatRepository,
    required ProfileRepository profileRepository,
    required AuthRepository authRepository,
  })  : _chatRepository = chatRepository,
        _profileRepository = profileRepository,
        _authRepository = authRepository;

  final ChatRepository _chatRepository;
  final ProfileRepository _profileRepository;
  final AuthRepository _authRepository;

  StreamSubscription<AuthState>? _authSub;
  RealtimeChannel? _dmChannel;

  List<ChatThreadSummary> _threads = const <ChatThreadSummary>[];
  List<AppProfile> _directory = const <AppProfile>[];
  String _searchQuery = '';
  bool _isLoading = false;
  String? _errorMessage;

  /// Active inbox threads ordered newest first.
  List<ChatThreadSummary> get threads {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _threads;
    return _threads.where((thread) {
      final p = thread.peer;
      final haystack = <String>[
        p.primaryLabel,
        p.username ?? '',
        p.campusTag,
        thread.lastMessage.body,
      ].join(' ').toLowerCase();
      return haystack.contains(query);
    }).toList(growable: false);
  }

  /// All discoverable members (excluding the current user) matching [_searchQuery].
  List<AppProfile> get filteredDirectory {
    final myId = _authRepository.currentUser?.id;
    final query = _searchQuery.trim().toLowerCase();
    return _directory.where((member) {
      if (member.id == myId) return false;
      if (query.isEmpty) return true;
      final haystack = <String>[
        member.primaryLabel,
        member.username ?? '',
        member.campusTag,
        member.bio,
      ].join(' ').toLowerCase();
      return haystack.contains(query);
    }).toList(growable: false);
  }

  /// Total unread direct messages across all conversations.
  int get totalUnreadCount => _threads.fold<int>(
        0,
        (sum, thread) => sum + thread.unreadCount,
      );

  /// Current inbox filter text.
  String get searchQuery => _searchQuery;

  /// Whether the inbox is fetching data.
  bool get isLoading => _isLoading;

  /// Latest inbox error message, if any.
  String? get errorMessage => _errorMessage;

  /// Whether a user session is active.
  bool get isSignedIn => _authRepository.isSignedIn;

  /// Current authenticated user ID.
  String? get currentUserId => _authRepository.currentUser?.id;

  /// Starts realtime message and auth listeners and performs initial load.
  Future<void> initialize() async {
    _authSub ??= _authRepository.authChanges.listen((_) {
      refresh();
    });
    _dmChannel ??= _chatRepository.watchMessages('inbox', () {
      refresh(silent: true);
    });
    await refresh();
  }

  /// Updates the inbox search query.
  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  /// Fetches threads and member directory from Supabase.
  Future<void> refresh({bool silent = false}) async {
    if (!isSignedIn) {
      _threads = const <ChatThreadSummary>[];
      _directory = const <AppProfile>[];
      _isLoading = false;
      _errorMessage = null;
      notifyListeners();
      return;
    }

    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        _chatRepository.getThreads(),
        _profileRepository.getAllProfiles(limit: 80),
      ]);
      _threads = results[0] as List<ChatThreadSummary>;
      _directory = results[1] as List<AppProfile>;
      _errorMessage = null;
    } on PostgrestException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Could not load chats right now.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _dmChannel?.unsubscribe();
    super.dispose();
  }
}
