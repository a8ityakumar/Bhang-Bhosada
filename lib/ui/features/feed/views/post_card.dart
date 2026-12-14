import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/utils/media_url_helper.dart';
import '../../../../domain/models/media_kind.dart';
import '../../../../domain/models/post.dart';
import '../../../core/utils/count_formatter.dart';
import '../../../core/widgets/file_attachment_card.dart';
import '../../../core/widgets/liquid_glass.dart';
import '../../../core/widgets/role_badge.dart';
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
    this.canModerate = false,
    this.flatTimeline = false,
    this.onToggleBookmark,
    this.onShare,
    this.onAuthorTap,
    this.onOpenAttachment,
    this.onTogglePin,
    this.onDelete,
  });

  /// The post rendered by this card.
  final Post post;

  /// Whether the signed-in user authored this post.
  final bool isOwner;

  /// Whether the signed-in viewer is an Owner or Admin with moderation access.
  final bool canModerate;

  /// Renders as a flat edge-to-edge timeline row instead of a boxed card.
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

  /// Called when an Owner or Admin chooses to pin/unpin this post.
  final VoidCallback? onTogglePin;

  /// Called when the post author or staff moderator chooses to delete this post.
  final VoidCallback? onDelete;

  String _formatTimestamp(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return DateFormat('MMM d').format(dt);
  }

  String _compactCount(int count) => CountFormatter.compact(count);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final campusTag = post.author.campusTag.trim();
    final likedColor = isDark
        ? const Color(0xFFFF5C5C)
        : const Color(0xFFD32F2F);

    final authorIdentityRow = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        UserAvatar(
          name: post.author.primaryLabel,
          avatarUrl: post.author.avatarUrl,
          radius: 19,
          decorative: true,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Wrap(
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
              RoleBadge(profile: post.author, compact: true),
              Text(
                '· ${_formatTimestamp(post.createdAt)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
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
        ),
      ],
    );

    final headerRow = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: onAuthorTap != null
              ? Semantics(
                  button: true,
                  label: 'View profile of ${post.author.primaryLabel}',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: onAuthorTap,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: authorIdentityRow,
                      ),
                    ),
                  ),
                )
              : ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: authorIdentityRow,
                  ),
                ),
        ),
        if (canModerate && onTogglePin != null)
          IconButton(
            tooltip: post.isPinned ? 'Unpin post' : 'Pin post to top',
            onPressed: onTogglePin,
            icon: Icon(
              post.isPinned
                  ? Icons.push_pin_rounded
                  : Icons.push_pin_outlined,
              size: 18,
              color: post.isPinned
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        if ((isOwner || canModerate) && onDelete != null)
          IconButton(
            tooltip: isOwner ? 'Delete post' : 'Remove post (Moderation)',
            onPressed: onDelete,
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 19,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );

    final pinnedAccent =
        isDark ? const Color(0xFFFAD15A) : theme.colorScheme.primary;

    final bodyIndent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (post.isPinned)
          Padding(
            padding: const EdgeInsets.only(left: 50, bottom: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.push_pin_rounded,
                  size: 12,
                  color: pinnedAccent,
                ),
                const SizedBox(width: 5),
                Text(
                  'Pinned announcement',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: pinnedAccent,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
        headerRow,
        Padding(
          padding: const EdgeInsets.only(left: 50),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (post.caption.trim().isNotEmpty) ...[
                Text(
                  post.caption.trim(),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 15,
                    height: 1.42,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
              if (post.hasAttachment) ...[
                if (post.caption.trim().isNotEmpty) const SizedBox(height: 10),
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
                            color: theme.colorScheme.surfaceContainer,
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
                                    minHeight: 160,
                                    maxHeight: 360,
                                  ),
                                  child: Image.network(
                                    MediaUrlHelper.thumbnailUrl(post.mediaUrl!),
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
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: BackdropFilter(
                                      filter: ImageFilter.blur(
                                        sigmaX: 14,
                                        sigmaY: 14,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.black
                                              .withValues(alpha: 0.56),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.26),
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
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                else if (MediaUrlHelper.videoThumbnailUrl(post) != null)
                  _VideoThumbnailCard(
                    thumbnailUrl: MediaUrlHelper.videoThumbnailUrl(post)!,
                    fileName: post.fileName ?? 'Video',
                    sizeLabel: post.formattedFileSize,
                    onTap: onOpenAttachment,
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
                        size: 19,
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
                        size: 18,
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
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: bodyIndent,
        ),
      );
    }

    return LiquidGlassSurface(
      borderRadius: 24,
      blurSigma: 20,
      onTap: onOpenComments,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: bodyIndent,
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
                Icon(icon, size: 18, color: color),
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

class _VideoThumbnailCard extends StatelessWidget {
  const _VideoThumbnailCard({
    required this.thumbnailUrl,
    required this.fileName,
    required this.sizeLabel,
    required this.onTap,
  });

  final String thumbnailUrl;
  final String fileName;
  final String? sizeLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final meta = <String>['MP4', if (sizeLabel != null) sizeLabel!].join(' • ');

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: 'Play video $fileName, $meta',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF0B0B0F),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: theme.colorScheme.outlineVariant,
                width: 0.8,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(17.5),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: 170,
                      maxHeight: 340,
                    ),
                    child: Image.network(
                      thumbnailUrl,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox(
                        width: double.infinity,
                        height: 190,
                        child: ColoredBox(color: Color(0xFF111216)),
                      ),
                    ),
                  ),
                  ClipOval(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: <Color>[
                              Colors.white.withValues(alpha: 0.24),
                              Colors.black.withValues(alpha: 0.56),
                            ],
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.42),
                            width: 1.2,
                          ),
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 10,
                    bottom: 10,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.56),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.24),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.videocam_rounded,
                                size: 13,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                meta,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
