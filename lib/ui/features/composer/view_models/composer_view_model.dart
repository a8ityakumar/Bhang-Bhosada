import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/utils/media_url_helper.dart';
import '../../../../data/repositories/feed_repository.dart';
import '../../../../data/services/media_processing_service.dart';
import '../../../../domain/models/media_kind.dart';
import '../../../../domain/models/post.dart';

/// Selected attachment payload prepared for upload.
@immutable
class PendingAttachment {
  /// Creates a [PendingAttachment].
  const PendingAttachment({
    required this.fileName,
    required this.mediaKind,
    this.bytes,
    this.filePath,
    this.fileSizeBytes,
    this.mimeType,
  });

  /// Original file name.
  final String fileName;

  /// Inferred [MediaKind] for previewing in the composer.
  final MediaKind mediaKind;

  /// Raw file bytes when already read into memory (images and general files).
  final Uint8List? bytes;

  /// Local filesystem path for on-device compression (especially videos).
  final String? filePath;

  /// File size in bytes when [bytes] is not yet loaded.
  final int? fileSizeBytes;

  /// Detected MIME type, if known.
  final String? mimeType;

  /// Formatted file size string.
  String get sizeLabel {
    final len = bytes?.lengthInBytes ?? fileSizeBytes ?? 0;
    if (len < 1024) return '$len B';
    if (len < 1024 * 1024) return '${(len / 1024).toStringAsFixed(1)} KB';
    return '${(len / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

/// ViewModel handling photo, video, and universal file selection and upload.
class ComposerViewModel extends ChangeNotifier {
  /// Creates a [ComposerViewModel].
  ComposerViewModel({
    required FeedRepository feedRepository,
    MediaProcessingService? mediaProcessingService,
  })  : _feedRepository = feedRepository,
        _mediaProcessor =
            mediaProcessingService ?? const MediaProcessingService();

  /// Maximum number of images supported in a single slideshow post.
  static const int maxCarouselImages = 10;

  final FeedRepository _feedRepository;
  final MediaProcessingService _mediaProcessor;
  final ImagePicker _imagePicker = ImagePicker();

  final List<PendingAttachment> _attachments = <PendingAttachment>[];
  bool _isUploading = false;
  String? _statusMessage;
  String? _errorMessage;

  /// Currently attached first file, if any.
  PendingAttachment? get attachment =>
      _attachments.isEmpty ? null : _attachments.first;

  /// All currently staged attachments (supporting multi-image slideshows).
  List<PendingAttachment> get attachments =>
      List<PendingAttachment>.unmodifiable(_attachments);

  /// Whether multiple images are queued as an Instagram-style slideshow.
  bool get hasMultipleImages =>
      _attachments.length > 1 &&
      _attachments.every((item) => item.mediaKind == MediaKind.image);

  /// Whether compression or upload is currently running.
  bool get isUploading => _isUploading;

  /// Live status label during video compression and upload (e.g. `"Processing video…"`).
  String? get statusMessage => _statusMessage;

  /// Latest validation or upload error message.
  String? get errorMessage => _errorMessage;

  /// Opens the gallery picker for single or multi-photo JPG/PNG/WebP/GIF selection.
  Future<void> pickImageFromGallery() async {
    _errorMessage = null;
    try {
      final pickedList = await _imagePicker.pickMultiImage(
        imageQuality: 88,
        limit: maxCarouselImages,
      );
      if (pickedList.isEmpty) return;

      final currentlyImagesOnly = _attachments.isNotEmpty &&
          _attachments.every((item) => item.mediaKind == MediaKind.image);
      if (!currentlyImagesOnly) {
        _attachments.clear();
      }

      var rejectedCount = 0;
      for (final picked in pickedList) {
        if (_attachments.length >= maxCarouselImages) break;
        final fileName = p.basename(picked.name);
        if (!MediaUrlHelper.isAllowedImage(
          fileName: fileName,
          mimeType: picked.mimeType,
        )) {
          rejectedCount++;
          continue;
        }

        final bytes = await picked.readAsBytes();
        final mimeType = picked.mimeType ??
            lookupMimeType(fileName, headerBytes: bytes.take(32).toList());
        _attachments.add(
          PendingAttachment(
            fileName: fileName,
            bytes: bytes,
            filePath: picked.path,
            fileSizeBytes: bytes.lengthInBytes,
            mediaKind: MediaKind.image,
            mimeType: mimeType,
          ),
        );
      }

      if (rejectedCount > 0 && _attachments.isEmpty) {
        _errorMessage = MediaUrlHelper.unsupportedImageMessage;
      } else if (rejectedCount > 0) {
        _errorMessage =
            'Skipped $rejectedCount unsupported file(s). ${MediaUrlHelper.unsupportedImageMessage}';
      } else if (pickedList.length > maxCarouselImages) {
        _errorMessage =
            'You can add up to $maxCarouselImages photos per slideshow post.';
      }
      notifyListeners();
    } catch (_) {
      _errorMessage = 'Could not access photo library.';
      notifyListeners();
    }
  }

  /// Opens the gallery picker for MP4 video selection (`<= 60s`).
  Future<void> pickVideoFromGallery() async {
    _errorMessage = null;
    try {
      final picked = await _imagePicker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(
          seconds: MediaUrlHelper.maxVideoDurationSeconds,
        ),
      );
      if (picked == null) return;

      final fileName = p.basename(picked.name);
      final mimeType = picked.mimeType ?? lookupMimeType(fileName) ?? 'video/mp4';
      if (!MediaUrlHelper.isAllowedVideo(
        fileName: fileName,
        mimeType: mimeType,
      )) {
        _errorMessage = MediaUrlHelper.unsupportedVideoMessage;
        notifyListeners();
        return;
      }

      final durationSeconds =
          await _mediaProcessor.getVideoDurationSeconds(picked.path);
      if (durationSeconds != null &&
          durationSeconds > MediaUrlHelper.maxVideoDurationSeconds + 0.5) {
        _errorMessage = MediaUrlHelper.videoTooLongMessage;
        notifyListeners();
        return;
      }

      final fileSize = await File(picked.path).length();
      _attachments
        ..clear()
        ..add(
          PendingAttachment(
            fileName: fileName,
            mediaKind: MediaKind.video,
            filePath: picked.path,
            fileSizeBytes: fileSize,
            mimeType: 'video/mp4',
          ),
        );
      notifyListeners();
    } catch (_) {
      _errorMessage = 'Could not access video library.';
      notifyListeners();
    }
  }

  /// Opens the system file picker allowing photos, MP4 videos, PDFs, audio, or any file.
  Future<void> pickAnyFile() async {
    _errorMessage = null;
    try {
      final file = await FilePicker.pickFile(type: FileType.any);
      if (file == null) return;

      final fileName = p.basename(file.name);
      final extension = p.extension(fileName);
      final detectedMime = lookupMimeType(fileName);
      final kind = MediaKind.infer(
        mimeType: detectedMime,
        extension: extension,
      );

      if (kind == MediaKind.image) {
        if (!MediaUrlHelper.isAllowedImage(
          fileName: fileName,
          mimeType: detectedMime,
        )) {
          _errorMessage = MediaUrlHelper.unsupportedImageMessage;
          notifyListeners();
          return;
        }
        final bytes = await file.readAsBytes();
        _setAttachment(
          fileName: fileName,
          bytes: bytes,
          filePath: file.path,
          explicitMime: detectedMime,
        );
        return;
      }

      if (kind == MediaKind.video) {
        if (!MediaUrlHelper.isAllowedVideo(
          fileName: fileName,
          mimeType: detectedMime,
        )) {
          _errorMessage = MediaUrlHelper.unsupportedVideoMessage;
          notifyListeners();
          return;
        }
        final path = file.path;
        if (path != null && path.isNotEmpty) {
          final durationSeconds =
              await _mediaProcessor.getVideoDurationSeconds(path);
          if (durationSeconds != null &&
              durationSeconds > MediaUrlHelper.maxVideoDurationSeconds + 0.5) {
            _errorMessage = MediaUrlHelper.videoTooLongMessage;
            notifyListeners();
            return;
          }
          final fileSize = await File(path).length();
          _attachments
            ..clear()
            ..add(
              PendingAttachment(
                fileName: fileName,
                mediaKind: MediaKind.video,
                filePath: path,
                fileSizeBytes: fileSize,
                mimeType: 'video/mp4',
              ),
            );
          notifyListeners();
          return;
        }
      }

      final bytes = await file.readAsBytes();
      _setAttachment(
        fileName: fileName,
        bytes: bytes,
        filePath: file.path,
      );
    } catch (_) {
      _errorMessage = 'Could not open file picker.';
      notifyListeners();
    }
  }

  void _setAttachment({
    required String fileName,
    required Uint8List bytes,
    String? filePath,
    String? explicitMime,
  }) {
    final mimeType = explicitMime ??
        lookupMimeType(fileName, headerBytes: bytes.take(32).toList());
    final kind = MediaKind.infer(
      mimeType: mimeType,
      extension: p.extension(fileName),
    );

    if (kind != MediaKind.image &&
        kind != MediaKind.video &&
        bytes.lengthInBytes > MediaUrlHelper.maxGeneralUploadBytes) {
      _errorMessage = 'File exceeds the 50 MB upload limit.';
      notifyListeners();
      return;
    }

    _attachments
      ..clear()
      ..add(
        PendingAttachment(
          fileName: fileName,
          bytes: bytes,
          filePath: filePath,
          fileSizeBytes: bytes.lengthInBytes,
          mediaKind: kind,
          mimeType: mimeType,
        ),
      );
    notifyListeners();
  }

  /// Removes a single attachment at [index] (used for multi-image slideshows).
  void removeAttachmentAt(int index) {
    if (index < 0 || index >= _attachments.length) return;
    _attachments.removeAt(index);
    _errorMessage = null;
    notifyListeners();
  }

  /// Clears all selected attachments.
  void clearAttachment() {
    _attachments.clear();
    _errorMessage = null;
    _statusMessage = null;
    notifyListeners();
  }

  /// Uploads any pending attachment(s) and publishes a new [Post].
  Future<Post?> publish(String caption) async {
    final trimmed = caption.trim();
    if (trimmed.isEmpty && _attachments.isEmpty) {
      _errorMessage = 'Write something or attach a file to post.';
      notifyListeners();
      return null;
    }

    _isUploading = true;
    _errorMessage = null;
    _statusMessage = _attachments.length == 1 &&
            _attachments.first.mediaKind == MediaKind.video
        ? 'Processing video…'
        : 'Uploading…';
    notifyListeners();

    try {
      final isMultiPhoto = _attachments.isNotEmpty &&
          _attachments.every(
            (item) => item.mediaKind == MediaKind.image && item.bytes != null,
          );
      final single = _attachments.isEmpty ? null : _attachments.first;

      final created = await _feedRepository.createPost(
        caption: trimmed,
        imageFiles: isMultiPhoto
            ? _attachments
                .map(
                  (item) => CarouselImageInput(
                    bytes: item.bytes!,
                    fileName: item.fileName,
                    mimeType: item.mimeType,
                  ),
                )
                .toList(growable: false)
            : null,
        fileBytes: isMultiPhoto ? null : single?.bytes,
        fileName: isMultiPhoto ? null : single?.fileName,
        explicitMimeType: isMultiPhoto ? null : single?.mimeType,
        localFilePath: isMultiPhoto ? null : single?.filePath,
        onProgress: (status) {
          _statusMessage = status;
          notifyListeners();
        },
      );
      _attachments.clear();
      return created;
    } on MediaValidationException catch (error) {
      _errorMessage = error.message;
      return null;
    } on StorageException catch (error) {
      _errorMessage = error.message;
      return null;
    } on PostgrestException catch (error) {
      _errorMessage = error.message;
      return null;
    } on AuthException catch (error) {
      _errorMessage = error.message;
      return null;
    } catch (_) {
      _errorMessage = 'Upload failed. Please try again.';
      return null;
    } finally {
      _isUploading = false;
      _statusMessage = null;
      notifyListeners();
    }
  }
}
