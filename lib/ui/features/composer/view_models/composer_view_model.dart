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

  final FeedRepository _feedRepository;
  final MediaProcessingService _mediaProcessor;
  final ImagePicker _imagePicker = ImagePicker();

  PendingAttachment? _attachment;
  bool _isUploading = false;
  String? _statusMessage;
  String? _errorMessage;

  /// Currently attached file, if any.
  PendingAttachment? get attachment => _attachment;

  /// Whether compression or upload is currently running.
  bool get isUploading => _isUploading;

  /// Live status label during video compression and upload (e.g. `"Processing video…"`).
  String? get statusMessage => _statusMessage;

  /// Latest validation or upload error message.
  String? get errorMessage => _errorMessage;

  /// Opens the gallery picker for JPG/PNG/WebP/GIF photo selection.
  Future<void> pickImageFromGallery() async {
    _errorMessage = null;
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
      );
      if (picked == null) return;

      final fileName = p.basename(picked.name);
      if (!MediaUrlHelper.isAllowedImage(
        fileName: fileName,
        mimeType: picked.mimeType,
      )) {
        _errorMessage = MediaUrlHelper.unsupportedImageMessage;
        notifyListeners();
        return;
      }

      final bytes = await picked.readAsBytes();
      _setAttachment(
        fileName: fileName,
        bytes: bytes,
        filePath: picked.path,
        explicitMime: picked.mimeType,
      );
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
      _attachment = PendingAttachment(
        fileName: fileName,
        mediaKind: MediaKind.video,
        filePath: picked.path,
        fileSizeBytes: fileSize,
        mimeType: 'video/mp4',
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
          _attachment = PendingAttachment(
            fileName: fileName,
            mediaKind: MediaKind.video,
            filePath: path,
            fileSizeBytes: fileSize,
            mimeType: 'video/mp4',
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

    _attachment = PendingAttachment(
      fileName: fileName,
      bytes: bytes,
      filePath: filePath,
      fileSizeBytes: bytes.lengthInBytes,
      mediaKind: kind,
      mimeType: mimeType,
    );
    notifyListeners();
  }

  /// Clears the currently selected attachment.
  void clearAttachment() {
    _attachment = null;
    _errorMessage = null;
    _statusMessage = null;
    notifyListeners();
  }

  /// Uploads any pending attachment and publishes a new [Post].
  Future<Post?> publish(String caption) async {
    final trimmed = caption.trim();
    if (trimmed.isEmpty && _attachment == null) {
      _errorMessage = 'Write something or attach a file to post.';
      notifyListeners();
      return null;
    }

    _isUploading = true;
    _errorMessage = null;
    _statusMessage = _attachment?.mediaKind == MediaKind.video
        ? 'Processing video…'
        : 'Uploading…';
    notifyListeners();

    try {
      final created = await _feedRepository.createPost(
        caption: trimmed,
        fileBytes: _attachment?.bytes,
        fileName: _attachment?.fileName,
        explicitMimeType: _attachment?.mimeType,
        localFilePath: _attachment?.filePath,
        onProgress: (status) {
          _statusMessage = status;
          notifyListeners();
        },
      );
      _attachment = null;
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
