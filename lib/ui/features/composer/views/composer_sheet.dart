import 'package:flutter/material.dart';

import '../../../../data/repositories/feed_repository.dart';
import '../../../../domain/models/media_kind.dart';
import '../../../../domain/models/post.dart';
import '../../../core/widgets/file_attachment_card.dart';
import '../../../core/widgets/frosted_glass.dart';
import '../view_models/composer_view_model.dart';

/// Minimal modal sheet for composing text posts and uploading any file.
class ComposerSheet extends StatefulWidget {
  /// Creates a [ComposerSheet].
  const ComposerSheet({
    super.key,
    required this.feedRepository,
    this.initialPickAnyFile = false,
    this.initialPickPhoto = false,
    this.initialPickVideo = false,
  });

  /// Repository used to upload files and insert posts.
  final FeedRepository feedRepository;

  /// Whether to immediately launch the universal file picker on open.
  final bool initialPickAnyFile;

  /// Whether to immediately launch the photo picker on open.
  final bool initialPickPhoto;

  /// Whether to immediately launch the video picker on open.
  final bool initialPickVideo;

  /// Presents [ComposerSheet] and returns the created [Post], if published.
  static Future<Post?> show(
    BuildContext context, {
    required FeedRepository feedRepository,
    bool initialPickAnyFile = false,
    bool initialPickPhoto = false,
    bool initialPickVideo = false,
  }) {
    return showModalBottomSheet<Post>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FrostedGlassSheet(
        child: ComposerSheet(
          feedRepository: feedRepository,
          initialPickAnyFile: initialPickAnyFile,
          initialPickPhoto: initialPickPhoto,
          initialPickVideo: initialPickVideo,
        ),
      ),
    );
  }

  @override
  State<ComposerSheet> createState() => _ComposerSheetState();
}

class _ComposerSheetState extends State<ComposerSheet> {
  late final ComposerViewModel _viewModel;
  final _captionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _viewModel = ComposerViewModel(feedRepository: widget.feedRepository);
    if (widget.initialPickPhoto) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _viewModel.pickImageFromGallery();
      });
    } else if (widget.initialPickVideo) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _viewModel.pickVideoFromGallery();
      });
    } else if (widget.initialPickAnyFile) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _viewModel.pickAnyFile();
      });
    }
  }

  @override
  void dispose() {
    _captionController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _onPublish() async {
    final post = await _viewModel.publish(_captionController.text);
    if (post != null && mounted) {
      Navigator.of(context).pop(post);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final attachment = _viewModel.attachment;
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
          child: SingleChildScrollView(
            child: FocusTraversalGroup(
              policy: OrderedTraversalPolicy(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'New Post',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FocusTraversalOrder(
                    order: const NumericFocusOrder(1),
                    child: TextField(
                      controller: _captionController,
                      minLines: 3,
                      maxLines: 7,
                      autofocus: !widget.initialPickPhoto &&
                          !widget.initialPickVideo &&
                          !widget.initialPickAnyFile,
                      decoration: const InputDecoration(
                        labelText: 'Post caption',
                        hintText:
                            'Share a thought, notes, photo, video, or any file...',
                      ),
                    ),
                  ),
                  if (attachment != null) ...[
                    const SizedBox(height: 14),
                    if (attachment.mediaKind == MediaKind.image &&
                        attachment.bytes != null)
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.memory(
                              attachment.bytes!,
                              height: 200,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              semanticLabel:
                                  'Selected image preview: ${attachment.fileName}',
                            ),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: IconButton.filled(
                              tooltip: 'Remove attachment',
                              onPressed: _viewModel.clearAttachment,
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                          ),
                        ],
                      )
                    else
                      FileAttachmentCard(
                        fileName: attachment.fileName,
                        mediaKind: attachment.mediaKind,
                        fileSizeLabel: attachment.sizeLabel,
                        mimeType: attachment.mimeType,
                        trailing: IconButton(
                          tooltip: 'Remove attachment',
                          onPressed: _viewModel.clearAttachment,
                          icon: const Icon(Icons.close_rounded, size: 20),
                        ),
                      ),
                  ],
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
                  const SizedBox(height: 14),
                  FocusTraversalOrder(
                    order: const NumericFocusOrder(2),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _viewModel.isUploading
                              ? null
                              : _viewModel.pickImageFromGallery,
                          icon: const Icon(Icons.image_outlined, size: 18),
                          label: const Text('Photo'),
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
                          label: const Text('Any File'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  FocusTraversalOrder(
                    order: const NumericFocusOrder(3),
                    child: FilledButton(
                      onPressed: _viewModel.isUploading ? null : _onPublish,
                      child: _viewModel.isUploading
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    semanticsLabel: 'Publishing post',
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  _viewModel.statusMessage ?? 'Uploading…',
                                ),
                              ],
                            )
                          : const Text('Post'),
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
