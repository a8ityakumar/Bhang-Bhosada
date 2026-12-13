import '../../domain/models/app_profile.dart';
import '../../domain/models/media_kind.dart';
import '../../domain/models/post.dart';
import 'profile_api_model.dart';

/// Raw PostgREST DTO for a joined row from `public.posts`.
class PostApiModel {
  /// Creates a [PostApiModel].
  const PostApiModel({
    required this.id,
    required this.authorId,
    required this.caption,
    required this.mediaKind,
    required this.createdAt,
    this.author,
    this.mediaUrl,
    this.storagePath,
    this.fileName,
    this.fileSizeBytes,
    this.mimeType,
    this.likeUserIds = const <String>[],
    this.bookmarkUserIds = const <String>[],
    this.commentCount = 0,
    this.isPinned = false,
  });

  /// Constructs a [PostApiModel] from a Supabase JSON map.
  factory PostApiModel.fromJson(Map<String, dynamic> json) {
    final profileJson = json['profiles'];
    final likesRaw = json['post_likes'];
    final bookmarksRaw = json['post_bookmarks'];
    final commentsRaw = json['comments'];

    var parsedCommentCount = 0;
    if (commentsRaw is List && commentsRaw.isNotEmpty) {
      final first = commentsRaw.first;
      if (first is Map<String, dynamic> && first['count'] is num) {
        parsedCommentCount = (first['count'] as num).toInt();
      }
    }

    final likeIds = <String>[];
    if (likesRaw is List) {
      for (final item in likesRaw) {
        if (item is Map<String, dynamic> && item['user_id'] is String) {
          likeIds.add(item['user_id'] as String);
        }
      }
    }

    final bookmarkIds = <String>[];
    if (bookmarksRaw is List) {
      for (final item in bookmarksRaw) {
        if (item is Map<String, dynamic> && item['user_id'] is String) {
          bookmarkIds.add(item['user_id'] as String);
        }
      }
    }

    return PostApiModel(
      id: json['id'] as String,
      authorId: json['author_id'] as String,
      caption: (json['caption'] as String?) ?? '',
      mediaKind: json['media_kind'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      author: profileJson is Map<String, dynamic>
          ? ProfileApiModel.fromJson(profileJson)
          : null,
      mediaUrl: json['media_url'] as String?,
      storagePath: json['storage_path'] as String?,
      fileName: json['file_name'] as String?,
      fileSizeBytes: (json['file_size_bytes'] as num?)?.toInt(),
      mimeType: json['mime_type'] as String?,
      likeUserIds: likeIds,
      bookmarkUserIds: bookmarkIds,
      commentCount: parsedCommentCount,
      isPinned: json['is_pinned'] == true,
    );
  }

  /// Unique post ID.
  final String id;

  /// Author user ID.
  final String authorId;

  /// Text caption.
  final String caption;

  /// Raw database media kind string.
  final String? mediaKind;

  /// Local creation timestamp.
  final DateTime createdAt;

  /// Joined author profile, if returned.
  final ProfileApiModel? author;

  /// Public URL for the attached file.
  final String? mediaUrl;

  /// Object key inside the storage bucket.
  final String? storagePath;

  /// Original filename.
  final String? fileName;

  /// File size in bytes.
  final int? fileSizeBytes;

  /// Detected MIME type.
  final String? mimeType;

  /// User IDs that liked this post.
  final List<String> likeUserIds;

  /// User IDs that bookmarked this post (scoped to the viewer by RLS).
  final List<String> bookmarkUserIds;

  /// Total comment count.
  final int commentCount;

  /// Whether this post is pinned by staff.
  final bool isPinned;

  /// Converts this API model into a clean [Post] domain object.
  Post toDomain({String? currentUserId}) {
    final resolvedAuthor = author?.toDomain() ??
        AppProfile(
          id: authorId,
          displayName: 'Member',
        );

    return Post(
      id: id,
      authorId: authorId,
      author: resolvedAuthor,
      caption: caption,
      mediaKind: MediaKind.fromDbValue(mediaKind),
      createdAt: createdAt,
      mediaUrl: mediaUrl,
      storagePath: storagePath,
      fileName: fileName,
      fileSizeBytes: fileSizeBytes,
      mimeType: mimeType,
      likeCount: likeUserIds.length,
      commentCount: commentCount,
      isLikedByMe:
          currentUserId != null && likeUserIds.contains(currentUserId),
      isBookmarkedByMe:
          currentUserId != null && bookmarkUserIds.contains(currentUserId),
      isPinned: isPinned,
    );
  }
}
