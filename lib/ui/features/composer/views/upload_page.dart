import 'package:flutter/material.dart';

import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/feed_repository.dart';
import '../../../../domain/models/media_kind.dart';
import '../../../../domain/models/post.dart';
import '../../../core/widgets/file_attachment_card.dart';
import '../../../core/widgets/frosted_glass.dart';
import '../../../core/widgets/image_carousel_view.dart';
import '../../auth/views/auth_sheet.dart';
import '../view_models/composer_view_model.dart';

/// Dedicated upload studio tab allowing students and anyone to share any file.
class UploadPage extends StatefulWidget {
  /// Creates an [UploadPage].
  const UploadPage({
    super.key,
    required this.feedRepository,
    required this.authRepository,
    required this.onPublished,
  });

  /// Repository used to upload files and insert posts.
  final FeedRepository feedRepository;

  /// Repository checked before publishing.
  final AuthRepository authRepository;

  /// Callback invoked with the newly created [Post] after publishing.
  final ValueChanged<Post> onPublished;

  @override
  State<UploadPage> createState() => _UploadPageState();
}

class _UploadPageState extends State<UploadPage> {
  late final ComposerViewModel _viewModel;
  final _captionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _viewModel = ComposerViewModel(feedRepository: widget.feedRepository);
  }

  @override
  void dispose() {
    _captionController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _onPublish() async {
    if (!widget.authRepository.isSignedIn) {
      final signedIn = await AuthSheet.show(
        context,
        authRepository: widget.authRepository,
      );
      if (!signedIn || !mounted) return;
    }

    final post = await _viewModel.publish(_captionController.text);
    if (post != null && mounted) {
      _captionController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Uploaded to feed!')),
      );
      widget.onPublished(post);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final attachments = _viewModel.attachments;
        final isImageSlideshow = attachments.isNotEmpty &&
            attachments.every(
              (item) =>
                  item.mediaKind == MediaKind.image && item.bytes != null,
            );
        return Scaffold(
          appBar: AppBar(
            title: Semantics(
              header: true,
              child: Text(
                'Upload Anything',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
            ),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  Text(
                    'Share photos or slideshows (up to 10 JPG/PNG/WebP/GIF), 60s MP4 videos, or PDFs, docs & files up to 50 MB.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (attachments.isEmpty)
                    FrostedGlassSurface(
                      borderRadius: 20,
                      blurSigma: 16,
                      showShadow: false,
                      onTap: _viewModel.isUploading
                          ? null
                          : _viewModel.pickAnyFile,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 28,
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.cloud_upload_outlined,
                              size: 28,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Tap to pick any file',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Images, multi-photo slideshows, videos, PDFs, docs, audio, or archives',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (isImageSlideshow)
                    ImageSlideshowView(
                      height: 240,
                      borderRadius: 16,
                      itemCount: attachments.length,
                      onRemoveSlide: _viewModel.isUploading
                          ? null
                          : _viewModel.removeAttachmentAt,
                      itemBuilder: (context, index) {
                        final item = attachments[index];
                        return Image.memory(
                          item.bytes!,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          semanticLabel:
                              'Selected image ${index + 1} of ${attachments.length}: ${item.fileName}',
                        );
                      },
                    )
                  else
                    FileAttachmentCard(
                      fileName: attachments.first.fileName,
                      mediaKind: attachments.first.mediaKind,
                      fileSizeLabel: attachments.first.sizeLabel,
                      mimeType: attachments.first.mimeType,
                      trailing: IconButton(
                        tooltip: 'Remove attachment',
                        onPressed: _viewModel.clearAttachment,
                        icon: const Icon(Icons.close_rounded, size: 20),
                      ),
                    ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _viewModel.isUploading
                            ? null
                            : _viewModel.pickImageFromGallery,
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: Text(
                          isImageSlideshow
                              ? 'Add Photos (${attachments.length}/${ComposerViewModel.maxCarouselImages})'
                              : 'Photos',
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _viewModel.isUploading
                            ? null
                            : _viewModel.pickVideoFromGallery,
                        icon: const Icon(Icons.videocam_outlined, size: 18),
                        label: const Text('Video'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _viewModel.isUploading
                            ? null
                            : _viewModel.pickAnyFile,
                        icon: const Icon(Icons.attach_file_rounded, size: 18),
                        label: const Text('Document / Any File'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _captionController,
                    minLines: 4,
                    maxLines: 8,
                    decoration: const InputDecoration(
                      labelText: 'Caption or description',
                      hintText:
                          'Add context, subject name, or write a text post...',
                    ),
                  ),
                  if (_viewModel.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Semantics(
                      container: true,
                      liveRegion: true,
                      child: Text(
                        _viewModel.errorMessage!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _viewModel.isUploading ? null : _onPublish,
                    icon: _viewModel.isUploading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              semanticsLabel: 'Uploading to feed',
                            ),
                          )
                        : const Icon(Icons.arrow_upward_rounded, size: 18),
                    label: Text(
                      _viewModel.isUploading
                          ? (_viewModel.statusMessage ?? 'Uploading…')
                          : 'Publish to Feed',
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
