import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../domain/models/media_kind.dart';
import '../../../../domain/models/post.dart';
import '../../../core/widgets/file_attachment_card.dart';
import '../../../core/widgets/liquid_glass.dart';
import '../../../core/widgets/user_avatar.dart';

/// Editorial social feed card / timeline row displaying a [Post], its media/file,
/// and interactive likes, comments, bookmarks, and link sharing.
class PostCard extends StatelessWidget {
  /// Creates a [PostCard].
  const PostCard({
    super.key,
    required this.post,
    required this.isOwner,
    required this.onToggleLike,
    required this.onOpenComments,
    this.flatTimeline = false,
    this.onToggleBookmark,
    this.onShare,
    this.onAuthorTap,
    this.onOpenAttachment,
    this.onDelete,
  });

  /// The post rendered by this card.
  final Post post;

  /// Whether the signed-in user authored this post.
  final bool isOwner;

  /// Renders as a flat edge-to-edge timeline row (as on the Home feed prototype)
  /// instead of a standalone floating card.
  final bool flatTimeline;

  /// Called when the user taps the like button.
  final VoidCallback onToggleLike;

  /// Called when the user taps the comment button or post body.
  final VoidCallback onOpenComments;

  /// Called when the user taps the bookmark/save button.
  final VoidCallback? onToggleBookmark;

  /// Called when the user taps the share/copy-link button.
  final VoidCallback? onShare;

  /// Called when the user taps the author avatar or handle.
  final VoidCallback? onAuthorTap;

  /// Called when the user taps an attached file or image.
  final VoidCallback? onOpenAttachment;

  /// Called when the post author chooses to delete this post.
  final VoidCallback? onDelete;

  String _formatTimestamp(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return DateFormat('MMM d').format(dt);
  }

  String _compactCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    }
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return '$count';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final campusTag = post.author.campusTag.trim();
    final likedColor = isDark
        ? const Color(0xFFFF5C5C)
        : const Color(0xFFD32F2F);

    final authorTitleRow = Wrap(
      spacing: 6,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          post.author.handleLabel,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
            letterSpacing: -0.1,
          ),
        ),
        Text(
          '• ${_formatTimestamp(post.createdAt)}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (campusTag.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              campusTag,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );

    final avatarWidget = UserAvatar(
      name: post.author.primaryLabel,
      avatarUrl: post.author.avatarUrl,
      radius: 19,
      decorative: true,
    );

    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (onAuthorTap != null)
          Semantics(
            button: true,
            excludeSemantics: true,
            label: 'View profile of ${post.author.primaryLabel}',
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onAuthorTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: avatarWidget,
                ),
              ),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(top: 2, right: 4),
            child: avatarWidget,
          ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: onAuthorTap != null
                        ? Semantics(
                            button: true,
                            label: 'View profile of ${post.author.primaryLabel}',
                            child: InkWell(
                              onTap: onAuthorTap,
                              borderRadius: BorderRadius.circular(10),
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(minHeight: 48),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: authorTitleRow,
                                ),
                              ),
                            ),
                          )
                        : ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: authorTitleRow,
                            ),
                          ),
                  ),
                  if (isOwner && onDelete != null)
                    IconButton(
                      tooltip: 'Delete post',
                      onPressed: onDelete,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              if (post.caption.trim().isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  post.caption.trim(),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 15,
                    height: 1.4,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
              if (post.hasAttachment) ...[
                const SizedBox(height: 10),
                if (post.mediaKind == MediaKind.image)
                  Semantics(
                    button: true,
                    image: true,
                    excludeSemantics: true,
                    label:
                        'Open image attachment ${post.fileName ?? ''}'.trim(),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: onOpenAttachment,
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant,
                              width: 0.8,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(17.5),
                            child: Stack(
                              children: [
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 48,
                                    maxHeight: 360,
                                  ),
                                  child: Image.network(
                                    post.mediaUrl!,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        FileAttachmentCard(
                                      fileName: post.fileName ?? 'Image',
                                      mediaKind: MediaKind.image,
                                      fileSizeLabel: post.formattedFileSize,
                                      onTap: onOpenAttachment,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 10,
                                  right: 10,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.black.withValues(alpha: 0.72),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: Colors.white
                                            .withValues(alpha: 0.14),
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.photo_library_outlined,
                                          size: 13,
                                          color: Colors.white,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          '1',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  FileAttachmentCard(
                    fileName: post.fileName ?? 'Attachment',
                    mediaKind: post.mediaKind,
                    fileSizeLabel: post.formattedFileSize,
                    mimeType: post.mimeType,
                    onTap: onOpenAttachment,
                  ),
              ],
              const SizedBox(height: 6),
              Row(
                children: [
                  _ActionButton(
                    icon: Icons.chat_bubble_outline_rounded,
                    color: theme.colorScheme.onSurfaceVariant,
                    label: _compactCount(post.commentCount),
                    semanticsLabel:
                        'Open comments, ${post.commentCount} comments',
                    onTap: onOpenComments,
                  ),
                  const SizedBox(width: 2),
                  _ActionButton(
                    icon: post.isLikedByMe
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: post.isLikedByMe
                        ? likedColor
                        : theme.colorScheme.onSurfaceVariant,
                    label: _compactCount(post.likeCount),
                    toggled: post.isLikedByMe,
                    semanticsLabel:
                        '${post.isLikedByMe ? 'Unlike' : 'Like'} post, ${post.likeCount} likes',
                    onTap: onToggleLike,
                  ),
                  if (onToggleBookmark != null)
                    IconButton(
                      tooltip: post.isBookmarkedByMe
                          ? 'Remove from saved'
                          : 'Save post',
                      onPressed: onToggleBookmark,
                      icon: Icon(
                        post.isBookmarkedByMe
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        size: 20,
                        color: post.isBookmarkedByMe
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  const Spacer(),
                  if (onShare != null)
                    IconButton(
                      tooltip: 'Copy link',
                      onPressed: onShare,
                      icon: Icon(
                        Icons.ios_share_rounded,
                        size: 19,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    if (flatTimeline) {
      return InkWell(
        onTap: onOpenComments,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: content,
        ),
      );
    }

    return LiquidGlassSurface(
      borderRadius: 24,
      blurSigma: 20,
      onTap: onOpenComments,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: content,
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.color,
    required this.label,
    required this.semanticsLabel,
    required this.onTap,
    this.toggled,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String semanticsLabel;
  final VoidCallback onTap;
  final bool? toggled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      toggled: toggled,
      excludeSemantics: true,
      label: semanticsLabel,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 19, color: color),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
