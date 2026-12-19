import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/utils/media_url_helper.dart';
import '../../../domain/models/media_kind.dart';
import '../../../domain/models/post.dart';
import '../widgets/frosted_glass.dart';
import '../widgets/video_player_dialog.dart';

/// Shared UI helpers for opening attachments, sharing post links, and confirming deletion.
abstract final class PostActionsHelper {
  /// Opens an image/slideshow preview dialog, in-app video player, or external file URL.
  static Future<void> openAttachment(
    BuildContext context,
    Post post, {
    int initialIndex = 0,
  }) async {
    final imageUrls = post.imageUrls;
    final rawUrl = post.mediaUrl;
    final hasB2Video = post.mediaKind == MediaKind.video &&
        MediaUrlHelper.isB2VideoStoragePath(post.storagePath);

    if (imageUrls.isEmpty && (rawUrl == null || rawUrl.isEmpty) && !hasB2Video) {
      return;
    }

    if (post.mediaKind == MediaKind.image && imageUrls.isNotEmpty) {
      await showDialog<void>(
        context: context,
        builder: (context) => _FullscreenImageGalleryDialog(
          imageUrls: imageUrls,
          initialIndex: initialIndex,
          fileName: post.fileName,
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

class _FullscreenImageGalleryDialog extends StatefulWidget {
  const _FullscreenImageGalleryDialog({
    required this.imageUrls,
    required this.initialIndex,
    this.fileName,
  });

  final List<String> imageUrls;
  final int initialIndex;
  final String? fileName;

  @override
  State<_FullscreenImageGalleryDialog> createState() =>
      _FullscreenImageGalleryDialogState();
}

class _FullscreenImageGalleryDialogState
    extends State<_FullscreenImageGalleryDialog> {
  late final PageController _controller;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.imageUrls.length - 1);
    _controller = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.imageUrls.length;
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: AspectRatio(
        aspectRatio: 0.85,
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: total,
              onPageChanged: (index) => setState(() => _currentIndex = index),
              itemBuilder: (context, index) => InteractiveViewer(
                child: Image.network(
                  MediaUrlHelper.fullUrl(widget.imageUrls[index]),
                  fit: BoxFit.contain,
                  semanticLabel: total > 1
                      ? 'Image ${index + 1} of $total'
                      : 'Image attachment ${widget.fileName ?? ''}'.trim(),
                ),
              ),
            ),
            if (total > 1)
              Positioned(
                top: 10,
                left: 10,
                child: FrostedGlassSurface(
                  borderRadius: 12,
                  blurSigma: 12,
                  tintColor: const Color(0xFF0C0D10),
                  backgroundOpacity: 0.50,
                  borderColor: Colors.white.withValues(alpha: 0.20),
                  showShadow: false,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  child: Text(
                    '${_currentIndex + 1}/$total',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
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
  }
}
