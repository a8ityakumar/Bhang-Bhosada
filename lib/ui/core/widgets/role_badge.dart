import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/models/app_profile.dart';

/// Displays the scalloped verified seal badge next to member usernames and titles:
/// - **Gold badge** for both **Owner** and **Admin** profiles
/// - **Blue badge** for verified community members
class RoleBadge extends StatelessWidget {
  /// Creates a [RoleBadge] from an [AppProfile].
  const RoleBadge({
    super.key,
    required AppProfile profile,
    this.compact = false,
    this.showLabel = false,
  })  : _profile = profile,
        role = ProfileRole.member,
        isVerified = false;

  /// Creates a [RoleBadge] directly from [role] and [isVerified].
  const RoleBadge.fromRole({
    super.key,
    required this.role,
    this.isVerified = false,
    this.compact = false,
    this.showLabel = false,
  }) : _profile = null;

  static const Color _goldSealColor = Color(0xFFECC62C);
  static const Color _blueSealColor = Color(0xFF4A9BF0);

  final AppProfile? _profile;

  /// Assigned privilege role when constructed via [RoleBadge.fromRole].
  final ProfileRole role;

  /// Whether the profile has been verified when constructed via [RoleBadge.fromRole].
  final bool isVerified;

  /// Renders a compact seal sized for inline feed handles and comment rows.
  final bool compact;

  /// Optionally displays a text pill (`Owner` / `Admin`) alongside the golden
  /// badge (used in management views like the Owner Console).
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final effectiveRole = _profile?.role ?? role;
    final effectiveVerified = _profile?.isVerified ?? isVerified;

    if (!effectiveVerified && effectiveRole == ProfileRole.member) {
      return const SizedBox.shrink();
    }

    final isGold = effectiveRole.isStaff;
    final sealColor = isGold ? _goldSealColor : _blueSealColor;
    final sealSize = compact ? 16.0 : 20.0;
    final semanticLabel = effectiveRole == ProfileRole.owner
        ? 'Platform Owner'
        : effectiveRole == ProfileRole.admin
            ? 'Community Admin'
            : 'Verified profile';

    final badgeKey = ValueKey<String>(
      isGold ? 'role-badge-gold' : 'role-badge-blue',
    );

    final seal = SizedBox(
      key: badgeKey,
      width: sealSize,
      height: sealSize,
      child: CustomPaint(
        painter: _ScallopedVerifiedSealPainter(fillColor: sealColor),
      ),
    );

    if (!showLabel || !isGold) {
      return Semantics(
        label: semanticLabel,
        excludeSemantics: true,
        child: seal,
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pillBg = isDark ? const Color(0xFF1F1603) : const Color(0xFFFFF4D6);
    final pillFg = isDark ? const Color(0xFFFAD15A) : const Color(0xFF704200);
    final pillBorder = isDark
        ? const Color(0xFFFAD15A).withValues(alpha: 0.45)
        : const Color(0xFF704200).withValues(alpha: 0.30);

    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          seal,
          const SizedBox(width: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: pillBg,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: pillBorder, width: 0.8),
            ),
            child: Text(
              effectiveRole.label.toUpperCase(),
              style: TextStyle(
                color: pillFg,
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.45,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScallopedVerifiedSealPainter extends CustomPainter {
  const _ScallopedVerifiedSealPainter({required this.fillColor});

  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = math.min(size.width, size.height) / 2;
    final center = Offset(size.width / 2, size.height / 2);

    final sealPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // 8-lobe scalloped rosette matching the verified seal silhouette.
    canvas.drawCircle(center, radius * 0.72, sealPaint);
    for (var i = 0; i < 8; i++) {
      final angle = (i * math.pi / 4) + (math.pi / 8);
      final lobeCenter = Offset(
        center.dx + math.cos(angle) * radius * 0.54,
        center.dy + math.sin(angle) * radius * 0.54,
      );
      canvas.drawCircle(lobeCenter, radius * 0.36, sealPaint);
    }

    final checkPaint = Paint()
      ..color = const Color(0xFFF4F5F7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.8, radius * 0.25)
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.miter
      ..isAntiAlias = true;

    final checkPath = Path()
      ..moveTo(center.dx - radius * 0.40, center.dy + radius * 0.03)
      ..lineTo(center.dx - radius * 0.09, center.dy + radius * 0.31)
      ..lineTo(center.dx + radius * 0.43, center.dy - radius * 0.24);

    canvas.drawPath(checkPath, checkPaint);
  }

  @override
  bool shouldRepaint(covariant _ScallopedVerifiedSealPainter oldDelegate) {
    return oldDelegate.fillColor != fillColor;
  }
}
