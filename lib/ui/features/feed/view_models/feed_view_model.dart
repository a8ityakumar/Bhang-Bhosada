import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../data/repositories/account_repository.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/feed_repository.dart';
import '../../../../data/repositories/profile_repository.dart';
import '../../../../domain/models/activity_notification.dart';
import '../../../../domain/models/app_profile.dart';
import '../../../../domain/models/media_kind.dart';
import '../../../../domain/models/post.dart';

/// ViewModel managing the social feed, search, filtering, follows, likes, bookmarks, and live updates.
class FeedViewModel extends ChangeNotifier {
  /// Creates a [FeedViewModel].
  FeedViewModel({
    required FeedRepository feedRepository,
    required AuthRepository authRepository,
    ProfileRepository? profileRepository,
    AccountRepository? accountRepository,
  })  : _feedRepository = feedRepository,
        _authRepository = authRepository,
        _profileRepository = profileRepository,
        _accountRepository = accountRepository;

  final FeedRepository _feedRepository;
  final AuthRepository _authRepository;
  final ProfileRepository? _profileRepository;
  final AccountRepository? _accountRepository;

  StreamSubscription<AuthState>? _authSub;
  RealtimeChannel? _feedChannel;
  RealtimeChannel? _followChannel;

  AppProfile? _currentProfile;
  List<Post> _allPosts = const <Post>[];
  List<ActivityNotification> _notifications = const <ActivityNotification>[];
  Set<String> _followingIds = const <String>{};
  DateTime? _lastSeenNotificationAt;
  MediaKind? _selectedFilter;
  String? _selectedCampusTag;
  bool _followingOnly = false;
  String _searchQuery = '';
  bool _isLoading = false;
  String? _errorMessage;

  /// Profile of the currently active signed-in user (used for header DP, etc.),
  /// falling back to the cached multi-account snapshot during initial load.
  AppProfile? get currentProfile {
    if (_currentProfile != null) return _currentProfile;
    final saved = _accountRepository?.activeSavedAccount;
    if (saved == null) return null;
    return AppProfile(
      id: saved.id,
      displayName: saved.displayName ?? saved.primaryLabel,
      username: saved.username,
      avatarUrl: saved.avatarUrl,
      role: saved.role,
      isVerified: saved.isVerified,
    );
  }

  /// Whether the active signed-in user has Owner or Admin moderation rights.
  bool get currentUserIsStaff => currentProfile?.isStaff ?? false;

  /// Whether the active signed-in user is a platform Owner.
  bool get currentUserIsOwner => currentProfile?.isOwner ?? false;

  /// All loaded posts before local search or campus filtering.
  List<Post> get allPosts => _allPosts;

  /// Recent activity notifications (likes, comments, new followers).
  List<ActivityNotification> get notifications => _notifications;

  /// Whether there are unseen notifications since the user last opened the sheet.
  bool get hasUnreadNotifications {
    if (_notifications.isEmpty) return false;
    final seenAt = _lastSeenNotificationAt;
    if (seenAt == null) return true;
    return _notifications.first.createdAt.isAfter(seenAt);
  }

  /// Marks loaded notifications as seen.
  void markNotificationsSeen() {
    _lastSeenNotificationAt = _notifications.isNotEmpty
        ? _notifications.first.createdAt
        : DateTime.now().toUtc();
    notifyListeners();
  }

  /// Member IDs the current user follows.
  Set<String> get followingIds => _followingIds;

  /// Whether the feed is filtered to followed accounts only.
  bool get followingOnly => _followingOnly;

  /// Returns `true` when the signed-in user follows [userId].
  bool isFollowing(String userId) => _followingIds.contains(userId);

