import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/feed_repository.dart';
import '../../../../domain/models/post.dart';
import '../../../../domain/models/post_comment.dart';
import '../../../core/widgets/frosted_glass.dart';
import '../../../core/widgets/role_badge.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../auth/views/auth_sheet.dart';

/// Modal bottom sheet displaying comments for a [Post] and allowing replies.
class PostDetailSheet extends StatefulWidget {
  /// Creates a [PostDetailSheet].
  const PostDetailSheet({
    super.key,
    required this.post,
    required this.feedRepository,
    required this.authRepository,
    required this.onCommentCountDelta,
    this.canModerate = false,
  });

  /// The post whose comments are displayed.
  final Post post;

  /// Repository used to load and submit comments.
  final FeedRepository feedRepository;

  /// Repository used to check or establish a signed-in session.
  final AuthRepository authRepository;

  /// Callback notifying the parent feed when a comment is added or deleted.
  final ValueChanged<int> onCommentCountDelta;

  /// Whether an Owner or Admin can moderate (delete) any comment.
  final bool canModerate;

  /// Presents [PostDetailSheet] modally.
  static Future<void> show(
    BuildContext context, {
    required Post post,
    required FeedRepository feedRepository,
    required AuthRepository authRepository,
    required ValueChanged<int> onCommentCountDelta,
    bool canModerate = false,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FrostedGlassSheet(
        child: PostDetailSheet(
          post: post,
          feedRepository: feedRepository,
          authRepository: authRepository,
          onCommentCountDelta: onCommentCountDelta,
          canModerate: canModerate,
        ),
      ),
    );
  }

  @override
  State<PostDetailSheet> createState() => _PostDetailSheetState();
}

class _PostDetailSheetState extends State<PostDetailSheet> {
  final _commentController = TextEditingController();
  List<PostComment> _comments = const <PostComment>[];
  bool _isLoading = true;
  bool _isSending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadComments() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final comments = await widget.feedRepository.getComments(widget.post.id);
      if (mounted) {
        setState(() => _comments = comments);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Failed to load comments.');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _sendComment() async {
    final body = _commentController.text.trim();
    if (body.isEmpty) return;

    if (!widget.authRepository.isSignedIn) {
      final signedIn = await AuthSheet.show(
        context,
        authRepository: widget.authRepository,
      );
      if (!signedIn || !mounted) return;
    }

    setState(() {
      _isSending = true;
      _error = null;
    });

    try {
      final created = await widget.feedRepository.addComment(
        postId: widget.post.id,
        body: body,
      );
      if (!mounted) return;
      _commentController.clear();
      setState(() {
        _comments = <PostComment>[..._comments, created];
      });
      widget.onCommentCountDelta(1);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not post comment.');
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  Future<void> _deleteComment(PostComment comment) async {
    try {
      await widget.feedRepository.deleteComment(comment.id);
      if (!mounted) return;
      setState(() {
        _comments =
            _comments.where((item) => item.id != comment.id).toList();
      });
      widget.onCommentCountDelta(-1);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not delete comment.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final currentUserId = widget.authRepository.currentUser?.id;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.94,
        builder: (context, scrollController) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Row(
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Comments',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${_comments.length}',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          semanticsLabel: 'Loading comments',
                        ),
                      )
                    : _comments.isEmpty
                        ? Center(
                            child: Text(
                              'No comments yet. Start the conversation.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          )
                        : ListView.separated(
                            controller: scrollController,
                            padding: const EdgeInsets.all(16),
                            itemCount: _comments.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 14),
                            itemBuilder: (context, index) {
                              final comment = _comments[index];
                              final isMine = currentUserId == comment.authorId;
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  UserAvatar(
                                    name: comment.author.primaryLabel,
                                    avatarUrl: comment.author.avatarUrl,
                                    radius: 15,
                                    decorative: true,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 2,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            Text(
                                              comment.author.primaryLabel,
                                              style: theme
                                                  .textTheme.labelLarge
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            RoleBadge(
                                              profile: comment.author,
                                              compact: true,
                                            ),
                                            Text(
                                              DateFormat('MMM d, HH:mm')
                                                  .format(comment.createdAt),
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color: theme.colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          comment.body,
                                          style: theme.textTheme.bodyMedium,
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isMine || widget.canModerate)
                                    IconButton(
                                      tooltip: isMine
                                          ? 'Delete comment'
                                          : 'Remove comment (Moderation)',
                                      onPressed: () => _deleteComment(comment),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Semantics(
                    container: true,
                    liveRegion: true,
                    child: Text(
                      _error!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                ),
              const Divider(height: 1),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _commentController,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _sendComment(),
                          decoration: InputDecoration(
                            labelText: 'Comment',
                            hintText: widget.authRepository.isSignedIn
                                ? 'Write a comment...'
                                : 'Sign in to write a comment...',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        tooltip: 'Send comment',
                        onPressed: _isSending ? null : _sendComment,
                        icon: _isSending
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  semanticsLabel: 'Sending comment',
                                ),
                              )
                            : const Icon(Icons.arrow_upward_rounded),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
