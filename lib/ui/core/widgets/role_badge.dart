import 'package:flutter/material.dart';

import '../../../domain/models/app_profile.dart';

/// Displays an exclusive Owner crown/verified badge, Admin staff badge,
/// or verified checkmark badge next to member names and handles.
class RoleBadge extends StatelessWidget {
  /// Creates a [RoleBadge] from an [AppProfile].
  const RoleBadge({
    super.key,
    required AppProfile profile,
    this.compact = false,
  })  : _profile = profile,
        role = ProfileRole.member,
        isVerified = false;

  /// Creates a [RoleBadge] directly from [role] and [isVerified].
  const RoleBadge.fromRole({
    super.key,
    required this.role,
    this.isVerified = false,
    this.compact = false,
  }) : _profile = null;

  final AppProfile? _profile;

  /// Assigned privilege role when constructed via [RoleBadge.fromRole].
  final ProfileRole role;

  /// Whether the profile has been verified when constructed via [RoleBadge.fromRole].
  final bool isVerified;

  /// Renders a sleek inline version sized for timeline rows and comment headers.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final effectiveRole = _profile?.role ?? role;
    final effectiveVerified = _profile?.isVerified ?? isVerified;

    if (!effectiveVerified && effectiveRole == ProfileRole.member) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (effectiveRole == ProfileRole.owner) {
      final bg = isDark ? const Color(0xFF1F1603) : const Color(0xFFFFF4D6);
      final fg = isDark ? const Color(0xFFFAD15A) : const Color(0xFF704200);
      final border = isDark
          ? const Color(0xFFFAD15A).withValues(alpha: 0.45)
          : const Color(0xFF704200).withValues(alpha: 0.3);
      return _PillBadge(
        icon: Icons.verified_rounded,
        label: 'OWNER',
        semanticLabel: 'Platform Owner',
        bg: bg,
        fg: fg,
        border: border,
        compact: compact,
      );
    }

    if (effectiveRole == ProfileRole.admin) {
      final bg = isDark ? const Color(0xFF0A1B2E) : const Color(0xFFE3F2FD);
      final fg = isDark ? const Color(0xFF7CC0FF) : const Color(0xFF0B4699);
      final border = isDark
          ? const Color(0xFF7CC0FF).withValues(alpha: 0.45)
          : const Color(0xFF0B4699).withValues(alpha: 0.3);
      return _PillBadge(
        icon: Icons.verified_user_rounded,
        label: 'ADMIN',
        semanticLabel: 'Community Admin',
        bg: bg,
        fg: fg,
        border: border,
        compact: compact,
      );
    }

    final checkColor =
        isDark ? const Color(0xFF60B5FF) : const Color(0xFF0062CC);
    return Semantics(
      label: 'Verified profile',
      child: Icon(
        Icons.verified_rounded,
        size: compact ? 14 : 17,
        color: checkColor,
      ),
    );
  }
}

class _PillBadge extends StatelessWidget {
  const _PillBadge({
    required this.icon,
    required this.label,
    required this.semanticLabel,
    required this.bg,
    required this.fg,
    required this.border,
    required this.compact,
  });

  final IconData icon;
  final String label;
  final String semanticLabel;
  final Color bg;
  final Color fg;
  final Color border;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 6 : 8,
          vertical: compact ? 2 : 3,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border, width: 0.9),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: compact ? 11 : 13, color: fg),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: fg,
                fontSize: compact ? 9.5 : 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
