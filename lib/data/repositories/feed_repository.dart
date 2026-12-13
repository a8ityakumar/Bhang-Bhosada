import 'dart:typed_data';

import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/activity_notification.dart';
import '../../domain/models/app_profile.dart';
import '../../domain/models/media_kind.dart';
import '../../domain/models/post.dart';
import '../../domain/models/post_comment.dart';
import '../models/comment_api_model.dart';
import '../models/post_api_model.dart';
import '../models/profile_api_model.dart';
import '../services/supabase_service.dart';

/// Repository handling feed retrieval, universal file uploads, likes, bookmarks, and comments.
class FeedRepository {
  /// Creates a [FeedRepository].
  FeedRepository({required SupabaseService supabaseService})
      : _service = supabaseService;

  final SupabaseService _service;

  /// Fetches recent feed posts, optionally filtered by [mediaKind] or [authorId].
  Future<List<Post>> getPosts({MediaKind? mediaKind, String? authorId}) async {
    final rows = await _service.fetchPosts(
      mediaKindFilter: mediaKind?.dbValue,
      authorIdFilter: authorId,
    );
    final currentUserId = _service.currentUser?.id;
    return rows
        .map(
          (row) => PostApiModel.fromJson(row).toDomain(
            currentUserId: currentUserId,
          ),
        )
        .toList(growable: false);
  }

  /// Fetches posts bookmarked by the currently signed-in user.
  Future<List<Post>> getBookmarkedPosts() async {
    final user = _service.currentUser;
    if (user == null) return const <Post>[];
    final rows = await _service.fetchBookmarkedPosts(user.id);
    return rows
        .map(
          (row) => PostApiModel.fromJson(row).toDomain(currentUserId: user.id),
        )
        .toList(growable: false);
  }

  /// Creates a post with an optional universal file upload ([fileBytes] & [fileName]).
  Future<Post> createPost({
    required String caption,
    Uint8List? fileBytes,
    String? fileName,
    String? explicitMimeType,
  }) async {
    final user = _service.currentUser;
    if (user == null) {
      throw const AuthException('Please sign in to upload or post.');
    }

    String? mediaUrl;
    String? storagePath;
    String? mimeType;
    int? fileSizeBytes;
    var mediaKind = MediaKind.text;

    if (fileBytes != null && fileName != null && fileName.isNotEmpty) {
      final baseName = p.basename(fileName);
      final safeName = baseName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final extension = p.extension(baseName);
      mimeType = explicitMimeType ??
          lookupMimeType(baseName, headerBytes: fileBytes.take(32).toList()) ??
          'application/octet-stream';
      mediaKind = MediaKind.infer(mimeType: mimeType, extension: extension);
      storagePath =
          '${user.id}/${DateTime.now().millisecondsSinceEpoch}_$safeName';
      fileSizeBytes = fileBytes.lengthInBytes;

      mediaUrl = await _service.uploadBytes(
        storagePath: storagePath,
        bytes: fileBytes,
        contentType: mimeType,
      );
    }

    final inserted = await _service.insertPost(
      authorId: user.id,
      caption: caption,
      mediaKind: mediaKind.dbValue,
      mediaUrl: mediaUrl,
      storagePath: storagePath,
      fileName: fileName != null ? p.basename(fileName) : null,
      fileSizeBytes: fileSizeBytes,
      mimeType: mimeType,
    );

    return PostApiModel.fromJson(inserted).toDomain(currentUserId: user.id);
  }

  /// Deletes [post] and removes its uploaded Storage object if present.
  Future<void> deletePost(Post post) async {
    await _service.deletePost(post.id);
    if (post.storagePath != null && post.storagePath!.isNotEmpty) {
      await _service.deleteUploadedObject(post.storagePath!);
    }
  }

  /// Toggles like status for [postId] on behalf of the current user.
  Future<void> setLiked({
    required String postId,
    required bool shouldLike,
  }) async {
    final user = _service.currentUser;
    if (user == null) {
      throw const AuthException('Please sign in to like posts.');
    }
    if (shouldLike) {
      await _service.likePost(postId: postId, userId: user.id);
    } else {
      await _service.unlikePost(postId: postId, userId: user.id);
    }
  }

  /// Toggles bookmark status for [postId] on behalf of the current user.
  Future<void> setBookmarked({
    required String postId,
    required bool shouldBookmark,
  }) async {
    final user = _service.currentUser;
    if (user == null) {
      throw const AuthException('Please sign in to save posts.');
    }
    if (shouldBookmark) {
      await _service.bookmarkPost(postId: postId, userId: user.id);
    } else {
      await _service.unbookmarkPost(postId: postId, userId: user.id);
    }
  }

