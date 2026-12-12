import 'package:flutter/material.dart';

/// Circular user avatar that gracefully falls back to initials.
class UserAvatar extends StatelessWidget {
  /// Creates a [UserAvatar].
  const UserAvatar({
    super.key,
    required this.name,
    this.avatarUrl,
    this.radius = 18,
    this.decorative = false,
  });

  /// Display name used to derive the fallback initial.
  final String name;

  /// Optional remote avatar URL.
  final String? avatarUrl;

  /// Circle radius in logical pixels.
  final double radius;

  /// Whether this avatar sits next to the author name and should be excluded
  /// from duplicate screen-reader announcement.
  final bool decorative;

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial = trimmed.isNotEmpty ? trimmed[0].toUpperCase() : '?';
    final hasUrl = avatarUrl != null && avatarUrl!.trim().isNotEmpty;
    final theme = Theme.of(context);

    final avatar = CircleAvatar(
      radius: radius,
      backgroundColor: theme.colorScheme.surfaceContainerHighest,
      foregroundColor: theme.colorScheme.onSurface,
      backgroundImage: hasUrl ? NetworkImage(avatarUrl!) : null,
      child: hasUrl
          ? null
          : Padding(
              padding: const EdgeInsets.all(4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  initial,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ),
    );

    if (decorative) {
      return ExcludeSemantics(child: avatar);
    }

    return Semantics(
      image: true,
      excludeSemantics: true,
      label: 'Avatar for $name',
      child: avatar,
    );
  }
}
