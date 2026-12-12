import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/feed_repository.dart';
import '../../../../domain/models/media_kind.dart';
import '../../../../domain/models/post.dart';

/// ViewModel managing the social feed, search, filtering, likes, bookmarks, and live updates.
class FeedViewModel extends ChangeNotifier {
  /// Creates a [FeedViewModel].
  FeedViewModel({
    required FeedRepository feedRepository,
    required AuthRepository authRepository,
  })  : _feedRepository = feedRepository,
        _authRepository = authRepository;

  final FeedRepository _feedRepository;
  final AuthRepository _authRepository;

  StreamSubscription<AuthState>? _authSub;
  RealtimeChannel? _feedChannel;

  List<Post> _allPosts = const <Post>[];
  MediaKind? _selectedFilter;
  String? _selectedCampusTag;
  String _searchQuery = '';
  bool _isLoading = false;
  String? _errorMessage;

  /// All loaded posts before local search or campus filtering.
  List<Post> get allPosts => _allPosts;

  /// Posts filtered by [selectedFilter], [selectedCampusTag], and [searchQuery].
  List<Post> get posts {
    final query = _searchQuery.trim().toLowerCase();
    return _allPosts.where((post) {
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
    await refresh();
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
    _searchQuery = '';
    notifyListeners();
  }

  /// Fetches posts from Supabase.
  Future<void> refresh({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      _allPosts = await _feedRepository.getPosts();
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

  /// Prepends a newly published [post] immediately after creation.
  void prependPost(Post post) {
    _allPosts = <Post>[post, ..._allPosts];
    notifyListeners();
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
    super.dispose();
  }
}
