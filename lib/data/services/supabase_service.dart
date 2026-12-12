import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/supabase_config.dart';

/// Stateless wrapper around the [SupabaseClient] for database, auth, and storage.
class SupabaseService {
  /// Creates a [SupabaseService] backed by [client].
  SupabaseService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const String _postSelect = '''
    id,
    author_id,
    caption,
    media_url,
    storage_path,
    media_kind,
    file_name,
    file_size_bytes,
    mime_type,
    created_at,
    profiles!posts_author_id_fkey(id, username, display_name, campus_tag, bio, avatar_url),
    post_likes(user_id),
    post_bookmarks(user_id),
    comments(count)
  ''';

  /// Returns the currently authenticated user, or `null` when signed out.
  User? get currentUser => _client.auth.currentUser;

  /// Emits auth state transitions from Supabase Auth.
  Stream<AuthState> get onAuthStateChange => _client.auth.onAuthStateChange;

  /// Signs in an existing user using [email] and [password].
  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) {
    return _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  /// Registers a new account with [email], [password], and optional [displayName] and [campusTag].
  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
    String? campusTag,
  }) {
    final metadata = <String, dynamic>{
      if (displayName != null && displayName.trim().isNotEmpty)
        'full_name': displayName.trim(),
      if (campusTag != null && campusTag.trim().isNotEmpty)
        'campus_tag': campusTag.trim(),
    };
    return _client.auth.signUp(
      email: email,
      password: password,
      data: metadata.isEmpty ? null : metadata,
      emailRedirectTo: kIsWeb ? null : SupabaseConfig.redirectUri,
    );
  }

  /// Starts OAuth sign-in with Google via the system browser, prompting account selection.
  Future<bool> signInWithGoogle() {
    return _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: kIsWeb ? null : SupabaseConfig.redirectUri,
      authScreenLaunchMode:
          kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication,
      queryParams: const <String, String>{'prompt': 'select_account'},
    );
  }

  /// Signs out the current user.
  Future<void> signOut() => _client.auth.signOut();

  /// Fetches a single profile row for [userId].
  Future<Map<String, dynamic>?> fetchProfile(String userId) {
    return _client
        .from('profiles')
        .select('id, username, display_name, campus_tag, bio, avatar_url')
        .eq('id', userId)
        .maybeSingle();
  }

  /// Upserts profile fields for [userId].
  Future<Map<String, dynamic>> upsertProfile({
    required String userId,
    required String displayName,
    required String campusTag,
    String bio = '',
    String? username,
    String? avatarUrl,
  }) {
    final payload = <String, dynamic>{
      'id': userId,
      'display_name': displayName.trim(),
      'campus_tag': campusTag.trim(),
      'bio': bio.trim(),
      'username': (username == null || username.trim().isEmpty)
          ? null
          : username.trim().toLowerCase(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    if (avatarUrl != null) {
      payload['avatar_url'] = avatarUrl;
    }

    return _client
        .from('profiles')
        .upsert(payload)
        .select('id, username, display_name, campus_tag, bio, avatar_url')
        .single();
  }

  /// Queries recent posts with embedded author profiles, likes, bookmarks, and comment counts.
  Future<List<Map<String, dynamic>>> fetchPosts({
    String? mediaKindFilter,
    String? authorIdFilter,
    int limit = 60,
  }) {
    var query = _client.from('posts').select(_postSelect);

    if (mediaKindFilter != null && mediaKindFilter.isNotEmpty) {
      query = query.eq('media_kind', mediaKindFilter);
    }
    if (authorIdFilter != null && authorIdFilter.isNotEmpty) {
      query = query.eq('author_id', authorIdFilter);
    }

    return query.order('created_at', ascending: false).limit(limit);
  }

  /// Queries posts bookmarked by [userId].
  Future<List<Map<String, dynamic>>> fetchBookmarkedPosts(String userId) async {
    final rows = await _client
        .from('post_bookmarks')
        .select('post_id, posts!post_bookmarks_post_id_fkey($_postSelect)')
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    final posts = <Map<String, dynamic>>[];
    for (final row in rows) {
      final postJson = row['posts'];
      if (postJson is Map<String, dynamic>) {
        posts.add(postJson);
      }
    }
    return posts;
  }

  /// Uploads raw [bytes] to [storagePath] in the universal uploads bucket and returns the public URL.
  Future<String> uploadBytes({
    required String storagePath,
    required Uint8List bytes,
    String? contentType,
  }) async {
    await _client.storage.from(SupabaseConfig.uploadsBucket).uploadBinary(
          storagePath,
          bytes,
          fileOptions: FileOptions(
            contentType: contentType ?? 'application/octet-stream',
            upsert: false,
          ),
        );
    return _client.storage
        .from(SupabaseConfig.uploadsBucket)
        .getPublicUrl(storagePath);
  }

  /// Removes an object at [storagePath] from the uploads bucket.
  Future<void> deleteUploadedObject(String storagePath) async {
    await _client.storage
        .from(SupabaseConfig.uploadsBucket)
        .remove(<String>[storagePath]);
  }

  /// Inserts a new row into `public.posts`.
  Future<Map<String, dynamic>> insertPost({
    required String authorId,
    required String caption,
    required String mediaKind,
    String? mediaUrl,
    String? storagePath,
    String? fileName,
    int? fileSizeBytes,
    String? mimeType,
  }) {
    return _client
        .from('posts')
        .insert({
          'author_id': authorId,
          'caption': caption.trim(),
          'media_kind': mediaKind,
          'media_url': mediaUrl,
          'storage_path': storagePath,
          'file_name': fileName,
          'file_size_bytes': fileSizeBytes,
          'mime_type': mimeType,
        })
        .select(_postSelect)
        .single();
  }

  /// Deletes a post row by [postId].
  Future<void> deletePost(String postId) {
    return _client.from('posts').delete().eq('id', postId);
  }

  /// Inserts a like row for [postId] and [userId].
  Future<void> likePost({required String postId, required String userId}) {
    return _client.from('post_likes').insert({
      'post_id': postId,
      'user_id': userId,
    });
  }

  /// Deletes a like row for [postId] and [userId].
  Future<void> unlikePost({required String postId, required String userId}) {
    return _client
        .from('post_likes')
        .delete()
        .eq('post_id', postId)
        .eq('user_id', userId);
  }

  /// Inserts a bookmark row for [postId] and [userId].
  Future<void> bookmarkPost({required String postId, required String userId}) {
    return _client.from('post_bookmarks').insert({
      'post_id': postId,
      'user_id': userId,
    });
  }

  /// Deletes a bookmark row for [postId] and [userId].
  Future<void> unbookmarkPost({
    required String postId,
    required String userId,
  }) {
    return _client
        .from('post_bookmarks')
        .delete()
        .eq('post_id', postId)
        .eq('user_id', userId);
  }

  /// Fetches comments for [postId] ordered oldest-first.
  Future<List<Map<String, dynamic>>> fetchComments(String postId) {
    return _client
        .from('comments')
        .select('''
          id,
          post_id,
          author_id,
          body,
          created_at,
          profiles!comments_author_id_fkey(id, username, display_name, campus_tag, bio, avatar_url)
        ''')
        .eq('post_id', postId)
        .order('created_at', ascending: true);
  }

  /// Inserts a comment row on [postId] authored by [authorId].
  Future<Map<String, dynamic>> insertComment({
    required String postId,
    required String authorId,
    required String body,
  }) {
    return _client
        .from('comments')
        .insert({
          'post_id': postId,
          'author_id': authorId,
          'body': body.trim(),
        })
        .select('''
          id,
          post_id,
          author_id,
          body,
          created_at,
          profiles!comments_author_id_fkey(id, username, display_name, campus_tag, bio, avatar_url)
        ''')
        .single();
  }

  /// Deletes a comment by [commentId].
  Future<void> deleteComment(String commentId) {
    return _client.from('comments').delete().eq('id', commentId);
  }

  /// Subscribes to real-time INSERT/DELETE changes on `public.posts`.
  RealtimeChannel subscribeToPostChanges(void Function() onChanged) {
    return _client
        .channel('public:posts')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'posts',
          callback: (_) => onChanged(),
        )
        .subscribe();
  }
}
