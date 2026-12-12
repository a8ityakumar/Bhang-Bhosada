import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/feed_repository.dart';
import '../../../../domain/models/media_kind.dart';
import '../../../../domain/models/post.dart';

/// ViewModel managing the social feed, filtering, likes, and live updates.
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

  List<Post> _posts = const <Post>[];
  MediaKind? _selectedFilter;
  bool _isLoading = false;
  String? _errorMessage;

  /// Current list of feed posts.
  List<Post> get posts => _posts;

  /// Currently active media filter, or `null` when showing all posts.
  MediaKind? get selectedFilter => _selectedFilter;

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

  /// Changes the active [MediaKind] filter and reloads posts.
  Future<void> setFilter(MediaKind? kind) async {
    if (_selectedFilter == kind) return;
    _selectedFilter = kind;
    notifyListeners();
    await refresh();
  }

  /// Fetches posts from Supabase.
  Future<void> refresh({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      _posts = await _feedRepository.getPosts(mediaKind: _selectedFilter);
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
    if (_selectedFilter != null && post.mediaKind != _selectedFilter) {
      return;
    }
    _posts = <Post>[post, ..._posts];
    notifyListeners();
  }

  /// Updates the comment count on [postId] locally after a comment is added.
  void incrementCommentCount(String postId, int delta) {
    _posts = _posts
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

    _posts = _posts
        .map((item) => item.id == post.id ? optimistic : item)
        .toList(growable: false);
    notifyListeners();

    try {
      await _feedRepository.setLiked(postId: post.id, shouldLike: shouldLike);
    } catch (_) {
      // Revert optimistic update on failure.
      _posts = _posts
          .map((item) => item.id == post.id ? post : item)
          .toList(growable: false);
      notifyListeners();
      rethrow;
    }
  }

  /// Deletes [post] from Supabase and removes it from the feed list.
  Future<void> deletePost(Post post) async {
    await _feedRepository.deletePost(post);
    _posts = _posts.where((item) => item.id != post.id).toList(growable: false);
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _feedChannel?.unsubscribe();
    super.dispose();
  }
}
