import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../../../domain/models/media_kind.dart';

/// Liquid-glass attachment card for videos, audio, PDFs, notes, and any file.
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

  /// Category used to tailor the preview styling and icon.
  final MediaKind mediaKind;

  /// Formatted file size, such as `2.4 MB`.
  final String? fileSizeLabel;

  /// Optional MIME type string.
  final String? mimeType;

  /// Callback invoked when the user taps to open or download the file.
  final VoidCallback? onTap;

  /// Optional trailing action widget (for example, a remove button in the composer).
  final Widget? trailing;

  IconData _iconForKind(MediaKind kind) {
    switch (kind) {
      case MediaKind.video:
        return Icons.play_arrow_rounded;
      case MediaKind.audio:
        return Icons.graphic_eq_rounded;
      case MediaKind.document:
        return Icons.description_outlined;
      case MediaKind.image:
        return Icons.image_outlined;
      case MediaKind.text:
      case MediaKind.other:
        return Icons.insert_drive_file_outlined;
    }
  }

  String _extensionBadge() {
    final ext = p.extension(fileName).replaceFirst('.', '').trim().toUpperCase();
    if (ext.isNotEmpty && ext.length <= 5) return ext;
    return mediaKind.label.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final extBadge = _extensionBadge();
    final metaParts = <String>[
      extBadge,
      if (fileSizeLabel != null) fileSizeLabel!,
    ];

    if (mediaKind == MediaKind.video && trailing == null) {
      return _buildVideoBanner(theme, metaParts);
    }

    final surfaceColor = theme.colorScheme.surfaceContainerLowest.withValues(
      alpha: isDark ? 0.78 : 0.88,
    );

    final cardContent = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: theme.colorScheme.surface.withValues(
                  alpha: isDark ? 0.65 : 0.90,
                ),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.12)
                      : Colors.white.withValues(alpha: 0.95),
                ),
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
                  const SizedBox(height: 3),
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
            ExcludeSemantics(
              child: Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface.withValues(
                    alpha: isDark ? 0.72 : 0.92,
                  ),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: theme.colorScheme.outlineVariant,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Open',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_outward_rounded, size: 14),
                  ],
                ),
              ),
            ),
        ],
      ),
    );

    final material = ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Material(
          color: surfaceColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(15),
              child: cardContent,
            ),
          ),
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

  Widget _buildVideoBanner(ThemeData theme, List<String> metaParts) {
    final isDark = theme.brightness == Brightness.dark;
    final bannerBg = isDark ? const Color(0xFF0A0A0D) : const Color(0xFF111216);

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: 'Play video $fileName, ${metaParts.join(', ')}',
      child: Material(
        color: bannerBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.24),
                    ),
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fileName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${metaParts.join(' • ')} • Tap to play',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
