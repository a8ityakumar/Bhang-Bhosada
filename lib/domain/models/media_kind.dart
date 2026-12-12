/// Supported attachment categories for universal uploads.
enum MediaKind {
  /// Text-only post without a file attachment.
  text('text', 'Text'),

  /// Raster or vector image attachment.
  image('image', 'Photo'),

  /// Video attachment.
  video('video', 'Video'),

  /// Audio attachment.
  audio('audio', 'Audio'),

  /// Document attachment such as PDF, presentation, or notes.
  document('document', 'Docs & Notes'),

  /// Any other binary, archive, or source file attachment.
  other('other', 'Files');

  const MediaKind(this.dbValue, this.label);

  /// The database column value stored in `posts.media_kind`.
  final String dbValue;

  /// The short UI label displayed in filters and attachment badges.
  final String label;

  /// Resolves a [MediaKind] from a database string [value].
  static MediaKind fromDbValue(String? value) {
    for (final kind in values) {
      if (kind.dbValue == value) return kind;
    }
    return MediaKind.other;
  }

  /// Infers a [MediaKind] from a [mimeType] or [extension].
  static MediaKind infer({String? mimeType, String? extension}) {
    final mime = (mimeType ?? '').toLowerCase();
    final ext = (extension ?? '').toLowerCase().replaceFirst('.', '');

    if (mime.startsWith('image/') ||
        const {'jpg', 'jpeg', 'png', 'gif', 'webp', 'heic', 'svg'}
            .contains(ext)) {
      return MediaKind.image;
    }
    if (mime.startsWith('video/') ||
        const {'mp4', 'mov', 'webm', 'mkv', 'avi'}.contains(ext)) {
      return MediaKind.video;
    }
    if (mime.startsWith('audio/') ||
        const {'mp3', 'wav', 'aac', 'm4a', 'ogg', 'flac'}.contains(ext)) {
      return MediaKind.audio;
    }
    if (mime == 'application/pdf' ||
        mime.startsWith('text/') ||
        mime.contains('document') ||
        mime.contains('presentation') ||
        mime.contains('spreadsheet') ||
        const {
          'pdf',
          'doc',
          'docx',
          'ppt',
          'pptx',
          'xls',
          'xlsx',
          'txt',
          'md',
          'csv',
          'rtf',
        }.contains(ext)) {
      return MediaKind.document;
    }
    return MediaKind.other;
  }
}
