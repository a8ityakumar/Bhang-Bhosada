import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../domain/models/media_kind.dart';
import '../../../../domain/models/post.dart';
import '../../../core/widgets/file_attachment_card.dart';
import '../../../core/widgets/liquid_glass.dart';
import '../../../core/widgets/user_avatar.dart';

/// Liquid-glass feed card displaying a single [Post], its media/file, and actions.
class PostCard extends StatelessWidget {
  /// Creates a [PostCard].
  const PostCard({
    super.key,
    required this.post,
    required this.isOwner,
    required this.onToggleLike,
    required this.onOpenComments,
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

  /// Called when the user taps the like button.
  final VoidCallback onToggleLike;

  /// Called when the user taps the comment button or card body.
  final VoidCallback onOpenComments;

  /// Called when the user taps the bookmark/save button.
  final VoidCallback? onToggleBookmark;

  /// Called when the user taps the share/copy-link button.
  final VoidCallback? onShare;

  /// Called when the user taps the author avatar or name.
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final campusTag = post.author.campusTag.trim();
    final likedColor = theme.brightness == Brightness.dark
        ? const Color(0xFFFF6B6B)
        : const Color(0xFFD32F2F);

    final authorHeader = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        UserAvatar(
          name: post.author.primaryLabel,
          avatarUrl: post.author.avatarUrl,
          radius: 19,
          decorative: true,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    post.author.primaryLabel,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (campusTag.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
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
              ),
              const SizedBox(height: 2),
              Text(
                _formatTimestamp(post.createdAt),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (isOwner && onDelete != null)
          IconButton(
            tooltip: 'Delete post',
            onPressed: onDelete,
            icon: Icon(
              Icons.delete_outline_rounded,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );

    return LiquidGlassSurface(
      borderRadius: 24,
      blurSigma: 20,
      onTap: onOpenComments,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (onAuthorTap != null)
            Semantics(
              button: true,
              label: 'View profile of ${post.author.primaryLabel}',
              child: InkWell(
                onTap: onAuthorTap,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: authorHeader,
                ),
              ),
            )
          else
            authorHeader,
          if (post.caption.trim().isNotEmpty) ...[
            const SizedBox(height: 13),
            Text(
              post.caption.trim(),
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.46),
            ),
          ],
          if (post.hasAttachment) ...[
            const SizedBox(height: 13),
            if (post.mediaKind == MediaKind.image)
              Semantics(
                button: true,
                image: true,
                excludeSemantics: true,
                label: 'Open image attachment ${post.fileName ?? ''}'.trim(),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onOpenAttachment,
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant
                              .withValues(alpha: 0.7),
                          width: 0.8,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(17.5),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: 48,
                            maxHeight: 360,
                          ),
                          child: Image.network(
                            post.mediaUrl!,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => FileAttachmentCard(
                              fileName: post.fileName ?? 'Image',
                              mediaKind: MediaKind.image,
                              fileSizeLabel: post.formattedFileSize,
                              onTap: onOpenAttachment,
                            ),
                          ),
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
          const SizedBox(height: 12),
          Divider(
            height: 1,
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              _ActionButton(
                icon: post.isLikedByMe
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: post.isLikedByMe
                    ? likedColor
                    : theme.colorScheme.onSurfaceVariant,
                label: '${post.likeCount}',
                toggled: post.isLikedByMe,
                semanticsLabel:
                    '${post.isLikedByMe ? 'Unlike' : 'Like'} post, ${post.likeCount} likes',
                onTap: onToggleLike,
              ),
              const SizedBox(width: 6),
              _ActionButton(
                icon: Icons.chat_bubble_outline_rounded,
                color: theme.colorScheme.onSurfaceVariant,
                label: '${post.commentCount}',
                semanticsLabel: 'Open comments, ${post.commentCount} comments',
                onTap: onOpenComments,
              ),
              const Spacer(),
              if (onToggleBookmark != null)
                IconButton(
                  tooltip:
                      post.isBookmarkedByMe ? 'Remove from saved' : 'Save post',
                  onPressed: onToggleBookmark,
                  icon: Icon(
                    post.isBookmarkedByMe
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    size: 20,
                    color: post.isBookmarkedByMe
                        ? theme.colorScheme.secondary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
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
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 19, color: color),
                const SizedBox(width: 6),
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
