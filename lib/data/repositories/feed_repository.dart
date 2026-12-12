import 'dart:typed_data';

import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/media_kind.dart';
import '../../domain/models/post.dart';
import '../../domain/models/post_comment.dart';
import '../models/comment_api_model.dart';
import '../models/post_api_model.dart';
import '../services/supabase_service.dart';

/// Repository handling feed retrieval, universal file uploads, likes, and comments.
class FeedRepository {
  /// Creates a [FeedRepository].
  FeedRepository({required SupabaseService supabaseService})
      : _service = supabaseService;

  final SupabaseService _service;

  /// Fetches recent feed posts, optionally filtered by [mediaKind].
  Future<List<Post>> getPosts({MediaKind? mediaKind}) async {
    final rows = await _service.fetchPosts(
      mediaKindFilter: mediaKind?.dbValue,
    );
    final currentUserId = _service.currentUser?.id;
    return rows
        .map((row) => PostApiModel.fromJson(row).toDomain(
              currentUserId: currentUserId,
            ))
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

  /// Toggles like status for [post] on behalf of the current user.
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

  /// Subscribes to live post table changes.
  RealtimeChannel watchFeedChanges(void Function() onChanged) {
    return _service.subscribeToPostChanges(onChanged);
  }
}