  /// Fetches all comments for [postId].
  Future<List<PostComment>> getComments(String postId) async {
    final rows = await _service.fetchComments(postId);
    return rows
        .map((row) => CommentApiModel.fromJson(row).toDomain())
        .toList(growable: false);
  }

  /// Adds a comment to [postId] and returns the created [PostComment].
  Future<PostComment> addComment({
    required String postId,
    required String body,
  }) async {
    final user = _service.currentUser;
    if (user == null) {
      throw const AuthException('Please sign in to comment.');
    }
    final row = await _service.insertComment(
      postId: postId,
      authorId: user.id,
      body: body,
    );
    return CommentApiModel.fromJson(row).toDomain();
  }

  /// Deletes a comment by [commentId].
  Future<void> deleteComment(String commentId) {
    return _service.deleteComment(commentId);
  }

  /// Loads merged real-time notifications (likes, comments, new followers)
  /// for the currently signed-in member.
  Future<List<ActivityNotification>> getNotifications() async {
    final user = _service.currentUser;
    if (user == null) return const <ActivityNotification>[];

    final results = await Future.wait<List<Map<String, dynamic>>>(
      <Future<List<Map<String, dynamic>>>>[
        _service.fetchPostLikeNotifications(user.id),
        _service.fetchCommentNotifications(user.id),
        _service.fetchFollowNotifications(user.id),
      ],
    );

    final items = <ActivityNotification>[];

    AppProfile parseActor(dynamic raw, String fallbackId) {
      if (raw is Map<String, dynamic>) {
        return ProfileApiModel.fromJson(raw).toDomain();
      }
      return AppProfile(id: fallbackId, displayName: 'Member');
    }

    String? parsePostPreview(dynamic rawPost) {
      if (rawPost is Map<String, dynamic>) {
        final caption = (rawPost['caption'] as String?)?.trim() ?? '';
        if (caption.isNotEmpty) return caption;
        final fileName = (rawPost['file_name'] as String?)?.trim() ?? '';
        if (fileName.isNotEmpty) return fileName;
      }
      return null;
    }

    for (final row in results[0]) {
      final postId = row['post_id'] as String?;
      final actorId = row['user_id'] as String?;
      final createdRaw = row['created_at'] as String?;
      if (postId == null || actorId == null || createdRaw == null) continue;
      items.add(
        ActivityNotification(
          id: 'like_${postId}_$actorId',
          kind: ActivityKind.like,
          actor: parseActor(row['profiles'], actorId),
          createdAt: DateTime.parse(createdRaw),
          postId: postId,
          postPreview: parsePostPreview(row['posts']),
        ),
      );
    }

    for (final row in results[1]) {
      final commentId = row['id'] as String?;
      final postId = row['post_id'] as String?;
      final actorId = row['author_id'] as String?;
      final createdRaw = row['created_at'] as String?;
      if (commentId == null ||
          postId == null ||
          actorId == null ||
          createdRaw == null) {
        continue;
      }
      items.add(
        ActivityNotification(
          id: 'comment_$commentId',
          kind: ActivityKind.comment,
          actor: parseActor(row['profiles'], actorId),
          createdAt: DateTime.parse(createdRaw),
          postId: postId,
          postPreview: parsePostPreview(row['posts']),
          commentBody: (row['body'] as String?)?.trim(),
        ),
      );
    }

    for (final row in results[2]) {
      final actorId = row['follower_id'] as String?;
      final createdRaw = row['created_at'] as String?;
      if (actorId == null || createdRaw == null) continue;
      items.add(
        ActivityNotification(
          id: 'follow_$actorId',
          kind: ActivityKind.follow,
          actor: parseActor(row['profiles'], actorId),
          createdAt: DateTime.parse(createdRaw),
        ),
      );
    }

    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  /// Subscribes to live post table changes.
  RealtimeChannel watchFeedChanges(void Function() onChanged) {
    return _service.subscribeToPostChanges(onChanged);
  }

  /// Pins or unpins a post to the top of Home (Owner & Admin moderation).
  Future<void> setPostPinned({
    required String postId,
    required bool isPinned,
  }) {
    return _service.setPostPinned(postId: postId, isPinned: isPinned);
  }
}
