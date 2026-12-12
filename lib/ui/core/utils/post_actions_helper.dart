import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../domain/models/media_kind.dart';
import '../../../domain/models/post.dart';

/// Shared UI helpers for opening attachments, sharing post links, and confirming deletion.
abstract final class PostActionsHelper {
  /// Opens an image preview dialog or launches external file URLs.
  static Future<void> openAttachment(BuildContext context, Post post) async {
    final rawUrl = post.mediaUrl;
    if (rawUrl == null || rawUrl.isEmpty) return;

    if (post.mediaKind == MediaKind.image) {
      await showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          insetPadding: const EdgeInsets.all(16),
          child: Stack(
            children: [
              InteractiveViewer(
                child: Image.network(
                  rawUrl,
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
