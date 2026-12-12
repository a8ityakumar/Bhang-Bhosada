import 'package:flutter/material.dart';

import '../../../domain/models/media_kind.dart';

/// Minimalist attachment card for non-image files (videos, PDFs, audio, archives).
class FileAttachmentCard extends StatelessWidget {
  /// Creates a [FileAttachmentCard].
  const FileAttachmentCard({
    super.key,
    required this.fileName,
    required this.mediaKind,
    this.fileSizeLabel,
    this.mimeType,
    this.onTap,
    this.trailing,
  });

  /// Original filename displayed on the card.
  final String fileName;

  /// Category used to pick an appropriate icon and label.
  final MediaKind mediaKind;

  /// Formatted file size, such as `2.4 MB`.
  final String? fileSizeLabel;

  /// Optional MIME type badge text.
  final String? mimeType;

  /// Callback invoked when the user taps to open or download the file.
  final VoidCallback? onTap;

  /// Optional trailing action widget (for example, a remove button in the composer).
  final Widget? trailing;

  IconData _iconForKind(MediaKind kind) {
    switch (kind) {
      case MediaKind.video:
        return Icons.play_circle_outline_rounded;
      case MediaKind.audio:
        return Icons.audiotrack_rounded;
      case MediaKind.document:
        return Icons.description_outlined;
      case MediaKind.image:
        return Icons.image_outlined;
      case MediaKind.text:
      case MediaKind.other:
        return Icons.insert_drive_file_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metaParts = <String>[
      mediaKind.label,
      if (fileSizeLabel != null) fileSizeLabel!,
    ];

    final cardContent = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(_iconForKind(mediaKind), size: 22),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    fileName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    metaParts.join(' • '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (trailing != null)
            trailing!
          else if (onTap != null)
            const ExcludeSemantics(
              child: Padding(
                padding: EdgeInsets.only(left: 8),
                child: Icon(Icons.open_in_new_rounded, size: 18),
              ),
            ),
        ],
      ),
    );

    final material = Material(
      color: theme.colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: cardContent,
        ),
      ),
    );

    if (onTap != null && trailing == null) {
      return Semantics(
        button: true,
        excludeSemantics: true,
        label: 'Open $fileName, ${metaParts.join(', ')}',
        child: material,
      );
    }
    return material;
  }
}
