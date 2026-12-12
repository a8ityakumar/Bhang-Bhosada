import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../data/repositories/feed_repository.dart';
import '../../../../domain/models/media_kind.dart';
import '../../../../domain/models/post.dart';

/// Selected attachment payload prepared for upload.
@immutable
class PendingAttachment {
  /// Creates a [PendingAttachment].
  const PendingAttachment({
    required this.fileName,
    required this.bytes,
    required this.mediaKind,
    this.mimeType,
  });

  /// Original file name.
  final String fileName;

  /// Raw file bytes ready for binary upload.
  final Uint8List bytes;

  /// Inferred [MediaKind] for previewing in the composer.
  final MediaKind mediaKind;

  /// Detected MIME type, if known.
  final String? mimeType;

  /// Formatted file size string.
  String get sizeLabel {
    final len = bytes.lengthInBytes;
    if (len < 1024) return '$len B';
    if (len < 1024 * 1024) return '${(len / 1024).toStringAsFixed(1)} KB';
    return '${(len / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

/// ViewModel handling file selection and post creation.
class ComposerViewModel extends ChangeNotifier {
  /// Creates a [ComposerViewModel].
  ComposerViewModel({required FeedRepository feedRepository})
      : _feedRepository = feedRepository;

  static const int _maxUploadBytes = 50 * 1024 * 1024;

  final FeedRepository _feedRepository;
  final ImagePicker _imagePicker = ImagePicker();

  PendingAttachment? _attachment;
  bool _isUploading = false;
  String? _errorMessage;

  /// Currently attached file, if any.
  PendingAttachment? get attachment => _attachment;

  /// Whether an upload and insert operation is currently running.
  bool get isUploading => _isUploading;

  /// Latest validation or upload error message.
  String? get errorMessage => _errorMessage;

  /// Opens the gallery picker for quick photo selection.
  Future<void> pickImageFromGallery() async {
    _errorMessage = null;
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      _setAttachment(
        fileName: p.basename(picked.name),
        bytes: bytes,
        explicitMime: picked.mimeType,
      );
    } catch (_) {
      _errorMessage = 'Could not access photo library.';
      notifyListeners();
    }
  }

  /// Opens the system file picker allowing any file type (video, PDF, audio, notes, zip).
  Future<void> pickAnyFile() async {
    _errorMessage = null;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null) {
        _errorMessage = 'Selected file could not be read into memory.';
        notifyListeners();
        return;
      }
      _setAttachment(fileName: file.name, bytes: bytes);
    } catch (_) {
      _errorMessage = 'Could not open file picker.';
      notifyListeners();
    }
  }

  void _setAttachment({
    required String fileName,
    required Uint8List bytes,
    String? explicitMime,
  }) {
    if (bytes.lengthInBytes > _maxUploadBytes) {
      _errorMessage = 'File exceeds the 50 MB upload limit.';
      notifyListeners();
      return;
    }

    final mimeType = explicitMime ??
        lookupMimeType(fileName, headerBytes: bytes.take(32).toList());
    final kind = MediaKind.infer(
      mimeType: mimeType,
      extension: p.extension(fileName),
    );

    _attachment = PendingAttachment(
      fileName: fileName,
      bytes: bytes,
      mediaKind: kind,
      mimeType: mimeType,
    );
    notifyListeners();
  }

  /// Clears the currently selected attachment.
  void clearAttachment() {
    _attachment = null;
    _errorMessage = null;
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
    notifyListeners();

    try {
      return await _feedRepository.createPost(
        caption: trimmed,
        fileBytes: _attachment?.bytes,
        fileName: _attachment?.fileName,
        explicitMimeType: _attachment?.mimeType,
      );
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
      notifyListeners();
    }
  }
}
