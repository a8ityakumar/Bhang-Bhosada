import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/utils/media_url_helper.dart';
import '../../../domain/models/media_kind.dart';
import '../../../domain/models/post.dart';
import '../widgets/video_player_dialog.dart';

/// Shared UI helpers for opening attachments, sharing post links, and confirming deletion.
abstract final class PostActionsHelper {
  /// Opens an image preview dialog, in-app video player, or external file URL.
  static Future<void> openAttachment(BuildContext context, Post post) async {
    final rawUrl = post.mediaUrl;
    final hasB2Video = post.mediaKind == MediaKind.video &&
        MediaUrlHelper.isB2VideoStoragePath(post.storagePath);

    if ((rawUrl == null || rawUrl.isEmpty) && !hasB2Video) return;

    if (post.mediaKind == MediaKind.image && rawUrl != null) {
      await showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          insetPadding: const EdgeInsets.all(16),
          child: Stack(
            children: [
              InteractiveViewer(
                child: Image.network(
                  MediaUrlHelper.fullUrl(rawUrl),
                  fit: BoxFit.contain,
                  semanticLabel:
                      'Image attachment ${post.fileName ?? ''}'.trim(),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton.filled(
                  tooltip: 'Close image preview',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ],
          ),
        ),
      );
      return;
    }

    if (post.mediaKind == MediaKind.video) {
      await VideoPlayerDialog.show(context, post: post);
      return;
    }

    if (rawUrl == null || rawUrl.isEmpty) return;
    final uri = Uri.tryParse(rawUrl);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open attachment URL.')),
      );
    }
  }

  /// Copies the post's file URL or caption summary to the system clipboard.
  static Future<void> sharePost(BuildContext context, Post post) async {
    final shareText = (post.mediaUrl != null && post.mediaUrl!.isNotEmpty)
        ? post.mediaUrl!
        : '${post.author.primaryLabel}: ${post.caption}'.trim();

    await Clipboard.setData(ClipboardData(text: shareText));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            post.hasAttachment
                ? 'File link copied to clipboard.'
                : 'Post text copied to clipboard.',
          ),
        ),
      );
    }
  }

  /// Shows a confirmation dialog before permanently deleting [post].
  static Future<bool> confirmDelete(BuildContext context, Post post) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete post?'),
        content: const Text(
          'This removes the post and any attached file permanently.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }
}
