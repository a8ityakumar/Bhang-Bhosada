import '../../domain/models/app_profile.dart';
import '../../domain/models/post_comment.dart';
import 'profile_api_model.dart';

/// Raw PostgREST DTO for a row in `public.comments`.
class CommentApiModel {
  /// Creates a [CommentApiModel].
  const CommentApiModel({
    required this.id,
    required this.postId,
    required this.authorId,
    required this.body,
    required this.createdAt,
    this.author,
  });

  /// Constructs a [CommentApiModel] from a Supabase JSON map.
  factory CommentApiModel.fromJson(Map<String, dynamic> json) {
    final profileJson = json['profiles'];
    return CommentApiModel(
      id: json['id'] as String,
      postId: json['post_id'] as String,
      authorId: json['author_id'] as String,
      body: (json['body'] as String?) ?? '',
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      author: profileJson is Map<String, dynamic>
          ? ProfileApiModel.fromJson(profileJson)
          : null,
    );
  }

  /// Unique comment ID.
  final String id;

  /// Parent post ID.
  final String postId;

  /// Author user ID.
  final String authorId;

  /// Comment body text.
  final String body;

  /// Creation timestamp.
  final DateTime createdAt;

  /// Joined author profile.
  final ProfileApiModel? author;

  /// Converts this API model into a [PostComment] domain object.
  PostComment toDomain() {
    return PostComment(
      id: id,
      postId: postId,
      authorId: authorId,
      author: author?.toDomain() ??
          AppProfile(
            id: authorId,
            displayName: 'Member',
          ),
      body: body,
      createdAt: createdAt,
    );
  }
}