  /// Posts filtered by [selectedFilter], [followingOnly], [selectedCampusTag], and [searchQuery].
  List<Post> get posts {
    final query = _searchQuery.trim().toLowerCase();
    return _allPosts.where((post) {
      if (_followingOnly && !_followingIds.contains(post.authorId)) {
        return false;
      }
      if (_selectedFilter != null && post.mediaKind != _selectedFilter) {
        return false;
      }
      if (_selectedCampusTag != null &&
          post.author.campusTag.trim().toLowerCase() !=
              _selectedCampusTag!.toLowerCase()) {
        return false;
      }
      if (query.isNotEmpty) {
        final haystack = <String>[
          post.caption,
          post.fileName ?? '',
          post.author.primaryLabel,
          post.author.username ?? '',
          post.author.campusTag,
        ].join(' ').toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList(growable: false);
  }

  /// Distinct non-empty campus/community tags present across loaded posts.
  List<String> get availableCampusTags {
    final seen = <String>{};
    final tags = <String>[];
    for (final post in _allPosts) {
      final tag = post.author.campusTag.trim();
      if (tag.isNotEmpty && seen.add(tag.toLowerCase())) {
        tags.add(tag);
      }
    }
    return tags;
  }

  /// Counts loaded posts matching [kind], or all posts when [kind] is `null`.
  int countByKind(MediaKind? kind) {
    if (kind == null) return _allPosts.length;
    return _allPosts.where((p) => p.mediaKind == kind).length;
  }

  /// Currently active media filter, or `null` when showing all posts.
  MediaKind? get selectedFilter => _selectedFilter;

  /// Currently selected campus/community filter tag, if any.
  String? get selectedCampusTag => _selectedCampusTag;

  /// Current search query used in Explore.
  String get searchQuery => _searchQuery;

  /// Whether the feed is currently fetching data.
  bool get isLoading => _isLoading;

  /// Latest feed error message, if any.
  String? get errorMessage => _errorMessage;

  /// Current authenticated user ID, or `null` when browsing as a guest.
  String? get currentUserId => _authRepository.currentUser?.id;

  /// Whether a user session is active.
  bool get isSignedIn => _authRepository.isSignedIn;

  /// Starts listening to auth and database updates and performs initial load.
  Future<void> initialize() async {
    _authSub ??= _authRepository.authChanges.listen((_) {
      refresh();
    });
    _feedChannel ??= _feedRepository.watchFeedChanges(() {
      refresh(silent: true);
    });
    _followChannel ??= _profileRepository?.watchFollowChanges(() {
      refreshFollowing();
    });
    await refresh();
  }

  /// Toggles between all posts and followed creators only.
  void setFollowingOnly(bool value) {
    if (_followingOnly == value) return;
    _followingOnly = value;
    notifyListeners();
  }

  /// Updates the active [MediaKind] filter without blocking the UI.
  void setFilter(MediaKind? kind) {
    if (_selectedFilter == kind) return;
    _selectedFilter = kind;
    notifyListeners();
  }

  /// Updates the active campus/community tag filter.
  void setCampusTag(String? tag) {
    final next = (_selectedCampusTag == tag) ? null : tag;
    _selectedCampusTag = next;
    notifyListeners();
  }

  /// Updates the live search query string.
  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  /// Clears active Explore filters.
  void clearFilters() {
    _selectedFilter = null;
    _selectedCampusTag = null;
    _followingOnly = false;
    _searchQuery = '';
    notifyListeners();
  }

  /// Reloads the set of user IDs that the signed-in user follows.
  Future<void> refreshFollowing() async {
    final userId = currentUserId;
    final profileRepo = _profileRepository;
    if (userId == null || profileRepo == null) {
      if (_followingIds.isNotEmpty) {
        _followingIds = const <String>{};
        notifyListeners();
      }
      return;
    }
    try {
      _followingIds = await profileRepo.getFollowingIds(userId);
      notifyListeners();
    } catch (_) {
      // Keep cached follow state on transient offline errors.
    }
  }

  /// Fetches posts and follow graph from Supabase.
  Future<void> refresh({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final postsFuture = _feedRepository.getPosts();
      final userId = currentUserId;
      final profileRepo = _profileRepository;
      if (userId != null && profileRepo != null) {
        final results = await Future.wait<dynamic>(<Future<dynamic>>[
          postsFuture,
          profileRepo.getFollowingIds(userId),
          _feedRepository.getNotifications(),
          profileRepo.getProfile(userId),
        ]);
        _allPosts = _sortPosts(results[0] as List<Post>);
        _followingIds = results[1] as Set<String>;
        _notifications = results[2] as List<ActivityNotification>;
        _currentProfile = results[3] as AppProfile?;
        if (_currentProfile != null) {
          _accountRepository?.updateProfileSnapshot(_currentProfile!);
        }
      } else {
        _allPosts = _sortPosts(await postsFuture);
        _followingIds = const <String>{};
        _notifications = const <ActivityNotification>[];
        _currentProfile = null;
      }
      _errorMessage = null;
    } on PostgrestException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Could not load feed. Pull down to retry.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Optimistically follows or unfollows [targetUserId] and syncs to Supabase.
  Future<void> toggleFollow(String targetUserId) async {
    final profileRepo = _profileRepository;
    if (profileRepo == null || targetUserId == currentUserId) return;

    final previous = Set<String>.from(_followingIds);
    final shouldFollow = !previous.contains(targetUserId);
    final updated = Set<String>.from(previous);
    if (shouldFollow) {
      updated.add(targetUserId);
    } else {
      updated.remove(targetUserId);
    }

    _followingIds = updated;
    notifyListeners();

    try {
      if (shouldFollow) {
        await profileRepo.followUser(targetUserId);
      } else {
        await profileRepo.unfollowUser(targetUserId);
      }
    } catch (_) {
      _followingIds = previous;
      notifyListeners();
      rethrow;
    }
  }

  /// Prepends a newly published [post] immediately after creation while keeping
  /// pinned staff posts above regular timeline posts.
  void prependPost(Post post) {
    _allPosts = _sortPosts(<Post>[post, ..._allPosts]);
    notifyListeners();
  }

  /// Optimistically toggles pinned status of [post] (Owner & Admin moderation).
  Future<void> togglePin(Post post) async {
    final shouldPin = !post.isPinned;
    final previous = _allPosts;
    _allPosts = _sortPosts(
      _allPosts
          .map(
            (item) =>
                item.id == post.id ? item.copyWith(isPinned: shouldPin) : item,
          )
          .toList(growable: false),
    );
    notifyListeners();

    try {
      await _feedRepository.setPostPinned(
        postId: post.id,
        isPinned: shouldPin,
      );
    } catch (_) {
      _allPosts = previous;
      notifyListeners();
      rethrow;
    }
  }

  static List<Post> _sortPosts(List<Post> source) {
    final copy = List<Post>.from(source);
    copy.sort((a, b) {
      if (a.isPinned != b.isPinned) {
        return a.isPinned ? -1 : 1;
      }
      return b.createdAt.compareTo(a.createdAt);
    });
    return copy;
  }

  /// Updates the comment count on [postId] locally after a comment is added.
  void incrementCommentCount(String postId, int delta) {
    _allPosts = _allPosts
        .map((post) {
          if (post.id != postId) return post;
          final next = (post.commentCount + delta).clamp(0, 1000000);
          return post.copyWith(commentCount: next);
        })
        .toList(growable: false);
    notifyListeners();
  }

  /// Optimistically toggles the like state of [post] and syncs to Supabase.
  Future<void> toggleLike(Post post) async {
    final shouldLike = !post.isLikedByMe;
    final optimistic = post.copyWith(
      isLikedByMe: shouldLike,
      likeCount: (post.likeCount + (shouldLike ? 1 : -1)).clamp(0, 1000000),
    );

    _allPosts = _allPosts
        .map((item) => item.id == post.id ? optimistic : item)
        .toList(growable: false);
    notifyListeners();

    try {
      await _feedRepository.setLiked(postId: post.id, shouldLike: shouldLike);
    } catch (_) {
      _allPosts = _allPosts
          .map((item) => item.id == post.id ? post : item)
          .toList(growable: false);
      notifyListeners();
      rethrow;
    }
  }

  /// Optimistically toggles the saved/bookmark state of [post] and syncs to Supabase.
  Future<void> toggleBookmark(Post post) async {
    final shouldBookmark = !post.isBookmarkedByMe;
    final optimistic = post.copyWith(isBookmarkedByMe: shouldBookmark);

    _allPosts = _allPosts
        .map((item) => item.id == post.id ? optimistic : item)
        .toList(growable: false);
    notifyListeners();

    try {
      await _feedRepository.setBookmarked(
        postId: post.id,
        shouldBookmark: shouldBookmark,
      );
    } catch (_) {
      _allPosts = _allPosts
          .map((item) => item.id == post.id ? post : item)
          .toList(growable: false);
      notifyListeners();
      rethrow;
    }
  }

  /// Deletes [post] from Supabase and removes it from the feed list.
  Future<void> deletePost(Post post) async {
    await _feedRepository.deletePost(post);
    _allPosts =
        _allPosts.where((item) => item.id != post.id).toList(growable: false);
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _feedChannel?.unsubscribe();
    _followChannel?.unsubscribe();
    super.dispose();
  }
}
