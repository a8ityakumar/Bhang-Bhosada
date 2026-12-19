import 'package:flutter/foundation.dart';

import 'app_profile.dart';
import 'media_kind.dart';

/// Immutable domain model representing a social feed post.
@immutable
class Post {
  /// Creates a [Post].
  const Post({
    required this.id,
    required this.authorId,
    required this.author,
    required this.caption,
    required this.mediaKind,
    required this.createdAt,
    this.mediaUrl,
    this.mediaUrls = const <String>[],
    this.storagePath,
    this.fileName,
    this.fileSizeBytes,
    this.mimeType,
    this.likeCount = 0,
    this.commentCount = 0,
    this.isLikedByMe = false,
    this.isBookmarkedByMe = false,
    this.isPinned = false,
  });

  /// The unique post identifier.
  final String id;

  /// The identifier of the author who created this post.
  final String authorId;

  /// The resolved author profile summary.
  final AppProfile author;

  /// The post caption or text body.
  final String caption;

  /// The attachment category for rendering and filtering.
  final MediaKind mediaKind;

  /// The creation timestamp in UTC or local time.
  final DateTime createdAt;

  /// The public URL for the uploaded attachment, if any.
  final String? mediaUrl;

  /// Ordered public URLs for multi-image slideshow posts.
  final List<String> mediaUrls;

  /// Resolved ordered list of image URLs for single or multi-image posts.
  List<String> get imageUrls {
    if (mediaKind != MediaKind.image) return const <String>[];
    if (mediaUrls.isNotEmpty) return mediaUrls;
    final single = mediaUrl?.trim() ?? '';
    return single.isNotEmpty ? <String>[single] : const <String>[];
  }

  /// The object path inside Supabase Storage, if any.
  final String? storagePath;

  /// The original filename of the attachment, if any.
  final String? fileName;

  /// The size of the uploaded file in bytes, if known.
  final int? fileSizeBytes;

  /// The MIME type of the uploaded file, if known.
  final String? mimeType;

  /// The total number of likes on this post.
  final int likeCount;

  /// The total number of comments on this post.
  final int commentCount;

  /// Whether the currently signed-in user has liked this post.
  final bool isLikedByMe;

  /// Whether the currently signed-in user has saved this post.
  final bool isBookmarkedByMe;

  /// Whether an Owner or Admin pinned this post to the top of the Home feed.
  final bool isPinned;

  /// Whether this post includes a file or media attachment.
  bool get hasAttachment =>
      (mediaUrl != null && mediaUrl!.isNotEmpty) ||
      mediaUrls.isNotEmpty ||
      (mediaKind == MediaKind.video &&
          storagePath != null &&
          storagePath!.isNotEmpty);

  /// Returns a copy with selectively updated engagement fields.
  Post copyWith({
    int? likeCount,
    int? commentCount,
    bool? isLikedByMe,
    bool? isBookmarkedByMe,
    bool? isPinned,
  }) {
    return Post(
      id: id,
      authorId: authorId,
      author: author,
      caption: caption,
      mediaKind: mediaKind,
      createdAt: createdAt,
      mediaUrl: mediaUrl,
      mediaUrls: mediaUrls,
      storagePath: storagePath,
      fileName: fileName,
      fileSizeBytes: fileSizeBytes,
      mimeType: mimeType,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      isLikedByMe: isLikedByMe ?? this.isLikedByMe,
      isBookmarkedByMe: isBookmarkedByMe ?? this.isBookmarkedByMe,
      isPinned: isPinned ?? this.isPinned,
    );
  }

  /// Formats [fileSizeBytes] into a compact human-readable string.
  String? get formattedFileSize {
    final bytes = fileSizeBytes;
    if (bytes == null || bytes < 0) return null;
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
